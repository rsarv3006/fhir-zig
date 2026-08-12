const std = @import("std");

pub const Decimal = struct {
    value: []const u8,

    pub fn jsonParse(allocator: std.mem.Allocator, source: anytype, options: std.json.ParseOptions) std.json.ParseError(@TypeOf(source.*))!Decimal {
        var opts = options;
        if (opts.max_value_len == null) opts.max_value_len = std.json.default_max_value_len;
        opts.parse_numbers = false;
        const value = try std.json.Value.jsonParse(allocator, source, opts);
        return jsonParseFromValue(allocator, value, opts);
    }

    pub fn jsonParseFromValue(allocator: std.mem.Allocator, source: std.json.Value, options: std.json.ParseOptions) !Decimal {
        _ = allocator;
        _ = options;
        return .{ .value = switch (source) {
            .string => |s| s,
            .number_string => |s| s,
            else => return error.UnexpectedToken,
        } };
    }

    pub fn jsonStringify(self: Decimal, jws: anytype) !void {
        try jws.print("{s}", .{self.value});
    }
};
