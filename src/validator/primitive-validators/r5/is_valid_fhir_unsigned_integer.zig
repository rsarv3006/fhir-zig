const shared = @import("../shared/mod.zig");

/// [0]|([1-9][0-9]*) (range 1..2147483647)
pub fn isValidFhirUnsignedInteger(s: []const u8) bool {
    return shared.isValidFhirUnsignedInteger(s);
}
