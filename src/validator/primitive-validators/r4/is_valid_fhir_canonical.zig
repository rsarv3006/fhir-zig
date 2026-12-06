const std = @import("std");

/// \S*
pub fn isValidFhirCanonical(s: []const u8) bool {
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

test "isValidFhirCanonical - happy case" {
    const result = isValidFhirCanonical("https://ziglang.org");
    try std.testing.expect(result);
}

test "isValidFhirCanonical - empty" {
    const result = isValidFhirCanonical("");
    try std.testing.expect(result);
}

test "isValidFhirCanonical - whitespace" {
    var result = isValidFhirCanonical("\n");
    try std.testing.expect(!result);

    result = isValidFhirCanonical(" ");
    try std.testing.expect(!result);

    result = isValidFhirCanonical("\t");
    try std.testing.expect(!result);

    result = isValidFhirCanonical("\r");
    try std.testing.expect(!result);
}
