const std = @import("std");
const shared = @import("../shared/mod.zig");

pub fn isValidFhirBase64Binary(s: []const u8) bool {
    return shared.isValidFhirBase64Binary(s, false);
}

test "R4 isValidFhirBase64Binary" {
    var result = isValidFhirBase64Binary("abc=");
    try std.testing.expect(result);

    result = isValidFhirBase64Binary("");
    try std.testing.expect(!result);
}
