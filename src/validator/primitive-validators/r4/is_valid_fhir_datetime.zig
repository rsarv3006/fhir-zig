const std = @import("std");
const shared = @import("../shared/mod.zig");

pub fn isValidFhirDatetime(s: []const u8) bool {
    return shared.isValidFhirDatetime(s, -1);
}

test "R4 isValidFhirDatetime" {
    const result = isValidFhirDatetime("2026-12-25T12:30:00.12345678998Z");
    try std.testing.expect(result);
}
