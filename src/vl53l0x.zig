const std = @import("std");
const microzig = @import("microzig");
const hal = microzig.hal;
const time = hal.time;

/// VL53L0X-V2 Time-of-Flight distance sensor driver
pub const VL53L0X = struct {
    const Self = @This();
    const I2C_ADDRESS = 0x29;

    // VL53L0X Registers
    const REG_SYSRANGE_START = 0x00;
    const REG_SYSTEM_THRESH_HIGH = 0x0C;
    const REG_SYSTEM_THRESH_LOW = 0x0E;
    const REG_SYSTEM_SEQUENCE_CONFIG = 0x01;
    const REG_SYSTEM_RANGE_CONFIG = 0x09;
    const REG_SYSTEM_INTERMEASUREMENT_PERIOD = 0x04;
    const REG_SYSTEM_INTERRUPT_CONFIG_GPIO = 0x0A;
    const REG_SYSTEM_INTERRUPT_CLEAR = 0x0B;
    const REG_RESULT_INTERRUPT_STATUS = 0x13;
    const REG_RESULT_RANGE_STATUS = 0x14;
    const REG_RESULT_INTERRUPT_STATUS_MSB = 0x1B;
    const REG_RESULT_INTERRUPT_STATUS_LSB = 0x1C;
    const REG_RESULT_RANGE_STATUS_MSB = 0x1D;
    const REG_RESULT_RANGE_STATUS_LSB = 0x1E;
    const REG_RESULT_PEAK_SIGNAL_RATE_REF = 0xB0;
    const REG_ALGO_PART_TO_PART_RANGE_OFFSET_MM = 0x28;
    const REG_I2C_SLAVE_DEVICE_ADDRESS = 0x8A;
    const REG_MSRC_CONFIG_CONTROL = 0x60;
    const REG_PRE_RANGE_CONFIG_MIN_SNR = 0x27;
    const REG_PRE_RANGE_CONFIG_VALID_PHASE_LOW = 0x56;
    const REG_PRE_RANGE_CONFIG_VALID_PHASE_HIGH = 0x57;
    const REG_PRE_RANGE_MIN_COUNT_RATE_RTN_LIMIT = 0x64;
    const REG_FINAL_RANGE_CONFIG_MIN_SNR = 0x67;
    const REG_FINAL_RANGE_CONFIG_VALID_PHASE_LOW = 0x47;
    const REG_FINAL_RANGE_CONFIG_VALID_PHASE_HIGH = 0x48;
    const REG_FINAL_RANGE_CONFIG_MIN_COUNT_RATE_RTN_LIMIT = 0x44;
    const REG_PRE_RANGE_CONFIG_SIGMA_THRESH_HI = 0x61;
    const REG_PRE_RANGE_CONFIG_SIGMA_THRESH_LO = 0x62;
    const REG_PRE_RANGE_CONFIG_VCSEL_PERIOD = 0x50;
    const REG_PRE_RANGE_CONFIG_TIMEOUT_MACROP_HI = 0x51;
    const REG_PRE_RANGE_CONFIG_TIMEOUT_MACROP_LO = 0x52;
    const REG_SYSTEM_HISTOGRAM_BIN = 0x81;
    const REG_HISTOGRAM_CONFIG_INITIAL_PHASE_SELECT = 0x33;
    const REG_HISTOGRAM_CONFIG_READOUT_CTRL = 0x55;
    const REG_FINAL_RANGE_CONFIG_VCSEL_PERIOD = 0x70;
    const REG_FINAL_RANGE_CONFIG_TIMEOUT_MACROP_HI = 0x71;
    const REG_FINAL_RANGE_CONFIG_TIMEOUT_MACROP_LO = 0x72;
    const REG_CROSSTALK_COMPENSATION_PEAK_RATE_MCPS = 0x20;
    const REG_MSRC_CONFIG_TIMEOUT_MACROP = 0x46;
    const REG_SOFT_RESET_GO2_SOFT_RESET_N = 0xBF;
    const REG_IDENTIFICATION_MODEL_ID = 0xC0;
    const REG_IDENTIFICATION_REVISION_ID = 0xC2;
    const REG_OSC_CALIBRATE_VAL = 0xF8;
    const REG_GLOBAL_CONFIG_VCSEL_WIDTH = 0x32;
    const REG_GLOBAL_CONFIG_SPAD_ENABLES_REF_0 = 0xB0;
    const REG_GLOBAL_CONFIG_SPAD_ENABLES_REF_1 = 0xB1;
    const REG_GLOBAL_CONFIG_SPAD_ENABLES_REF_2 = 0xB2;
    const REG_GLOBAL_CONFIG_SPAD_ENABLES_REF_3 = 0xB3;
    const REG_GLOBAL_CONFIG_SPAD_ENABLES_REF_4 = 0xB4;
    const REG_GLOBAL_CONFIG_SPAD_ENABLES_REF_5 = 0xB5;
    const REG_GLOBAL_CONFIG_REF_EN_START_SELECT = 0xB6;
    const REG_DYNAMIC_SPAD_NUM_REQUESTED_REF_SPAD = 0x4E;
    const REG_DYNAMIC_SPAD_REF_EN_START_OFFSET = 0x4F;
    const REG_POWER_MANAGEMENT_GO1_POWER_FORCE = 0x80;
    const REG_GPIO_HV_MUX_ACTIVE_HIGH = 0x84;

    i2c: hal.i2c.I2C,
    xshut_pin: hal.gpio.Pin,

    pub fn init(i2c_instance: hal.i2c.I2C, xshut: hal.gpio.Pin) !Self {
        var sensor = Self{
            .i2c = i2c_instance,
            .xshut_pin = xshut,
        };

        // Reset sensor
        sensor.xshut_pin.put(0);
        time.sleep_ms(10);
        sensor.xshut_pin.put(1);
        time.sleep_ms(10);

        // Check model ID
        const model_id = try sensor.readReg(REG_IDENTIFICATION_MODEL_ID);
        if (model_id != 0xEE) {
            return error.InvalidModelId;
        }

        // Initialize sensor
        try sensor.initSensor();

        return sensor;
    }

    fn initSensor(self: Self) !void {
        // Soft reset
        try self.writeReg(REG_SOFT_RESET_GO2_SOFT_RESET_N, 0x00);
        time.sleep_ms(10);
        try self.writeReg(REG_SOFT_RESET_GO2_SOFT_RESET_N, 0x01);
        time.sleep_ms(10);

        // Disable MSRC and TCC
        try self.writeReg(REG_SYSTEM_SEQUENCE_CONFIG, 0xE8);

        // Configure SPADs
        try self.writeReg(REG_DYNAMIC_SPAD_NUM_REQUESTED_REF_SPAD, 0x2B);
        try self.writeReg(REG_DYNAMIC_SPAD_REF_EN_START_OFFSET, 0x00);
        try self.writeReg(REG_POWER_MANAGEMENT_GO1_POWER_FORCE, 0x01);

        // Configure ranging
        try self.writeReg(REG_SYSTEM_RANGE_CONFIG, 0x01);
        try self.writeReg(REG_MSRC_CONFIG_CONTROL, 0x12);
        try self.writeReg(REG_PRE_RANGE_CONFIG_MIN_SNR, 0x1A);
        try self.writeReg(REG_FINAL_RANGE_CONFIG_MIN_SNR, 0x1A);

        // Set timeout periods
        try self.writeReg(REG_PRE_RANGE_CONFIG_TIMEOUT_MACROP_HI, 0x00);
        try self.writeReg(REG_PRE_RANGE_CONFIG_TIMEOUT_MACROP_LO, 0x1E);
        try self.writeReg(REG_FINAL_RANGE_CONFIG_TIMEOUT_MACROP_HI, 0x00);
        try self.writeReg(REG_FINAL_RANGE_CONFIG_TIMEOUT_MACROP_LO, 0x1E);

        // Configure VCSEL periods
        try self.writeReg(REG_PRE_RANGE_CONFIG_VCSEL_PERIOD, 0x0C);
        try self.writeReg(REG_FINAL_RANGE_CONFIG_VCSEL_PERIOD, 0x0C);

        // Re-enable sequence
        try self.writeReg(REG_SYSTEM_SEQUENCE_CONFIG, 0xE8);
    }

    pub fn readDistance(self: Self) !u16 {
        // Start measurement
        try self.writeReg(REG_SYSRANGE_START, 0x01);

        // Wait for measurement completion
        var timeout: u32 = 0;
        while (timeout < 1000) : (timeout += 1) {
            const status = try self.readReg(REG_RESULT_INTERRUPT_STATUS);
            if (status & 0x07 != 0) {
                break;
            }
            time.sleep_ms(1);
        }

        if (timeout >= 1000) {
            return error.MeasurementTimeout;
        }

        // Read distance
        const distance_high = try self.readReg(REG_RESULT_RANGE_STATUS_MSB);
        const distance_low = try self.readReg(REG_RESULT_RANGE_STATUS_LSB);
        const distance = (@as(u16, distance_high) << 8) | distance_low;

        // Clear interrupt
        try self.writeReg(REG_SYSTEM_INTERRUPT_CLEAR, 0x01);

        return distance;
    }

    fn readReg(self: Self, reg: u8) !u8 {
        var buffer: [1]u8 = undefined;
        try self.i2c.writeRead(I2C_ADDRESS, &.{reg}, buffer[0..]);
        return buffer[0];
    }

    fn writeReg(self: Self, reg: u8, value: u8) !void {
        try self.i2c.write(I2C_ADDRESS, &.{ reg, value });
    }
};
