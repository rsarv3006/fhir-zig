const std = @import("std");

/// [A-Za-z0-9\-\.]{1,64}
pub fn isValidFhirId(s: []const u8) bool {
    if (s.len == 0 or s.len > 64) return false;

    for (s) |c| {
        switch (c) {
            'A'...'Z', 'a'...'z', '0'...'9', '-', '.' => {},
            else => return false,
        }
    }

    return true;
}

test "shared isValidFhirId - happy case" {
    const result = isValidFhirId("Zig-rules-the-WORLD-9876543210.");
    try std.testing.expect(result);
}

test "shared isValidFhirId - empty string" {
    const result = isValidFhirId("");
    try std.testing.expect(!result);
}

test "shared isValidFhirId - bad symbols" {
    const result = isValidFhirId("/^&");
    try std.testing.expect(!result);
}

test "shared isValidFhirId - long" {
    // Can you tell what keyboard layout I'm using??
    const result = isValidFhirId("oairsentoariestnraoistenraositenarsoitenarstoiernstoiaresntraoisetnarositenrsotienarstoien");
    try std.testing.expect(!result);
}
