const std = @import("std");

/// \S*
pub fn isValidFhirUri(s: []const u8) bool {
    for (s) |c| {
        switch (c) {
            ' ',
            '\n',
            '\t',
            '\r',
            => return false,
            else => {},
        }
    }
    return true;
}

test "shared isValidFhirUri - happy case" {
    const result = isValidFhirUri("https://ziglang.org");
    try std.testing.expect(result);
}

test "shared isValidFhirUri - empty" {
    const result = isValidFhirUri("");
    try std.testing.expect(result);
}

test "shared isValidFhirUri - newline" {
    var result = isValidFhirUri("\n");
    try std.testing.expect(!result);

    result = isValidFhirUri(" ");
    try std.testing.expect(!result);

    result = isValidFhirUri("\t");
    try std.testing.expect(!result);

    result = isValidFhirUri("\r");
    try std.testing.expect(!result);
}
