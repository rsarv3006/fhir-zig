const std = @import("std");
const utils = @import("../utils.zig");

pub fn parseResourceUnion(comptime Union: type, allocator: std.mem.Allocator, source: anytype, options: std.json.ParseOptions) std.json.ParseError(@TypeOf(source.*))!Union {
    var opts = options;
    if (opts.max_value_len == null) opts.max_value_len = std.json.default_max_value_len;
    opts.parse_numbers = false;

    const value = try std.json.Value.jsonParse(allocator, source, opts);

    return try parseResourceUnionFromValue(Union, allocator, value, opts);
}

pub fn parseResourceUnionFromValue(comptime Union: type, allocator: std.mem.Allocator, value: std.json.Value, options: std.json.ParseOptions) !Union {
    var opts = options;
    if (opts.max_value_len == null) opts.max_value_len = std.json.default_max_value_len;
    opts.parse_numbers = false;

    const resourceType = utils.getStr(value.object, "resourceType") catch {
        return error.MissingField;
    };

    const unionInfo = @typeInfo(Union).@"union";

    // zig 0.16.0
    if (@hasField(@TypeOf(unionInfo), "fields")) {
        inline for (unionInfo.fields) |f| {
            errdefer if (options.diagnostics) |diag| diag.recordContext(f.name);
            if (std.mem.eql(u8, resourceType, f.name)) {
                const parsed = try std.json.innerParseFromValue(f.type, allocator, value, opts);
                return @unionInit(Union, f.name, parsed);
            }
        }
    } else {
        // zig 0.17.0
        inline for (unionInfo.field_names, unionInfo.field_types) |name, FieldType| {
            errdefer if (options.diagnostics) |diag| diag.recordContext(name);
            if (std.mem.eql(u8, resourceType, name)) {
                const parsed = try std.json.innerParseFromValue(FieldType, allocator, value, opts);
                return @unionInit(Union, name, parsed);
            }
        }
    }

    return error.UnexpectedToken;
}
