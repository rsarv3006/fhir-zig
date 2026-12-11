pub const r4 = @import("r4/mod.zig");
pub const r5 = @import("r5/mod.zig");

test {
    _ = @import("r4/mod.zig");
    _ = @import("r5/mod.zig");
    _ = @import("shared/mod.zig");
}
