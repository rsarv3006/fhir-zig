pub const r4 = @import("r4/mod.zig");
pub const r5 = @import("r5/primitive_validators.zig");

test {
    _ = @import("r4/mod.zig");
    _ = @import("r5/primitive_validators_test.zig");
}
