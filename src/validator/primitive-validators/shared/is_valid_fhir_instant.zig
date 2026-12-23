const std = @import("std");
const isValidFhirDate = @import("is_valid_fhir_date.zig").isValidFhirDate;
const isValidFhirTime = @import("is_valid_fhir_time.zig").isValidFhirTime;
const isTimezoneValid = @import("is_valid_fhir_datetime.zig").isTimezoneValid;

pub fn isValidFhirInstant(s: []const u8, fractional_precision: i8) bool {
    if (s.len < 20) return false;

    var t_split = std.mem.splitAny(u8, s, "T");

    var date_split_piece_count: usize = 0;

    while (t_split.next()) |date_split_piece| {
        switch (date_split_piece_count) {
            0 => {
                if (date_split_piece.len != 10) return false;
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

    if (date_split_piece_count != 2) return false;

    return true;
}

test "shared isValidFhirInstant - happy path" {
    var result = isValidFhirInstant("2026-12-25T12:30:00+06:00", -1);
    try std.testing.expect(result);

    result = isValidFhirInstant("2026-12-25T12:30:00Z", -1);
    try std.testing.expect(result);

    result = isValidFhirInstant("2026-12-25T12:30:00.12345897+06:00", -1);
    try std.testing.expect(result);
}

test "shared isValidFhirInstant - bad date" {
    var result = isValidFhirInstant("2026-12-25", -1);
    try std.testing.expect(!result);

    result = isValidFhirInstant("2026", -1);
    try std.testing.expect(!result);
}

test "shared isValidFhirInstant - time missing timezone" {
    const result = isValidFhirInstant("2026-12-25T12:30:00", -1);
    try std.testing.expect(!result);
}
