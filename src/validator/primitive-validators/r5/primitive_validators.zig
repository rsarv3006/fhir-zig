const std = @import("std");

/// [A-Za-z0-9\-\.]{1,64}
pub fn isValidFhirId(s: []const u8) bool {
    if (s.len == 0 or s.len > 64) return false;

    for (s) |c| {
        switch (c) {
            'A'...'Z', 'a'...'z', '0'...'9', '-', '.' => {},
            else => return false,
        }
    }

    return true;
}

/// true|false
pub fn isValidFhirBoolean(s: []const u8) bool {
    return (std.mem.eql(u8, "true", s) or std.mem.eql(u8, "false", s));
}

/// \S*
pub fn isValidFhirUri(s: []const u8) bool {
    for (s) |c| {
        switch (c) {
            ' ',
            '\n',
            '\t',
            '\r',
            => return false,
            else => {},
        }
    }

    return true;
}

/// \S*
pub fn isValidFhirCanonical(s: []const u8) bool {
    for (s) |c| {
        switch (c) {
            ' ',
            '\n',
            '\t',
            '\r',
            => return false,
            else => {},
        }
    }

    return true;
}

/// [^\s]+( [^\s]+)*
pub fn isValidFhirCode(s: []const u8) bool {
    if (s.len == 0) return false;
    var in_token = false;
    var was_last_space = false;

    for (s) |c| {
        if (c == ' ') {
            if (!in_token or was_last_space) {
                return false;
            }
            was_last_space = true;
            in_token = false;
        } else if (c == '\t' or c == '\n' or c == '\r') {
            return false;
        } else {
            in_token = true;
            was_last_space = false;
        }
    }
    return !was_last_space;
}
