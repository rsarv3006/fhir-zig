const shared = @import("../shared/mod.zig");

pub fn isValidFhirDate(s: []const u8) bool {
    return shared.isValidFhirDate(s);
}
