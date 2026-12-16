const std = @import("std");

pub fn isValidFhirDate(s: []const u8) bool {
    if ((s.len != 4) and (s.len != 7) and (s.len != 10)) return false;

    for (s, 0..) |c, i| {
        switch (c) {
            '0'...'9' => {
                if (i == 4 or i == 7) return false;
            },
            '-' => {
                if (i != 4 and i != 7) return false;
            },
            else => return false,
        }
    }

    var pieces = std.mem.splitAny(u8, s, "-");
    var piece_count: u8 = 0;

    var is_leap_year: bool = false;
    var month: u8 = undefined;
    while (pieces.next()) |piece| {
        switch (piece_count) {
            0 => {
                // year
                if (std.mem.eql(u8, piece, "0000")) return false;
                const year = std.fmt.parseInt(u32, piece, 10) catch return false;
                is_leap_year = isLeapYear(year);
            },
            1 => {
                // month
                if (std.mem.eql(u8, piece, "00")) return false;
                if (std.mem.order(u8, piece, "12") == .gt) return false;
                month = std.fmt.parseInt(u8, piece, 10) catch return false;
            },
            2 => {
                // day
                if (std.mem.eql(u8, piece, "00")) return false;

                switch (month) {
                    4, 6, 9, 11 => {
                        if (std.mem.order(u8, piece, "30") == .gt) return false;
                    },
                    2 => {
                        if (is_leap_year) {
                            if (std.mem.order(u8, piece, "29") == .gt) return false;
                        } else {
                            if (std.mem.order(u8, piece, "28") == .gt) return false;
                        }
                    },
                    else => {
                        if (std.mem.order(u8, piece, "31") == .gt) return false;
                    },
                }
            },
            else => return false,
        }
        piece_count += 1;
    }

    return true;
}

fn isLeapYear(year: u32) bool {
    if (year % 4 == 0) {
        if (year % 100 == 0) {
            if (year % 400 == 0) {
                return true;
            }
            return false;
        }
        return true;
    }
    return false;
}

test "shared isValidFhirDate - happy path" {
    var result = isValidFhirDate("1970");
    try std.testing.expect(result);

    result = isValidFhirDate("1970-01");
    try std.testing.expect(result);

    result = isValidFhirDate("1970-01-01");
    try std.testing.expect(result);
}

test "shared isValidFhirDate - invalid year" {
    var result = isValidFhirDate("70");
    try std.testing.expect(!result);

    result = isValidFhirDate("0000");
    try std.testing.expect(!result);
}

test "shared isValidFhirDate - invalid month" {
    var result = isValidFhirDate("2023-00-15");
    try std.testing.expect(!result);

    result = isValidFhirDate("2023-13-15");
    try std.testing.expect(!result);
}

test "shared isValidFhirDate - invalid day" {
    var result = isValidFhirDate("2023-01-00");
    try std.testing.expect(!result);

    result = isValidFhirDate("2023-01-32");
    try std.testing.expect(!result);

    result = isValidFhirDate("2023-04-31");
    try std.testing.expect(!result);
}

test "shared isValidFhirDate - leap year" {
    var result = isValidFhirDate("2000-02-29");
    try std.testing.expect(result);

    result = isValidFhirDate("1900-02-28");
    try std.testing.expect(result);

    result = isValidFhirDate("2020-02-29");
    try std.testing.expect(result);
}

test "shared isValidFhirDate - leap year invalid" {
    var result = isValidFhirDate("1900-02-29");
    try std.testing.expect(!result);

    result = isValidFhirDate("2023-02-29");
    try std.testing.expect(!result);
}

test "shared isValidFhirDate" {
    var result = isValidFhirDate("");
    try std.testing.expect(!result);

    result = isValidFhirDate("1970-1");
    try std.testing.expect(!result);

    result = isValidFhirDate("19700-1");
    try std.testing.expect(!result);

    result = isValidFhirDate("2023-02-29T");
    try std.testing.expect(!result);
}
