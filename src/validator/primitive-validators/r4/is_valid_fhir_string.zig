const std = @import("std");

const MAX_LEN: usize = 1_048_576;

/// [ \r\n\t\S]+ SHALL NOT Exceed character limit 1_048_576
pub fn isValidFhirString(s: []const u8) bool {
    if (s.len == 0) return false;

    if (s.len <= MAX_LEN) return true;

    if (s.len > MAX_LEN * 4) return false;

    const char_count = std.unicode.utf8CountCodepoints(s) catch return false;
    return char_count <= MAX_LEN;
}

test "R4 - isValidFhirString: happy path" {
    var result = isValidFhirString("test");
    try std.testing.expect(result);

    result = isValidFhirString(" test \n");
    try std.testing.expect(result);

    const s: [MAX_LEN]u8 = @splat(0);
    result = isValidFhirString(&s);
    try std.testing.expect(result);
}

test "R4 - isValidFhirString: empty string" {
    const result = isValidFhirString("");
    try std.testing.expect(!result);
}

test "R4 - isValidFhirString: too long" {
    const s: [MAX_LEN + 1]u8 = @splat(0);
    var result = isValidFhirString(&s);
    try std.testing.expect(!result);

    const byte_s: [(MAX_LEN + 1) * 4]u8 = @splat(0);
    result = isValidFhirString(&byte_s);
    try std.testing.expect(!result);
}
