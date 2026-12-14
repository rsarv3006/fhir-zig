const std = @import("std");
const isValidFhirCanonical = @import("./is_valid_fhir_canonical.zig").isValidFhirCanonical;

pub fn isValidFhirUri(s: []const u8) bool {
    if (s.len == 0) return false;
    return isValidFhirCanonical(s);
}

test "shared isValidFhirUri - happy case" {
    const result = isValidFhirUri("https://ziglang.org");
    try std.testing.expect(result);
}

test "shared isValidFhirUri - empty" {
    const result = isValidFhirUri("");
    try std.testing.expect(!result);
}

test "shared isValidFhirUri - whitespace" {
    var result = isValidFhirUri("\n");
    try std.testing.expect(!result);

    result = isValidFhirUri(" ");
    try std.testing.expect(!result);

    result = isValidFhirUri("\t");
    try std.testing.expect(!result);

    result = isValidFhirUri("\r");
    try std.testing.expect(!result);
}
