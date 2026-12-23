pub const generated_mod = @import("generated/fhir.zig");
pub const utils_mod = @import("utils.zig");

pub const generated = @import("generated/fhir.zig");
pub const utils = @import("utils.zig");
pub const Primitives = @import("primitives.zig").Primitives;

test {
    _ = @import("primitives.zig");
}
