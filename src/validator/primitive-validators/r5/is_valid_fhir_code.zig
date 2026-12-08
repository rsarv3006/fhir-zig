const std = @import("std");

/// [^\s]+( [^\s]+)*
pub fn isValidFhirCode(s: []const u8) bool {
    if (s.len == 0) return false;
    var in_token = false;
    var was_last_space = false;

    for (s) |c| {
        if (c == ' ') {
            if (!in_token or was_last_space) {
                return false;
            }
            was_last_space = true;
            in_token = false;
        } else if (c == '\t' or c == '\n' or c == '\r') {
            return false;
        } else {
            in_token = true;
            was_last_space = false;
        }
    }
    return !was_last_space;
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
