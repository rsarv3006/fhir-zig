const std = @import("std");
const shared = @import("../shared/mod.zig");

pub fn isValidFhirDecimal(s: []const u8) bool {
    return shared.isValidFhirDecimal(s, -1, -1, -1);
}

test "R4 isValidFhirDecimal" {
    const result = isValidFhirDecimal("1.0e3");
    try std.testing.expect(result);
}
