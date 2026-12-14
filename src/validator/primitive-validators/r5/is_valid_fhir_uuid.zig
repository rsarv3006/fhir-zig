const shared = @import("../shared/mod.zig");

pub fn isValidFhirUuid(s: []const u8) bool {
    return shared.isValidFhirUuid(s);
}
