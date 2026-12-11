const std = @import("std");

/// true|false
pub fn isValidFhirBoolean(s: []const u8) bool {
    return (std.mem.eql(u8, "true", s) or std.mem.eql(u8, "false", s));
}

test "shared isValidFhirBoolean - true" {
    const result = isValidFhirBoolean("true");
    try std.testing.expect(result);
}

test "shared isValidFhirBoolean - false" {
    const result = isValidFhirBoolean("false");
    try std.testing.expect(result);
}

test "shared isValidFhirBoolean - empty" {
    const result = isValidFhirBoolean("");
    try std.testing.expect(!result);
}

test "shared isValidFhirBoolean - bad string" {
    const result = isValidFhirBoolean("zig");
    try std.testing.expect(!result);
}
