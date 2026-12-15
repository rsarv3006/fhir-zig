const shared = @import("../shared/mod.zig");

pub fn isValidFhirTime(s: []const u8) bool {
    return shared.isValidFhirTime(s, -1);
}
