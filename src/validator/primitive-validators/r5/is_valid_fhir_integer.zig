const std = @import("std");
const shared = @import("../shared/mod.zig");

/// [0]|[-+]?[1-9][0-9]* (range −2,147,483,648..2,147,483,647)
pub fn isValidFhirInteger(s: []const u8) bool {
    return shared.isValidFhirInteger(s);
}
