const std = @import("std");

/// +?[1-9][0-9]*  (range 1..2147483647)
pub fn isValidFhirPositiveInteger(s: []const u8) bool {
    if (s.len == 0 or s.len > 11) return false;

    var start: usize = 0;

    switch (s[0]) {
        '1'...'9' => {},
        '+' => {
            if (s.len == 1) return false;
            start = 1;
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
        if (std.mem.order(u8, digits, "2147483647") == .gt) return false;
    }

    return true;
}

test "R4 isValidFhirPositiveInteger - good number" {
    var result = isValidFhirPositiveInteger("987498");
    try std.testing.expect(result);

    result = isValidFhirPositiveInteger("+230");
    try std.testing.expect(result);
}

test "R4 isValidFhirPositiveInteger - max - 1" {
    const result = isValidFhirPositiveInteger("2147483646");
    try std.testing.expect(result);
}

test "R4 isValidFhirPositiveInteger - max" {
    var result = isValidFhirPositiveInteger("2147483647");
    try std.testing.expect(result);

    result = isValidFhirPositiveInteger("+2147483647");
    try std.testing.expect(result);
}

test "R4 isValidFhirPositiveInteger - edge case size 10 with +" {
    const result = isValidFhirPositiveInteger("+214748364");
    try std.testing.expect(result);
}

test "R4 isValidFhirPositiveInteger - empty string" {
    const result = isValidFhirPositiveInteger("");
    try std.testing.expect(!result);
}

test "R4 isValidFhirPositiveInteger - negative number" {
    const result = isValidFhirPositiveInteger("-128");
    try std.testing.expect(!result);
}

test "R4 isValidFhirPositiveInteger - overflow" {
    const result = isValidFhirPositiveInteger("128987293847923847");
    try std.testing.expect(!result);
}

test "R4 isValidFhirPositiveInteger - zero" {
    const result = isValidFhirPositiveInteger("0");
    try std.testing.expect(!result);
}

test "R4 isValidFhirPositiveInteger - max + 1" {
    const result = isValidFhirPositiveInteger("2147483648");
    try std.testing.expect(!result);
}
