const std = @import("std");
const shared = @import("../shared/mod.zig");

pub fn isValidFhirDecimal(s: []const u8) bool {
    return shared.isValidFhirDecimal(s, 18, 17, 9);
}

test "R5 isValidFhirDecimal - happy length tests" {
    var result = isValidFhirDecimal("123456789012345678");
    try std.testing.expect(result);

    result = isValidFhirDecimal("1.2345678901234567");
    try std.testing.expect(result);

    result = isValidFhirDecimal("0.12345678901234567");
    try std.testing.expect(result);

    result = isValidFhirDecimal("1234567890.12345678");
    try std.testing.expect(result);

    result = isValidFhirDecimal("1e123456789");
    try std.testing.expect(result);

    result = isValidFhirDecimal("1e123456789");
    try std.testing.expect(result);

    result = isValidFhirDecimal("1.2e+123456789");
    try std.testing.expect(result);

    result = isValidFhirDecimal("1.2e-123456789");
    try std.testing.expect(result);
}

test "R5 isValidFhirDecimal - invalid length tests" {
    var result = isValidFhirDecimal("1234567890123456789");
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1.234567890123456780");
    try std.testing.expect(!result);

    result = isValidFhirDecimal("12.34567890123456789");
    try std.testing.expect(!result);

    result = isValidFhirDecimal("0.123456789012345678");
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1e1234567890");
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1.23e-1234567890");
    try std.testing.expect(!result);
}
