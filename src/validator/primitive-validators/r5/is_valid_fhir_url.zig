const shared = @import("../shared/mod.zig");

/// \S*
pub fn isValidFhirUrl(s: []const u8) bool {
    return shared.isValidFhirUrl(s);
}
