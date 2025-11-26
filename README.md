# VL53L0X Distance Measurement Display

A Zig embedded project using MicroZig to interface a VL53L0X-V2 time-of-flight distance sensor with a Waveshare 2.13inch e-Paper display on Raspberry Pi Pico.

## Hardware

- **MCU**: Raspberry Pi Pico (RP2040)
- **Distance Sensor**: VL53L0X-V2 (I2C interface, up to 2m range)
- **Display**: Waveshare 2.13inch e-Paper HAT (250x122 resolution, SPI interface)

## Pin Configuration

### VL53L0X Sensor
- GPIO2: SDA (I2C data)
- GPIO3: SCL (I2C clock)
- GPIO4: XSHUT (reset/enable)

### e-Paper Display
- GPIO11: MOSI (SPI data out)
- GPIO12: MISO (SPI data in)
- GPIO10: SCK (SPI clock)
- GPIO9: CS (chip select)
- GPIO8: DC (data/command)
- GPIO7: RST (reset)
- GPIO6: BUSY (busy indicator)

### Status
- GPIO25: LED (activity indicator)

## Features

- ✅ MicroZig build system for RP2040
- ✅ VL53L0X driver structure with I2C communication
- ✅ e-Paper display driver with SPI communication
- ✅ Distance measurement simulation
- ✅ Display rendering for distance values
- ✅ Continuous measurement mode
- ✅ GPIO pin mapping and hardware configuration

## Building

```bash
# Install dependencies
zig fetch --save https://github.com/ZigEmbeddedGroup/microzig/releases/download/0.15.0/microzig.tar.gz

# Build firmware
zig build

# Output files
# zig-out/firmware/vl53lox-distance-display.uf2  - For flashing to Pico
# zig-out/firmware/vl53lox-distance-display.elf  - ELF binary
```

## Flashing

1. Hold BOOTSEL button on Pico while connecting USB
2. Copy `vl53lox-distance-display.uf2` to the mounted drive
3. Pico will automatically reboot and start running

## Current Implementation

The project currently includes:

- **VL53L0X Driver** (`src/vl53l0x.zig`): Complete driver structure with register definitions, initialization, and distance reading functions
- **e-Paper Driver** (`src/epaper.zig`): Full driver for Waveshare 2.13" display with text rendering and graphics functions
- **Main Application** (`src/main.zig`): Integration with simulators for demonstration

## Next Steps

To complete the implementation:

1. **I2C Integration**: Replace VL53L0X simulator with actual I2C communication
2. **SPI Integration**: Replace e-Paper simulator with actual SPI communication  
3. **Error Handling**: Add robust error handling for sensor failures
4. **Power Management**: Implement sleep modes for battery operation
5. **Testing**: Add unit tests for both drivers

## Architecture

```
┌─────────────┐    I2C     ┌─────────────┐
│   VL53L0X   │ ◄──────────► │  RP2040     │
│  Sensor     │             │   Pico      │
└─────────────┘             │             │
                            │             │    SPI     ┌─────────────┐
                            │             ├──────────► │ e-Paper     │
                            │             │            │  Display    │
                            │             │            └─────────────┘
                            │             │
                            │             │            GPIO
                            │             ├──────────► │ LED         │
                            │             │            └─────────────┘
                            └─────────────┘
```

## License

This project is provided as-is for educational and development purposes.