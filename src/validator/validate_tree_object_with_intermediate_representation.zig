const std = @import("std");
const fhir_zig = @import("fhir_zig");
const json_tree_builder = @import("json_tree_builder.zig");

pub fn validateEntryFromIR(
    entry_tree_object: json_tree_builder.ObjectTreeNode,
    resource_ir: fhir_zig.irTypes.FhirType,
    issue_writer: *std.Io.Writer,
    intermediate_representation: std.ArrayList(fhir_zig.irTypes.FhirType),
    ir_crosswalk: std.ArrayList([]const u8),
) !void {
    _ = issue_writer;

    // TODO: Walk the entry tree referencing the resource_ir
    var matched_fields: usize = 0;
    for (entry_tree_object.members) |member| {
        switch (resource_ir) {
            .structure => |s| {
                for (s.fields.items) |field_item| {
                    if (std.mem.eql(u8, member.key, field_item.name)) {
                        matched_fields += 1;

                        switch (field_item.type_ref) {
                            .primitive => |p| {
                                for (ir_crosswalk.items, 0..) |crosswalk, i| {
                                    if (std.mem.eql(u8, crosswalk, p)) {
                                        const type_thing = intermediate_representation.items[i];

                                        switch (type_thing) {
                                            .structure => |inner_s| {
                                                std.log.info("inner struct = {s} - {s}", .{ p, inner_s.name });
                                            },
                                            .primitive => |inner_p| {
                                                std.log.info("inner p = {s} - {s}", .{ member.key, inner_p.type });
                                                if (inner_p.pattern) |pattern| {
                                                    std.log.info("inner p = {s} - {s}", .{ member.key, pattern });
                                                }
                                            },
                                            else => {},
                                        }
                                    }
                                }
                            },
                            else => {},
                        }
                    }
                }
            },
            else => unreachable,
        }
    }
    // TODO: Walk the resource_ir referencing the entry tree object
}

//     const issue = models.Issue{
//         .severity = .@"error",
//         .code = "invalid",
//         .details = .{ .text = @errorName(err) },
//         .expression = &[_][]const u8{expr},
//         .diagnostics = output,
//         .extension = null,
//     };
//     // try issue.write(writer);
//     try issue.stringify(issueWriter);
