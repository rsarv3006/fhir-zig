const std = @import("std");

/// [^\s]+(\s[^\s]+)*
pub fn isValidFhirCode(s: []const u8) bool {
    if (s.len == 0) return false;

    var in_token = false;
    var was_last_a_whitespace = false;

    for (s) |c| {
        if (c == ' ' or c == '\t' or c == '\n' or c == '\r') {
            if (!in_token or was_last_a_whitespace) {
                return false;
            }
            was_last_a_whitespace = true;
            in_token = false;
        } else {
            in_token = true;
            was_last_a_whitespace = false;
        }
    }

    return !was_last_a_whitespace;
}

test "isValidFhirCode - happy path" {
    var result = isValidFhirCode("Zig-rules-the-WORLD-9876543210.");
    try std.testing.expect(result);

    result = isValidFhirCode("zig build run");
    try std.testing.expect(result);
}

test "isValidFhirCode - empty string" {
    const result = isValidFhirCode("");
    try std.testing.expect(!result);
}

test "isValidFhirCode - whitespace" {
    var result = isValidFhirCode(" ");
    try std.testing.expect(!result);

    result = isValidFhirCode("\t");
    try std.testing.expect(!result);

    result = isValidFhirCode("\n");
    try std.testing.expect(!result);

    result = isValidFhirCode("a  b");
    try std.testing.expect(!result);

    result = isValidFhirCode("oieanrst ");
    try std.testing.expect(!result);
}
