const std = @import("std");
const validators = @import("primitive_validators.zig");

// test for id primitive
test "isValidFhirId - happy case" {
    const result = validators.isValidFhirId("Zig-rules-the-WORLD-9876543210.");
    try std.testing.expect(result);
}

test "isValidFhirId - empty string" {
    const result = validators.isValidFhirId("");
    try std.testing.expect(!result);
}

test "isValidFhirId - bad symbols" {
    const result = validators.isValidFhirId("/^&");
    try std.testing.expect(!result);
}

test "isValidFhirId - long" {
    // Can you tell what keyboard layout I'm using??
    const result = validators.isValidFhirId("oairsentoariestnraoistenraositenarsoitenarstoiernstoiaresntraoisetnarositenrsotienarstoien");
    try std.testing.expect(!result);
}

// test for boolean primitive
test "isValidFhirBoolean - true" {
    const result = validators.isValidFhirBoolean("true");
    try std.testing.expect(result);
}

test "isValidFhirBoolean - false" {
    const result = validators.isValidFhirBoolean("false");
    try std.testing.expect(result);
}

test "isValidFhirBoolean - empty" {
    const result = validators.isValidFhirBoolean("");
    try std.testing.expect(!result);
}

test "isValidFhirBoolean - bad string" {
    const result = validators.isValidFhirBoolean("zig");
    try std.testing.expect(!result);
}

//test for uri primitive
test "isValidFhirUri - happy case" {
    const result = validators.isValidFhirUri("https://ziglang.org");
    try std.testing.expect(result);
}

test "isValidFhirUri - empty" {
    const result = validators.isValidFhirUri("");
    try std.testing.expect(result);
}

test "isValidFhirUri - newline" {
    var result = validators.isValidFhirUri("\n");
    try std.testing.expect(!result);

    result = validators.isValidFhirUri(" ");
    try std.testing.expect(!result);

    result = validators.isValidFhirUri("\t");
    try std.testing.expect(!result);

    result = validators.isValidFhirUri("\r");
    try std.testing.expect(!result);
}

// test for uri canonical
test "isValidFhirCanonical - happy case" {
    const result = validators.isValidFhirUri("https://ziglang.org");
    try std.testing.expect(result);
}

test "isValidFhirCanonical - empty" {
    const result = validators.isValidFhirUri("");
    try std.testing.expect(result);
}

test "isValidFhirCanonical - whitespace" {
    var result = validators.isValidFhirUri("\n");
    try std.testing.expect(!result);

    result = validators.isValidFhirUri(" ");
    try std.testing.expect(!result);

    result = validators.isValidFhirUri("\t");
    try std.testing.expect(!result);

    result = validators.isValidFhirUri("\r");
    try std.testing.expect(!result);
}

// test for code
test "isValidFhirCode - happy path" {
    var result = validators.isValidFhirCode("Zig-rules-the-WORLD-9876543210.");
    try std.testing.expect(result);

    result = validators.isValidFhirCode("zig build run");
    try std.testing.expect(result);
}

test "isValidFhirCode - empty string" {
    const result = validators.isValidFhirCode("");
    try std.testing.expect(!result);
}

test "isValidFhirCode - whitespace" {
    var result = validators.isValidFhirCode(" ");
    try std.testing.expect(!result);

    result = validators.isValidFhirCode("\t");
    try std.testing.expect(!result);

    result = validators.isValidFhirCode("\n");
    try std.testing.expect(!result);

    result = validators.isValidFhirCode("a  b");
    try std.testing.expect(!result);

    result = validators.isValidFhirCode("oieanrst ");
    try std.testing.expect(!result);
}
