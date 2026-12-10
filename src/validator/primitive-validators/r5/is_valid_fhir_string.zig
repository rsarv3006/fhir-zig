const std = @import("std");

const MAX_LEN: usize = 1_048_576;

/// ^[\s\S]+$ SHALL NOT Exceed character limit 1_048_576
pub fn isValidFhirString(s: []const u8) bool {
    if (s.len == 0) return false;

    if (s.len <= MAX_LEN) return true;

    if (s.len > MAX_LEN * 4) return false;

    const char_count = std.unicode.utf8CountCodepoints(s) catch return false;
    return char_count <= MAX_LEN;
}

test "R5 - isValidFhirString: happy path" {
    var result = isValidFhirString("test");
    try std.testing.expect(result);

    result = isValidFhirString(" test \n");
    try std.testing.expect(result);
}

test "R5 - isValidFhirString: empty string" {
    const result = isValidFhirString("");
    try std.testing.expect(!result);
}
