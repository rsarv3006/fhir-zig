const shared = @import("../shared/mod.zig");

/// \S*
pub fn isValidFhirUri(s: []const u8) bool {
    return shared.isValidFhirUri(s);
}
