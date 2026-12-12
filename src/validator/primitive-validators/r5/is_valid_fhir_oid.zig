const std = @import("std");
const shared = @import("../shared/mod.zig");

pub fn isValidFhirOid(s: []const u8) bool {
    shared.isValidFhirOid(s);
}
