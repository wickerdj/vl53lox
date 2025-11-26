const std = @import("std");
const microzig = @import("microzig");
const hal = microzig.hal;
const time = hal.time;

/// Waveshare 2.13inch e-Paper HAT driver (250x122 resolution)
pub const EPaper213 = struct {
    const Self = @This();

    // Display specifications
    const WIDTH = 250;
    const HEIGHT = 122;
    const BUFFER_SIZE = (WIDTH * HEIGHT) / 8; // 3825 bytes

    // Commands
    const CMD_DRIVER_OUTPUT_CONTROL = 0x01;
    const CMD_BOOSTER_SOFT_START_CONTROL = 0x0C;
    const CMD_GATE_SCAN_START_POSITION = 0x0F;
    const CMD_DEEP_SLEEP_MODE = 0x10;
    const CMD_DATA_ENTRY_MODE_SETTING = 0x11;
    const CMD_SW_RESET = 0x12;
    const CMD_TCON_SETTING = 0x22;
    const CMD_TCON_RESOLUTION = 0x2C;
    const CMD_SOURCE_AND_GATE_START_SETTING = 0x2D;
    const CMD_MASTER_ACTIVATION = 0x20;
    const CMD_DISPLAY_UPDATE_CONTROL_1 = 0x21;
    const CMD_DISPLAY_UPDATE_CONTROL_2 = 0x22;
    const CMD_WRITE_RAM = 0x24;
    const CMD_WRITE_VCOM_REGISTER = 0x2C;
    const CMD_WRITE_LUT_REGISTER = 0x32;
    const CMD_SET_DUMMY_LINE_PERIOD = 0x3A;
    const CMD_SET_GATE_TIME = 0x3B;
    const CMD_BORDER_WAVEFORM_CONTROL = 0x3C;
    const CMD_RAM_X_ADDRESS_START_END = 0x44;
    const CMD_RAM_Y_ADDRESS_START_END = 0x45;
    const CMD_RAM_X_ADDRESS_COUNTER = 0x4E;
    const CMD_RAM_Y_ADDRESS_COUNTER = 0x4F;
    const CMD_TERMINATE_FRAME_READ_WRITE = 0xFF;

    // LUT for full refresh
    const lut_full_update = [_]u8{
        0x80, 0x60, 0x40, 0x00, 0x00, 0x00, 0x00, // LUT0: BB -> BW, BW -> BW, WB -> WB, WW -> WB
        0x10, 0x60, 0x20, 0x00, 0x00, 0x00, 0x00, // LUT1: BB -> BW, BW -> BW, WB -> WW, WW -> WW
        0x80, 0x60, 0x60, 0x00, 0x00, 0x00, 0x00, // LUT2: BB -> BW, BW -> WW, WB -> BW, WW -> BW
        0x10, 0x60, 0x20, 0x00, 0x00, 0x00, 0x00, // LUT3: BB -> BB, BW -> BB, WB -> WW, WW -> WW
        0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, // LUT4: BB -> BW, BW -> BW, WB -> BW, WW -> BW
        0x14, 0x14, 0x00, 0x00, 0x00, 0x00, 0x00, // LUT5: BB -> WW, BW -> WW, WB -> WW, WW -> WW
        0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, // LUT6: BB -> WW, BW -> WW, WB -> WW, WW -> WW
        0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, // LUT7: BB -> WW, BW -> WW, WB -> WW, WW -> WW
    };

    spi: hal.spi.SPI,
    cs_pin: hal.gpio.Pin,
    dc_pin: hal.gpio.Pin,
    rst_pin: hal.gpio.Pin,
    busy_pin: hal.gpio.Pin,
    buffer: [BUFFER_SIZE]u8,

    pub fn init(spi_instance: hal.spi.SPI, cs: hal.gpio.Pin, dc: hal.gpio.Pin, rst: hal.gpio.Pin, busy: hal.gpio.Pin) Self {
        return Self{
            .spi = spi_instance,
            .cs_pin = cs,
            .dc_pin = dc,
            .rst_pin = rst,
            .busy_pin = busy,
            .buffer = std.mem.zeroes([BUFFER_SIZE]u8),
        };
    }

    pub fn reset(self: Self) void {
        self.rst_pin.put(0);
        time.sleep_ms(10);
        self.rst_pin.put(1);
        time.sleep_ms(10);
    }

    pub fn initDisplay(self: Self) void {
        self.reset();

        self.sendCommand(CMD_SW_RESET);
        time.sleep_ms(10);

        self.sendCommand(CMD_DRIVER_OUTPUT_CONTROL);
        self.sendData(&.{ (HEIGHT - 1) & 0xFF, (HEIGHT - 1) >> 8, 0x00 });

        self.sendCommand(CMD_DATA_ENTRY_MODE_SETTING);
        self.sendData(&.{0x03});

        self.sendCommand(CMD_RAM_X_ADDRESS_START_END);
        self.sendData(&.{ 0x00, (WIDTH - 1) & 0xFF });

        self.sendCommand(CMD_RAM_Y_ADDRESS_START_END);
        self.sendData(&.{ 0x00, 0x00, (HEIGHT - 1) & 0xFF, (HEIGHT - 1) >> 8 });

        self.sendCommand(CMD_BORDER_WAVEFORM_CONTROL);
        self.sendData(&.{0x01});

        self.sendCommand(CMD_TCON_SETTING);
        self.sendData(&.{0x22});

        self.sendCommand(CMD_TCON_RESOLUTION);
        self.sendData(&.{ WIDTH & 0xFF, WIDTH >> 8, HEIGHT & 0xFF, HEIGHT >> 8 });

        self.sendCommand(CMD_SOURCE_AND_GATE_START_SETTING);
        self.sendData(&.{0x00});

        self.sendCommand(CMD_SET_DUMMY_LINE_PERIOD);
        self.sendData(&.{0x1A});

        self.sendCommand(CMD_SET_GATE_TIME);
        self.sendData(&.{0x08});

        self.sendCommand(CMD_WRITE_VCOM_REGISTER);
        self.sendData(&.{0x3C});

        self.sendCommand(CMD_WRITE_LUT_REGISTER);
        self.sendData(&lut_full_update);
    }

    pub fn clear(self: *Self) void {
        @memset(self.buffer[0..], 0xFF); // White screen
    }

    pub fn setPixel(self: *Self, x: u16, y: u16, color: bool) void {
        if (x >= WIDTH or y >= HEIGHT) return;

        const byte_index = x + (y / 8) * WIDTH;
        const bit_mask = @as(u8, 1) << @intCast(y % 8);

        if (color) {
            self.buffer[byte_index] &= ~bit_mask; // Black
        } else {
            self.buffer[byte_index] |= bit_mask; // White
        }
    }

    pub fn displayText(self: *Self, text: []const u8, x: u16, y: u16) void {
        // Simple 5x7 font rendering (basic implementation)
        const font_5x7 = [_][5]u8{
            [5]u8{ 0x00, 0x00, 0x00, 0x00, 0x00 }, // ' '
            [5]u8{ 0x00, 0x00, 0x5F, 0x00, 0x00 }, // '!'
            [5]u8{ 0x00, 0x07, 0x00, 0x07, 0x00 }, // '"'
            // Add more characters as needed...
        };

        for (text, 0..) |char, i| {
            if (char >= font_5x7.len) continue;

            const char_x = x + @as(u16, @intCast(i * 6));
            if (char_x + 5 >= WIDTH) break;

            const font_data = font_5x7[char];
            for (font_data, 0..) |byte, row| {
                for (0..5) |col| {
                    const pixel_x = char_x + @as(u16, @intCast(col));
                    const pixel_y = y + @as(u16, @intCast(row));
                    if (pixel_x < WIDTH and pixel_y < HEIGHT) {
                        self.setPixel(pixel_x, pixel_y, (byte & (@as(u8, 1) << @intCast(4 - col))) != 0);
                    }
                }
            }
        }
    }

    pub fn displayNumber(self: *Self, num: u16, x: u16, y: u16) void {
        // Convert number to string and display
        var buf: [6]u8 = undefined;
        const str = std.fmt.bufPrintIntToSlice(&buf, num, 10, .lower, .{});
        self.displayText(str, x, y);
    }

    pub fn update(self: Self) void {
        self.sendCommand(CMD_RAM_X_ADDRESS_COUNTER);
        self.sendData(&.{0x00});

        self.sendCommand(CMD_RAM_Y_ADDRESS_COUNTER);
        self.sendData(&.{ 0x00, 0x00 });

        self.sendCommand(CMD_WRITE_RAM);

        self.dc_pin.put(1); // Data mode
        self.cs_pin.put(0); // CS active

        _ = self.spi.write(self.buffer[0..]);

        self.cs_pin.put(1); // CS inactive

        self.sendCommand(CMD_DISPLAY_UPDATE_CONTROL_2);
        self.sendData(&.{0xC7});
        self.sendCommand(CMD_MASTER_ACTIVATION);

        self.waitUntilIdle();
    }

    pub fn waitUntilIdle(self: Self) void {
        while (self.busy_pin.read() == 1) {
            time.sleep_ms(10);
        }
    }

    fn sendCommand(self: Self, cmd: u8) void {
        self.dc_pin.put(0); // Command mode
        self.cs_pin.put(0); // CS active
        _ = self.spi.write(&.{cmd});
        self.cs_pin.put(1); // CS inactive
    }

    fn sendData(self: Self, data: []const u8) void {
        self.dc_pin.put(1); // Data mode
        self.cs_pin.put(0); // CS active
        _ = self.spi.write(data);
        self.cs_pin.put(1); // CS inactive
    }

    pub fn sleep(self: Self) void {
        self.sendCommand(CMD_DEEP_SLEEP_MODE);
        self.sendData(&.{0x01});
    }
};
