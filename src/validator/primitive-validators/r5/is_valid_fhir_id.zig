const std = @import("std");
const shared = @import("../shared/mod.zig");

/// [A-Za-z0-9\-\.]{1,64}
pub fn isValidFhirId(s: []const u8) bool {
    return shared.isValidFhirId(s);
}
