const shared = @import("../shared/mod.zig");

/// [ \r\n\t\S]+ SHALL NOT Exceed character limit 1_048_576
pub fn isValidFhirString(s: []const u8) bool {
    return shared.isValidFhirString(s);
}
