const std = @import("std");

/// [0]|[-+]?[1-9][0-9]* (range −2,147,483,648..2,147,483,647)
pub fn isValidFhirInteger(s: []const u8) bool {
    if (s.len == 0 or s.len > 11) return false;

    var start: usize = 0;

    var is_negative = false;

    switch (s[0]) {
        '1'...'9' => {},
        '+', '-' => {
            if (s.len == 1) return false;
            if (s.len == 2 and s[1] == '0') return false;
            start = 1;

            if (s[0] == '-') is_negative = true;
        },
        '0' => {
            if (s.len == 1) return true;
        },
        else => return false,
    }

    switch (s[start]) {
        '1'...'9' => {},
        else => return false,
    }

    for (s[start + 1 ..]) |c| {
        switch (c) {
            '0'...'9' => {},
            else => return false,
        }
    }

    const digits = s[start..];
    if (digits.len == 10) {
        if (is_negative) {
            if (std.mem.order(u8, digits, "2147483648") == .gt) return false;
        } else {
            if (std.mem.order(u8, digits, "2147483647") == .gt) return false;
        }
    }

    return true;
}

test "shared isValidFhirInteger - good number" {
    var result = isValidFhirInteger("987498");
    try std.testing.expect(result);

    result = isValidFhirInteger("+230");
    try std.testing.expect(result);

    result = isValidFhirInteger("-2330");
    try std.testing.expect(result);

    result = isValidFhirInteger("0");
    try std.testing.expect(result);
}

test "shared isValidFhirInteger - max - 1" {
    const result = isValidFhirInteger("2147483646");
    try std.testing.expect(result);
}

test "shared isValidFhirInteger - max" {
    var result = isValidFhirInteger("2147483647");
    try std.testing.expect(result);

    result = isValidFhirInteger("+2147483647");
    try std.testing.expect(result);
}

test "shared isValidFhirInteger - min" {
    const result = isValidFhirInteger("-2147483648");
    try std.testing.expect(result);
}

test "shared isValidFhirInteger - edge case size 10 with +" {
    const result = isValidFhirInteger("+214748364");
    try std.testing.expect(result);
}

test "shared isValidFhirInteger - empty string" {
    const result = isValidFhirInteger("");
    try std.testing.expect(!result);
}

test "shared isValidFhirInteger - overflow" {
    const result = isValidFhirInteger("128987293847923847");
    try std.testing.expect(!result);
}

test "shared isValidFhirInteger - zero" {
    const result = isValidFhirInteger("0");
    try std.testing.expect(result);
}

test "shared isValidFhirInteger - +0" {
    const result = isValidFhirInteger("+0");
    try std.testing.expect(!result);
}

test "shared isValidFhirInteger - -0" {
    const result = isValidFhirInteger("-0");
    try std.testing.expect(!result);
}

test "shared isValidFhirInteger - max + 1" {
    const result = isValidFhirInteger("2147483648");
    try std.testing.expect(!result);
}

test "shared isValidFhirInteger - min - 1" {
    const result = isValidFhirInteger("-2147483649");
    try std.testing.expect(!result);
}
