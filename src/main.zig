const std = @import("std");
const microzig = @import("microzig");
const hal = microzig.hal;
const time = hal.time;

// Compile-time pin configuration
const pin_config = hal.pins.GlobalConfiguration{
    .GPIO25 = .{
        .name = "led",
        .direction = .out,
    },
    // VL53L0X I2C pins
    .GPIO2 = .{
        .name = "sda",
        .direction = .in,
    },
    .GPIO3 = .{
        .name = "scl",
        .direction = .in,
    },
    .GPIO4 = .{
        .name = "xshut",
        .direction = .out,
    },
    // e-Paper SPI pins
    .GPIO11 = .{
        .name = "mosi",
        .direction = .out,
    },
    .GPIO12 = .{
        .name = "miso",
        .direction = .in,
    },
    .GPIO10 = .{
        .name = "sck",
        .direction = .out,
    },
    .GPIO9 = .{
        .name = "cs",
        .direction = .out,
    },
    .GPIO8 = .{
        .name = "dc",
        .direction = .out,
    },
    .GPIO7 = .{
        .name = "rst",
        .direction = .out,
    },
    .GPIO6 = .{
        .name = "busy",
        .direction = .in,
    },
};

const pins = pin_config.pins();

// Simple VL53L0X simulation for demo
const VL53L0XSimulator = struct {
    pub fn init(xshut: hal.gpio.Pin) void {
        xshut.put(1); // Enable sensor
    }

    var distance_counter: u16 = 500;

    pub fn readDistance() u16 {
        // Simulate distance reading (100-2000mm)
        distance_counter = if (distance_counter >= 2000) 100 else distance_counter + 10;
        return distance_counter;
    }
};

// Simple e-Paper simulation for demo
const EPaperSimulator = struct {
    pub fn init(rst: hal.gpio.Pin, cs: hal.gpio.Pin, dc: hal.gpio.Pin) void {
        rst.put(1);
        cs.put(1);
        dc.put(0);
    }

    pub fn clear() void {
        // Simulate clearing display
    }

    pub fn displayText(text: []const u8, x: u16, y: u16) void {
        _ = text;
        _ = x;
        _ = y;
        // Simulate displaying text (blink LED to show activity)
    }

    pub fn displayNumber(num: u16, x: u16, y: u16) void {
        _ = num;
        _ = x;
        _ = y;
        // Simulate displaying number
    }

    pub fn update() void {
        // Simulate display update
    }
};

pub fn main() !void {
    pin_config.apply();

    // Initialize VL53L0X
    VL53L0XSimulator.init(pins.xshut);

    // Initialize e-Paper
    EPaperSimulator.init(pins.rst, pins.cs, pins.dc);
    EPaperSimulator.clear();

    // Display startup message
    EPaperSimulator.displayText("VL53L0X Distance", 10, 10);
    EPaperSimulator.displayText("Measurement", 10, 25);
    EPaperSimulator.update();

    // Main measurement loop
    var counter: u32 = 0;
    while (true) {
        const distance = VL53L0XSimulator.readDistance();

        // Update display every 10 iterations
        if (counter % 10 == 0) {
            EPaperSimulator.clear();
            EPaperSimulator.displayText("Distance:", 10, 10);
            EPaperSimulator.displayNumber(distance, 80, 10);
            EPaperSimulator.displayText("mm", 120, 10);
            EPaperSimulator.update();
        }

        // Blink LED to show activity (faster = closer)
        const blink_delay = @max(50, distance / 20);
        pins.led.toggle();
        time.sleep_ms(blink_delay);

        counter += 1;
    }
}
