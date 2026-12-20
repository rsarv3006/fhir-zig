const std = @import("std");

pub fn isValidFhirDecimal(s: []const u8, total_digit_limit: i8, fractional_digit_limit: i8, exponent_digit_limit: i8) bool {
    if (s.len == 0) return false;

    var start: usize = 0;

    switch (s[0]) {
        '1'...'9' => {},
        '-' => {
            if (s.len == 1) return false;
            start = 1;
        },
        '0' => {
            if (s.len == 1) return true;
        },
        else => return false,
    }

    const maybe_decimal_idx = std.mem.find(u8, s, ".");
    const maybe_exponent_idx = std.mem.findAny(u8, s, "eE");

    if (maybe_decimal_idx) |decimal_idx| {
        if (decimal_idx == start) return false;
        if (decimal_idx == (s.len - 1)) return false;

        if (maybe_exponent_idx) |exponent_idx| {
            if (decimal_idx > exponent_idx) return false;
        }
    }

    var has_seen_leading_digit: bool = false;

    var integer_str = s[start..];
    if (maybe_decimal_idx) |decimal_idx| {
        integer_str = s[start..decimal_idx];
    } else if (maybe_exponent_idx) |exponent_idx| {
        integer_str = s[start..exponent_idx];
    }

    if (integer_str.len == 0) return false;

    var integer_count: usize = 0;
    var fractional_count: usize = 0;
    var exponent_count: usize = 0;

    for (integer_str) |c| {
        integer_count += 1;
        switch (c) {
            '1'...'9' => {
                has_seen_leading_digit = true;
            },
            '0' => {
                if (!has_seen_leading_digit and integer_str.len != 1) return false;
            },
            else => return false,
        }
    }

    if (maybe_decimal_idx) |decimal_idx| {
        var fraction_str = s[(decimal_idx + 1)..];
        if (maybe_exponent_idx) |exponent_idx| {
            fraction_str = s[(decimal_idx + 1)..exponent_idx];
        }

        for (fraction_str) |c| {
            fractional_count += 1;
            switch (c) {
                '0'...'9' => {},
                else => return false,
            }
        }
    }

    if (maybe_exponent_idx) |exponent_idx| {
        const exponent_start = exponent_idx + 1;
        if (exponent_idx == start) return false;
        if (exponent_idx == (s.len - 1)) return false;

        const exponent_str = s[exponent_start..];
        for (exponent_str, 0..) |c, i| {
            switch (c) {
                '0'...'9' => {
                    exponent_count += 1;
                },
                '+', '-' => {
                    if (i != 0) return false;
                    if (i == (exponent_str.len - 1)) return false;
                },
                else => return false,
            }
        }
    }

    if (total_digit_limit > -1) {
        if (integer_count + fractional_count > total_digit_limit) return false;
    }

    if (fractional_digit_limit > -1) {
        if (fractional_count > fractional_digit_limit) return false;
    }

    if (exponent_digit_limit > -1) {
        if (exponent_count > exponent_digit_limit) return false;
    }

    return true;
}

test "shared isValidFhirDecimal - happy path" {
    var result = isValidFhirDecimal("1.01", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("101", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("0.1", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("-1.0", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("0", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("0.0", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("-0.0", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("0.000", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("-0", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("1.2e34", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("1e3", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("1E3", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("1.23e+4", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("1.23e-4", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("1.23E+10", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("123e0", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("1e-0", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("-1e-0", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("1e01", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("0e3", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("0E0", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("-0e5", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("10e-3", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("100e-2", -1, -1, -1);
    try std.testing.expect(result);

    result = isValidFhirDecimal("105.2e-3", -1, -1, -1);
    try std.testing.expect(result);
}

test "shared isValidFhirDecimal - bad" {
    var result = isValidFhirDecimal("", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("01", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("-01", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("-00", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("001", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("00.1", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("-", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1-", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("+123", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1.1.1", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1-23", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("+0", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal(".", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal(".5", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1.", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1e", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1e+", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1e-", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1e+", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("e3", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1.2e3.4", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1e3e4", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("--1", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("---1", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("-+1", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1.2e-3-3", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1.2e--3", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1.2e+-3", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1.2e3 ", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal(" 1.2", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1.2e3a", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1.2e3+", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("e", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("E", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("+e3", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1..2", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1.2.", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("0.", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("-.", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("-.5", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("-e3", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1e3-4", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1e3.4", -1, -1, -1);
    try std.testing.expect(!result);

    result = isValidFhirDecimal("1e.5", -1, -1, -1);
    try std.testing.expect(!result);
}
