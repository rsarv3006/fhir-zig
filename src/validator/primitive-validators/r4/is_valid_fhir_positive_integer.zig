const std = @import("std");
// TODO: fix this to handle R4 with a + at the beginning

/// [1-9][0-9]*  (range 1..2147483647)
pub fn isValidPositiveInteger(s: []const u8) bool {
    if (s.len == 0 or s.len > 10) return false;

    switch (s[0]) {
        '1'...'9' => {},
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

test "isValidPositiveInteger - good number" {
    const result = isValidPositiveInteger("987498");
    try std.testing.expect(result);
}

test "isValidPositiveInteger - max - 1" {
    const result = isValidPositiveInteger("2147483646");
    try std.testing.expect(result);
}

test "isValidPositiveInteger - max" {
    const result = isValidPositiveInteger("2147483647");
    try std.testing.expect(result);
}

test "isValidPositiveInteger - empty string" {
    const result = isValidPositiveInteger("");
    try std.testing.expect(!result);
}

test "isValidPositiveInteger - negative number" {
    const result = isValidPositiveInteger("-128");
    try std.testing.expect(!result);
}

test "isValidPositiveInteger - overflow" {
    const result = isValidPositiveInteger("128987293847923847");
    try std.testing.expect(!result);
}

test "isValidPositiveInteger - zero" {
    const result = isValidPositiveInteger("0");
    try std.testing.expect(!result);
}

test "isValidPositiveInteger - max + 1" {
    const result = isValidPositiveInteger("2147483648");
    try std.testing.expect(!result);
}
