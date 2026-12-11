const std = @import("std");
const shared = @import("../shared/mod.zig");

/// true|false
pub fn isValidFhirBoolean(s: []const u8) bool {
    return shared.isValidFhirBoolean(s);
}
