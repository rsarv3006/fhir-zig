const std = @import("std");
const utils = @import("../utils.zig");

pub fn parseFhirStruct(comptime T: type, allocator: std.mem.Allocator, source: anytype, options: std.json.ParseOptions) std.json.ParseError(@TypeOf(source.*))!T {
    var opts = options;
    if (opts.max_value_len == null) opts.max_value_len = std.json.default_max_value_len;
    opts.parse_numbers = false;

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

    const fieldInfo = @typeInfo(T).@"struct";

    // zig 0.16.0
    if (@hasField(@TypeOf(fieldInfo), "fields")) {
        inline for (fieldInfo.fields) |f| {
            errdefer if (options.diagnostics) |diag| diag.recordContext(@typeName(T) ++ "." ++ f.name);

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
                    if (options.diagnostics) |diag| diag.setMessage("missing field: " ++ @typeName(T) ++ "." ++ f.name);
                    return error.MissingField;
                }
            }
        }
    } else {
        // zig 0.17.0
        inline for (fieldInfo.field_names, fieldInfo.field_types, fieldInfo.field_attrs) |name, FieldType, attrs| {
            errdefer if (options.diagnostics) |diag| diag.recordContext(@typeName(T) ++ "." ++ name);
            const typeInfo = @typeInfo(FieldType);
            const isOptional = typeInfo == .optional;
            const innerType = if (isOptional) typeInfo.optional.child else FieldType;
            const isChoice = switch (@typeInfo(innerType)) {
                .@"union" => @hasDecl(innerType, "__fhirChoice"),
                else => false,
            };

            if (isChoice) {
                const choiceResult = try parseChoiceField(innerType, name, object, allocator, opts);
                if (choiceResult) |value| {
                    @field(result, name) = value;
                } else if (isOptional) {
                    @field(result, name) = null;
                } else {
                    return error.MissingField;
                }
            } else {
                if (object.get(name)) |rawValue| {
                    @field(result, name) = try std.json.innerParseFromValue(FieldType, allocator, rawValue, opts);
                } else if (attrs.default_value_ptr) |default_ptr| {
                    const default: *const FieldType = @ptrCast(@alignCast(default_ptr));
                    @field(result, name) = default.*;
                } else {
                    if (options.diagnostics) |diag| diag.setMessage("missing field: " ++ @typeName(T) ++ "." ++ name);
                    return error.MissingField;
                }
            }
        }
    }

    return result;
}

pub fn parseChoiceField(comptime FieldUnionType: type, comptime fieldName: []const u8, object: std.json.ObjectMap, allocator: std.mem.Allocator, options: std.json.ParseOptions) !?FieldUnionType {
    const unionInfo = @typeInfo(FieldUnionType).@"union";

    // zig 0.16.0
    if (@hasField(@TypeOf(unionInfo), "fields")) {
        inline for (unionInfo.fields) |f| {
            const candidateKey = fieldName ++ f.name;
            if (object.get(candidateKey)) |foundCandidateMatch| {
                const value = try std.json.innerParseFromValue(f.type, allocator, foundCandidateMatch, options);

                return @unionInit(FieldUnionType, f.name, value);
            }
        }
    } else {
        //zig 0.17.0
        inline for (unionInfo.field_names, unionInfo.field_types) |name, FieldType| {
            const candidateKey = fieldName ++ name;
            if (object.get(candidateKey)) |foundCandidateMatch| {
                const value = try std.json.innerParseFromValue(FieldType, allocator, foundCandidateMatch, options);

                return @unionInit(FieldUnionType, name, value);
            }
        }
    }

    return null;
}
