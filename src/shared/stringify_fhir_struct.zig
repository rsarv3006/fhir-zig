const std = @import("std");
const utils = @import("../utils.zig");

pub fn stringifyFhirStruct(comptime T: type, self: T, jws: anytype) !void {
    try jws.beginObject();
    inline for (@typeInfo(T).@"struct".fields) |f| {
        const typeInfo = @typeInfo(f.type);
        const isOptional = typeInfo == .optional;
        const innerType = if (isOptional) typeInfo.optional.child else f.type;
        const isChoice = switch (@typeInfo(innerType)) {
            .@"union" => @hasDecl(innerType, "__fhirChoice"),
            else => false,
        };

        if (isChoice) {
            const fieldValue = @field(self, f.name);
            if (isOptional) {
                if (fieldValue) |unwrapped| {
                    try stringifyChoiceField(innerType, f.name, unwrapped, jws);
                }
            } else {
                try stringifyChoiceField(innerType, f.name, fieldValue, jws);
            }
        } else {
            const fieldValue = @field(self, f.name);
            if (isOptional) {
                if (fieldValue) |_| {
                    try jws.objectField(f.name);
                    try jws.write(fieldValue);
                }
            } else {
                try jws.objectField(f.name);
                try jws.write(fieldValue);
            }
        }
    }
    try jws.endObject();
}

pub fn stringifyChoiceField(comptime FieldUnionType: type, comptime fieldName: []const u8, value: FieldUnionType, jws: anytype) !void {
    switch (value) {
        inline else => |payload, tag| {
            try jws.objectField(fieldName ++ @tagName(tag));
            try jws.write(payload);
        },
    }
}
