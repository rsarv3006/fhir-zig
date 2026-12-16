const std = @import("std");

pub fn isValidFhirBase64Binary(s: []const u8, should_allow_empty: bool) bool {
    if (!should_allow_empty and s.len == 0) return false;
    if (s.len % 4 != 0) return false;

    var buf: [4]u8 = undefined;
    var buf_spot: u8 = 0;

    for (s, 0..) |c, i| {
        switch (c) {
            ' ',
            '\n',
            '\t',
            '\r',
            => return false,
            else => {},
        }
        buf[buf_spot] = c;
        buf_spot += 1;

        if (buf_spot == 4) {
            if (!isValidByteChunk(buf, i == s.len - 1)) return false;
            buf_spot = 0;
        }
    }

    return true;
}

fn isValidByteChunk(buf: [4]u8, is_last_chunk: bool) bool {
    std.log.warn("chunk: {s} - isLast: {}", .{ buf, is_last_chunk });
    var does_third_contain_equals: bool = false;

    switch (buf[0]) {
        'A'...'Z', 'a'...'z', '0'...'9', '+', '/' => {},
        else => return false,
    }
    switch (buf[1]) {
        'A'...'Z', 'a'...'z', '0'...'9', '+', '/' => {},
        else => return false,
    }
    switch (buf[2]) {
        'A'...'Z', 'a'...'z', '0'...'9', '+', '/' => {},
        '=' => {
            if (!is_last_chunk) return false;
            does_third_contain_equals = true;
        },
        else => return false,
    }
    switch (buf[3]) {
        'A'...'Z', 'a'...'z', '0'...'9', '+', '/' => {
            if (does_third_contain_equals) {
                return false;
            }
        },
        '=' => {
            if (!is_last_chunk) return false;
        },
        else => return false,
    }
    return true;
}

test "shared isValidFhirBase64Binary - happy path" {
    var result = isValidFhirBase64Binary("abc=", true);
    try std.testing.expect(result);

    result = isValidFhirBase64Binary("ab==", true);
    try std.testing.expect(result);

    result = isValidFhirBase64Binary("abcdab==", true);
    try std.testing.expect(result);

    result = isValidFhirBase64Binary("AAAAabc=", true);
    try std.testing.expect(result);

    result = isValidFhirBase64Binary("+/+/", true);
    try std.testing.expect(result);
}

test "shared isValidFhirBase64Binary - len checks" {
    var result = isValidFhirBase64Binary("", true);
    try std.testing.expect(result);

    result = isValidFhirBase64Binary("", false);
    try std.testing.expect(!result);

    result = isValidFhirBase64Binary("abcdefgh", false);
    try std.testing.expect(result);

    result = isValidFhirBase64Binary("abcde", false);
    try std.testing.expect(!result);
}

test "shared isValidFhirBase64Binary - borked" {
    const result = isValidFhirBase64Binary("abc=abcdab==", false);
    try std.testing.expect(!result);
}
