const std = @import("std");

// TODO: Handle edge case with multiple leading zeros

/// [0]|([1-9][0-9]*) (range 1..2147483647)
pub fn isValidFhirUnsignedInteger(s: []const u8) bool {
    if (s.len == 0 or s.len > 10) return false;

    switch (s[0]) {
        '1'...'9' => {},
        '0' => {
            if (s.len == 1) {
                return true;
            } else {
                return false;
            }
        },
        else => return false,
    }

    for (s[1..]) |c| {
        switch (c) {
            '0'...'9' => {},
            else => return false,
        }
    }

    if (s.len == 10) {
        const max = "2147483647";
        if (std.mem.order(u8, s, max) == .gt) return false;
    }

    return true;
}

test "shared isValidPositiveInteger - good number" {
    const result = isValidFhirUnsignedInteger("987498");
    try std.testing.expect(result);
}

test "shared isValidPositiveInteger - max - 1" {
    const result = isValidFhirUnsignedInteger("2147483646");
    try std.testing.expect(result);
}

test "shared isValidPositiveInteger - max" {
    const result = isValidFhirUnsignedInteger("2147483647");
    try std.testing.expect(result);
}

test "shared isValidPositiveInteger - empty string" {
    const result = isValidFhirUnsignedInteger("");
    try std.testing.expect(!result);
}

test "shared isValidPositiveInteger - negative number" {
    const result = isValidFhirUnsignedInteger("-128");
    try std.testing.expect(!result);
}

test "shared isValidPositiveInteger - overflow" {
    const result = isValidFhirUnsignedInteger("128987293847923847");
    try std.testing.expect(!result);
}

test "shared isValidPositiveInteger - zero" {
    const result = isValidFhirUnsignedInteger("0");
    try std.testing.expect(result);
}

test "shared isValidPositiveInteger - zero led number" {
    const result = isValidFhirUnsignedInteger("01");
    try std.testing.expect(!result);
}

test "shared isValidPositiveInteger - max + 1" {
    const result = isValidFhirUnsignedInteger("2147483648");
    try std.testing.expect(!result);
}
