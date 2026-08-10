const std = @import("std");
const utils = @import("../utils.zig");

pub fn parseFhirStruct(comptime T: type, allocator: std.mem.Allocator, source: anytype, options: std.json.ParseOptions) std.json.ParseError(@TypeOf(source.*))!T {
    var opts = options;
    if (opts.max_value_len == null) opts.max_value_len = std.json.default_max_value_len;

    const parsedVal = try std.json.Value.jsonParse(allocator, source, opts);
    return try parseFhirStructFromValue(T, allocator, parsedVal, opts);
}

pub fn parseFhirStructFromValue(comptime T: type, allocator: std.mem.Allocator, source: std.json.Value, options: std.json.ParseOptions) !T {
    var opts = options;
    if (opts.max_value_len == null) opts.max_value_len = std.json.default_max_value_len;

    const object = switch (source) {
        .object => |o| o,
        else => return error.UnexpectedToken,
    };

    var result: T = undefined;

    inline for (@typeInfo(T).@"struct".fields) |f| {
        const typeInfo = @typeInfo(f.type);
        const isOptional = typeInfo == .optional;
        const innerType = if (isOptional) typeInfo.optional.child else f.type;
        const isChoice = switch (@typeInfo(innerType)) {
            .@"union" => @hasDecl(innerType, "__fhirChoice"),
            else => false,
        };

        if (isChoice) {
            const choiceResult = try parseChoiceField(innerType, f.name, object, allocator, opts);
            if (choiceResult) |value| {
                @field(result, f.name) = value;
            } else if (isOptional) {
                @field(result, f.name) = null;
            } else {
                return error.MissingField;
            }
        } else {
            if (object.get(f.name)) |rawValue| {
                @field(result, f.name) = try std.json.innerParseFromValue(f.type, allocator, rawValue, opts);
            } else if (f.defaultValue()) |default| {
                @field(result, f.name) = default;
            } else {
                return error.MissingField;
            }
        }
    }

    return result;
}

pub fn parseChoiceField(comptime FieldUnionType: type, comptime fieldName: []const u8, object: std.json.ObjectMap, allocator: std.mem.Allocator, options: std.json.ParseOptions) !?FieldUnionType {
    inline for (@typeInfo(FieldUnionType).@"union".fields) |f| {
        const candidateKey = fieldName ++ f.name;
        if (object.get(candidateKey)) |foundCandidateMatch| {
            const value = try std.json.innerParseFromValue(f.type, allocator, foundCandidateMatch, options);

            return @unionInit(FieldUnionType, f.name, value);
        }
    }

    return null;
}

// pub fn stringifyFhirStruct(comptime T: type, self: T, jws: anytype) !void {}

// pub fn stringifyChoiceField(comptime fieldName: []const u8, value: anytype, jws: anytype) !void {}
