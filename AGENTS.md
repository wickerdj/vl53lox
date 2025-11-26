# VL53L0X Zig Project - Agent Guidelines

## Build Commands
- `zig build` - Build the project
- `zig build test` - Run all tests
- `zig test src/main.zig` - Run single test file
- `zig build-exe src/main.zig` - Build executable directly
- `zig fmt` - Format code according to Zig standards

## Code Style Guidelines
- Use Zig's built-in formatter (`zig fmt`) for all code
- Import statements at top, grouped by standard library then local imports
- Use `const` for immutable values, `var` only when necessary
- Function names: camelCase (e.g., `initSensor`, `readDistance`)
- Struct/enum names: PascalCase (e.g., `VL53L0X`, `SensorState`)
- Error handling: Use `!` error union syntax, handle errors with `catch` or `try`
- Use explicit types where possible, leverage type inference for brevity
- Document public functions with doc comments (`///`)
- Prefer `std.mem.Allocator` for memory management
- Use `defer` for cleanup operations

## Testing
- Unit tests in same file using `test` blocks
- Integration tests in separate `tests/` directory
- Use `expect` for assertions: `try testing.expect(actual == expected)`

## Hardware Specific
- VL53L0X I2C communication via `std.os.linux` or hardware abstraction layer
- Sensor initialization sequence must be followed exactly
- Handle I2C errors gracefully with retry logic