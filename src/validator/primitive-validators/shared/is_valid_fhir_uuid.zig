const std = @import("std");

const uuid_prefix: []const u8 = "urn:uuid:";
pub fn isValidFhirUuid(s: []const u8) bool {
    if (s.len != 45) return false;
    if (!std.mem.startsWith(u8, s, uuid_prefix)) return false;

    var pieces = std.mem.splitAny(u8, s[uuid_prefix.len..], "-");

    var arc_count: usize = 0;
    while (pieces.next()) |arc| {
        switch (arc_count) {
            0 => {
                if (arc.len != 8) return false;
            },
            1, 2, 3 => {
                if (arc.len != 4) return false;
            },
            4 => {
                if (arc.len != 12) return false;
            },
            else => return false,
        }
        std.log.warn("====={s}=====", .{arc});
        if (!doesArcContainValidChars(arc)) return false;
        arc_count += 1;
    }

    return true;
}

fn doesArcContainValidChars(s: []const u8) bool {
    for (s) |c| {
        switch (c) {
            'a'...'z', '0'...'9' => {},
            else => return false,
        }
    }
    return true;
}

test "shared isValidFhirUuid - happy path" {
    const result = isValidFhirUuid("urn:uuid:f31c1e6c-5826-4c1d-b3ea-e0aeb43c7bc1");
    try std.testing.expect(result);
}

test "shared isValidFhirUuid - empty string" {
    const result = isValidFhirUuid("");
    try std.testing.expect(!result);
}

test "shared isValidFhirUuid - uuid not long enough" {
    const result = isValidFhirUuid("urn:uuid:f31c1e6c-5826-4c1d-b3ea");
    try std.testing.expect(!result);
}

test "shared isValidFhirUuid - uuid too long" {
    const result = isValidFhirUuid("urn:uuid:f31c1e6c-5826-4c1d-b3ea-e0aeb43c7bc1-9876");
    try std.testing.expect(!result);
}

test "shared isValidFhirUuid - doesn't start with correct prefix" {
    const result = isValidFhirUuid("f31c1e6c-5826-4c1d-b3ea-e0aeb43c7bc1");
    try std.testing.expect(!result);
}

test "shared isValidFhirUuid - wrong length arc" {
    var result = isValidFhirUuid("urn:uuid:f31c1e6cc-5826-4c1d-b3ea-e0aeb43c7bc1");
    try std.testing.expect(!result);

    result = isValidFhirUuid("urn:uuid:f31c1e6c-58269-4c1d-b3ea-e0aeb43c7bc1");
    try std.testing.expect(!result);

    result = isValidFhirUuid("urn:uuid:f31c1e6c-5826-4c1dd-b3ea-e0aeb43c7bc1");
    try std.testing.expect(!result);

    result = isValidFhirUuid("urn:uuid:f31c1e6c-5826-4c1d-b3eaa-e0aeb43c7bc1");
    try std.testing.expect(!result);

    result = isValidFhirUuid("urn:uuid:f31c1e6c-5826-4c1d-b3ea-e0aeb43c7bc12");
    try std.testing.expect(!result);
}

test "shared isValidFhirUuid - upper case" {
    const result = isValidFhirUuid("urn:uuid:F31c1e6c-5826-4c1D-b3ea-e0aeb43c7bC1");
    try std.testing.expect(!result);
}

test "shared isValidFhirUuid - borked" {
    var result = isValidFhirUuid("urn:uuid:f31c1e6c-^%$&-4c1d-b3ea-e0aeb43c7bc1");
    try std.testing.expect(!result);

    result = isValidFhirUuid("urn:uuid:f31c1e6c-4567-4c1d-b3ea-e0aeb43c7bc1-9876");
    try std.testing.expect(!result);
}
