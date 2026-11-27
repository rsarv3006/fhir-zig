const std = @import("std");
const getSanitizedName = @import("emitter.zig").getSanitizedName;

test "getSanitizedName - non-reserved" {
    const allocator = std.testing.allocator;
    const result = try getSanitizedName(allocator, "Patient");
    try std.testing.expect(std.mem.eql(u8, "Patient", result));
}

test "getSanitizedName - reserved" {
    const allocator = std.testing.allocator;
    const result = try getSanitizedName(allocator, "type");
    defer allocator.free(result);
    try std.testing.expect(std.mem.eql(u8, "@\"type\"", result));
}
