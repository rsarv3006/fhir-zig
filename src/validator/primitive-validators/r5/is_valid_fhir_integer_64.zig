const std = @import("std");

/// [0]|[-+]?[1-9][0-9]* (range -9,223,372,036,854,775,808..+9,223,372,036,854,775,807)
pub fn isValidFhirInteger64(s: []const u8) bool {
    if (s.len == 0 or s.len > 20) return false;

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
    if (digits.len == 19) {
        if (is_negative) {
            if (std.mem.order(u8, digits, "9223372036854775808") == .gt) return false;
        } else {
            if (std.mem.order(u8, digits, "9223372036854775807") == .gt) return false;
        }
    }

    return true;
}

test "R5 isValidFhirInteger64 - good number" {
    var result = isValidFhirInteger64("987498");
    try std.testing.expect(result);

    result = isValidFhirInteger64("+230");
    try std.testing.expect(result);

    result = isValidFhirInteger64("-2330");
    try std.testing.expect(result);

    result = isValidFhirInteger64("0");
    try std.testing.expect(result);
}

test "R5 isValidFhirInteger64 - max" {
    var result = isValidFhirInteger64("9223372036854775807");
    try std.testing.expect(result);

    result = isValidFhirInteger64("+9223372036854775807");
    try std.testing.expect(result);
}

test "R5 isValidFhirInteger64 - min" {
    const result = isValidFhirInteger64("-9223372036854775808");
    try std.testing.expect(result);
}

test "R5 isValidFhirInteger64 - edge case max size with +" {
    const result = isValidFhirInteger64("+9223372036854775807");
    try std.testing.expect(result);
}

test "R5 isValidFhirInteger64 - empty string" {
    const result = isValidFhirInteger64("");
    try std.testing.expect(!result);
}

test "R5 isValidFhirInteger64 - overflow" {
    const result = isValidFhirInteger64("9223372036854775807128987293847923847");
    try std.testing.expect(!result);
}

test "R5 isValidFhirInteger64 - zero" {
    const result = isValidFhirInteger64("0");
    try std.testing.expect(result);
}

test "R5 isValidFhirInteger64 - +0" {
    const result = isValidFhirInteger64("+0");
    try std.testing.expect(!result);
}

test "R5 isValidFhirInteger64 - -0" {
    const result = isValidFhirInteger64("-0");
    try std.testing.expect(!result);
}

test "R5 isValidFhirInteger64 - max + 1" {
    const result = isValidFhirInteger64("9223372036854775808");
    try std.testing.expect(!result);
}

test "R5 isValidFhirInteger64 - min - 1" {
    const result = isValidFhirInteger64("-9223372036854775809");
    try std.testing.expect(!result);
}
