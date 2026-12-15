const std = @import("std");

// R5 expects frational precision to 9 digits
// R4 has no limit, expect R4 to pass -1 to indicate no limit
pub fn isValidFhirTime(s: []const u8, fractional_precision: i8) bool {
    if (s.len < 8) return false;
    var pieces = std.mem.splitAny(u8, s, ":");

    var piece_count: usize = 0;
    while (pieces.next()) |piece| {
        switch (piece_count) {
            0 => {
                // hours
                if (piece.len != 2) return false;
                if (std.mem.order(u8, piece, "23") == .gt) return false;
            },
            1 => {
                // minutes
                if (piece.len != 2) return false;
                if (std.mem.order(u8, piece, "59") == .gt) return false;
            },
            2 => {
                // seconds (w/ fractional)
                if (std.mem.containsAtLeast(u8, piece, 1, ".")) {
                    var fractional_pieces = std.mem.splitAny(u8, piece, ".");
                    var frac_count: usize = 0;
                    while (fractional_pieces.next()) |frac_piece| {
                        switch (frac_count) {
                            0 => {
                                //seconds
                                if (frac_piece.len != 2) return false;
                                if (std.mem.order(u8, frac_piece, "60") == .gt) return false;
                            },
                            1 => {
                                //fractional
                                if (fractional_precision != -1 and frac_piece.len > fractional_precision) return false;
                                for (frac_piece) |x| {
                                    switch (x) {
                                        '0'...'9' => {},
                                        else => return false,
                                    }
                                }
                            },
                            else => return false,
                        }
                        frac_count += 1;
                    }
                } else {
                    if (piece.len != 2) return false;
                    if (std.mem.order(u8, piece, "60") == .gt) return false;
                }
            },
            else => return false,
        }
        piece_count += 1;
    }
    return true;
}

test "shared isValidFhirTime - happy path" {
    var result = isValidFhirTime("13:45:45", -1);
    try std.testing.expect(result);

    result = isValidFhirTime("13:45:45", 9);
    try std.testing.expect(result);

    result = isValidFhirTime("13:45:45.123456789", 9);
    try std.testing.expect(result);
}

test "shared isValidFhirTime - leap second" {
    const result = isValidFhirTime("23:59:60", -1);
    try std.testing.expect(result);
}

test "shared isValidFhirTime - leading zero" {
    const result = isValidFhirTime("03:59:00", -1);
    try std.testing.expect(result);
}

test "shared isValidFhirTime - bad time" {
    var result = isValidFhirTime("24:00:00", -1);
    try std.testing.expect(!result);

    result = isValidFhirTime("9:00:00", -1);
    try std.testing.expect(!result);

    result = isValidFhirTime("09:1:00", -1);
    try std.testing.expect(!result);

    result = isValidFhirTime("09:01:1", -1);
    try std.testing.expect(!result);
}

test "shared isValidFhirTime - bad seconds with fractional" {
    const result = isValidFhirTime("13.45:1.12", -1);
    try std.testing.expect(!result);
}

test "shared isValidFhirTime - bad fractional" {
    var result = isValidFhirTime("13.45:45", -1);
    try std.testing.expect(!result);

    result = isValidFhirTime("13:45:30.123.456", -1);
    try std.testing.expect(!result);

    result = isValidFhirTime("13:45:45.1234567890", 9);
    try std.testing.expect(!result);
}

test "shared isValidFhirTime - letters" {
    var result = isValidFhirTime("1a.45:45", -1);
    try std.testing.expect(!result);

    result = isValidFhirTime("13.a5:45", -1);
    try std.testing.expect(!result);

    result = isValidFhirTime("13.45:a5", -1);
    try std.testing.expect(!result);

    result = isValidFhirTime("13.45:45.a", -1);
    try std.testing.expect(!result);
}
