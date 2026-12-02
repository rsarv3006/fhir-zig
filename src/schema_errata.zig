const std = @import("std");
const ir = @import("ir.zig");

pub const ErrataEntry = struct {
    expected_original: []const u8,
    new: []const u8,
};

/// keyed by version:base.path
/// trailing colon is not a typo
pub const schemaErrata = std.StaticStringMap(ErrataEntry).initComptime(
    .{.{ "4.0.1:Resource.id:", ErrataEntry{ .expected_original = "string", .new = "id" } }},
);

pub fn lookUpErrata(
    arena: std.mem.Allocator,
    field_type: ir.FieldType,
    version: []const u8,
    base_path: []const u8,
) !ir.FieldType {
    if (field_type != .primitive) {
        return field_type;
    }

    const lookup_str = try std.fmt.allocPrint(
        arena,
        "{s}:{s}:",
        .{ version, base_path },
    );

    if (schemaErrata.get(lookup_str)) |errata| {
        if (std.mem.eql(u8, errata.expected_original, field_type.primitive)) {
            return .{ .primitive = errata.new };
        } else {
            std.log.warn(
                "Schema Errata: Field Type Primitive does not match, expected: {s} found: {s}",
                .{ errata.expected_original, field_type.primitive },
            );
        }
    }

    return field_type;
}
