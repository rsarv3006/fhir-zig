const std = @import("std");
const isValidFhirDate = @import("is_valid_fhir_date.zig").isValidFhirDate;
const isValidFhirTime = @import("is_valid_fhir_time.zig").isValidFhirTime;

pub fn isValidFhirDatetime(s: []const u8, fractional_precision: i8) bool {
    std.log.warn("isValidFhirDateime shared - {s} - {}", .{ s, fractional_precision });
    if (s.len == 0) return false;

    var t_split = std.mem.splitAny(u8, s, "T");

    var date_split_piece_count: usize = 0;
    while (t_split.next()) |date_split_piece| {
        switch (date_split_piece_count) {
            0 => {
                // date
                if (!isValidFhirDate(date_split_piece)) return false;
            },
            1 => {
                const maybe_z_index = std.mem.find(u8, s, "Z");
                if (maybe_z_index) |z_index| {
                    if (z_index != (s.len - 1)) return false;
                    if (!isValidFhirTime(date_split_piece[0 .. date_split_piece.len - 1], fractional_precision)) return false;
                } else {
                    var time_split_iter = std.mem.splitAny(u8, date_split_piece, "+-");
                    var time_split_piece_count: usize = 0;
                    while (time_split_iter.next()) |time_piece| {
                        switch (time_split_piece_count) {
                            0 => {
                                // time
                                std.log.warn("time - {s}", .{time_piece});
                                if (!isValidFhirTime(time_piece, fractional_precision)) return false;
                            },
                            1 => {
                                // timezone
                                if (!isTimezoneValid(time_piece)) return false;
                            },
                            else => return false,
                        }
                        time_split_piece_count += 1;
                    }

                    if (time_split_piece_count != 2) return false;
                }
            },
            else => return false,
        }
        date_split_piece_count += 1;
    }

    std.log.warn("how did we even end up here??", .{});

    return true;
}

pub fn isTimezoneValid(time_piece: []const u8) bool {
    if (time_piece.len != 5) return false;
    if (time_piece[2] != ':') return false;

    var is_first_digit_one: bool = false;
    var is_hour_14: bool = false;

    switch (time_piece[0]) {
        '0' => {},
        '1' => {
            is_first_digit_one = true;
        },
        else => return false,
    }

    switch (time_piece[1]) {
        '0'...'3' => {},
        '4' => {
            if (is_first_digit_one) {
                is_hour_14 = true;
            }
        },
        '5'...'9' => {
            if (is_first_digit_one) {
                return false;
            }
        },
        else => return false,
    }

    switch (time_piece[3]) {
        '0' => {},
        '1'...'5' => {
            if (is_hour_14) return false;
        },
        else => return false,
    }

    switch (time_piece[4]) {
        '0' => {},
        '1'...'9' => {
            if (is_hour_14) return false;
        },
        else => return false,
    }

    return true;
}

test "shared isValidFhirDatetime - date happy path" {
    var result = isValidFhirDatetime("2026", -1);
    try std.testing.expect(result);

    result = isValidFhirDatetime("2026-12", -1);
    try std.testing.expect(result);

    result = isValidFhirDatetime("2026-12-25", -1);
    try std.testing.expect(result);
}

test "shared isValidFhirDatetime - time happy path" {
    var result = isValidFhirDatetime("2026-12-25T12:30:00+06:00", -1);
    try std.testing.expect(result);

    result = isValidFhirDatetime("2026-12-25T12:30:00Z", -1);
    try std.testing.expect(result);

    result = isValidFhirDatetime("2026-12-25T12:30:00.12345789Z", -1);
    try std.testing.expect(result);

    result = isValidFhirDatetime("2026-12-25T12:30:00.12345897+06:00", -1);
    try std.testing.expect(result);

    result = isValidFhirDatetime("2026-12-25T12:30:00+14:00", -1);
    try std.testing.expect(result);
}

test "shared isValidFhirDatetime - fractional len test" {
    const result = isValidFhirDatetime("2026-12-25T12:30:00.12345897+06:00", 5);
    try std.testing.expect(!result);
}

test "shared isValidFhirDatetime - time missing timezone" {
    const result = isValidFhirDatetime("2026-12-25T12:30:00", -1);
    try std.testing.expect(!result);
}

test "shared isValidFhirDatetime - time zone bad" {
    var result = isValidFhirDatetime("2026-12-25T12:30:00U", -1);
    try std.testing.expect(!result);

    result = isValidFhirDatetime("2026-12-25T12:30:00-15:00", -1);
    try std.testing.expect(!result);

    result = isValidFhirDatetime("2026-12-25T12:30:00Z14:00", -1);
    try std.testing.expect(!result);

    result = isValidFhirDatetime("2026-12-25T12:30:00+14:30", -1);
    try std.testing.expect(!result);

    result = isValidFhirDatetime("2026-12-25T12:30:00+4:60", -1);
    try std.testing.expect(!result);

    result = isValidFhirDatetime("2026-12-25T12:30:00+4", -1);
    try std.testing.expect(!result);
}
