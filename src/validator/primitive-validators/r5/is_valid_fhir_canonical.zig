const std = @import("std");
const shared = @import("../shared/mod.zig");

/// \S*
pub fn isValidFhirCanonical(s: []const u8) bool {
    return shared.isValidFhirCanonical(s);
}
