const std = @import("std");

const oid_prefix: []const u8 = "urn:oid:";
pub fn isValidFhirOid(s: []const u8) bool {
    if (s.len < 11) return false;
    if (!std.mem.startsWith(u8, s, oid_prefix)) return false;

    switch (s[oid_prefix.len]) {
        '0'...'2' => {},
        else => return false,
    }

    switch (s[oid_prefix.len + 1]) {
        '.' => {},
        else => return false,
    }

    var pieces = std.mem.splitAny(u8, s[oid_prefix.len + 2 ..], ".");

    while (pieces.next()) |arc| {
        std.log.warn("{s}", .{arc});
        if (arc.len == 1 and arc[0] == '0') continue;
        if (!isValid32BitInt(arc)) return false;
    }

    return true;
}

// TODO: Handle edge case with multiple leading zeros
// 4294967295
fn isValid32BitInt(s: []const u8) bool {
    if (s.len == 0 or s.len > 10) return false;

    switch (s[0]) {
        '1'...'9' => {},
        '0' => {
            if (s.len == 1) {
                return true;
            } else {
                return false;
            }
        },
        else => return false,
    }

    for (s[1..]) |c| {
        switch (c) {
            '0'...'9' => {},
            else => return false,
        }
    }

    if (s.len == 10) {
        const max = "4294967295";
        if (std.mem.order(u8, s, max) == .gt) return false;
    }

    return true;
}

test "shared isValidFhirOid - happy path" {
    var result = isValidFhirOid("urn:oid:1.0");
    try std.testing.expect(result);

    result = isValidFhirOid("urn:oid:0.9.2342.19200300.100.1.1");
    try std.testing.expect(result);

    result = isValidFhirOid("urn:oid:1.0.0.9");
    try std.testing.expect(result);
}

test "shared isValidFhirOid - empty string" {
    const result = isValidFhirOid("");
    try std.testing.expect(!result);
}

test "shared isValidFhirOid - bad leading digit" {
    var result = isValidFhirOid("urn:oid:5.23");
    try std.testing.expect(!result);

    result = isValidFhirOid("urn:oid:....");
    try std.testing.expect(!result);

    result = isValidFhirOid("urn:oid:52.3");
    try std.testing.expect(!result);
}

test "shared isValidFhirOid - bad arc" {
    var result = isValidFhirOid("urn:oid:1.00");
    try std.testing.expect(!result);

    result = isValidFhirOid("urn:oid:1.0.001");
    try std.testing.expect(!result);
}
