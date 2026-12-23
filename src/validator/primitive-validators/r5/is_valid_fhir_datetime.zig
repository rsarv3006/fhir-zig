const std = @import("std");
const shared = @import("../shared/mod.zig");

pub fn isValidFhirDatetime(s: []const u8) bool {
    std.log.warn("top of r5 fhir datetime - {s}", .{s});
    return shared.isValidFhirDatetime(s, 9);
}

test "R5 isValidFhirDatetime" {
    const result = isValidFhirDatetime("2026-12-25T12:30:00.121212345678998Z");
    try std.testing.expect(!result);
}
