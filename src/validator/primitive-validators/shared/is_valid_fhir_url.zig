const std = @import("std");
const shared = @import("std");
const isValidFhirUri = @import("is_valid_fhir_uri.zig").isValidFhirUri;

pub fn isValidFhirUrl(s: []const u8) bool {
    return isValidFhirUri(s);
}

test "shared isValidFhirUri - happy case" {
    const result = isValidFhirUrl("https://ziglang.org");
    try std.testing.expect(result);
}

test "shared isValidFhirUri - empty" {
    const result = isValidFhirUrl("");
    try std.testing.expect(!result);
}

test "shared isValidFhirUri - whitespace" {
    var result = isValidFhirUrl("\n");
    try std.testing.expect(!result);

    result = isValidFhirUrl(" ");
    try std.testing.expect(!result);

    result = isValidFhirUrl("\t");
    try std.testing.expect(!result);

    result = isValidFhirUrl("\r");
    try std.testing.expect(!result);
}
