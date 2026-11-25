const std = @import("std");
const utils = @import("utils.zig");

test "doesStartWithBadChar" {
    try std.testing.expect(!utils.doesStartWithBadChar(""));
}
