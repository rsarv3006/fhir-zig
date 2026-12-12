const shared = @import("../shared/mod.zig");

pub fn isValidFhirMarkdown(s: []const u8) bool {
    return shared.isValidFhirString(s);
}
