const std = @import("std");
const shared = @import("../shared/mod.zig");

pub fn isValidFhirInstant(s: []const u8) bool {
    return shared.isValidFhirInstant(s, -1);
}

test "R4 isValidFhirInstant" {
    const result = isValidFhirInstant("2026-12-25T12:30:00.121212345678998Z");
    try std.testing.expect(result);
}
