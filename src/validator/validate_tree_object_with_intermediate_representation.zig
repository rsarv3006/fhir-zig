const std = @import("std");
const fhir_zig = @import("fhir_zig");
const models = @import("model.zig");
const json_tree_builder = @import("json_tree_builder.zig");
const primitive_validators = @import("./primitive-validators/mod.zig");

pub fn validateEntryFromIR(
    entry_tree_object: json_tree_builder.ObjectTreeNode,
    resource_ir: fhir_zig.irTypes.FhirType,
    issue_writer: *std.Io.Writer,
    intermediate_representation: std.ArrayList(fhir_zig.irTypes.FhirType),
    ir_crosswalk: std.ArrayList([]const u8),
    version: models.SupportedVersion,
) !void {
    var matched_fields: usize = 0;
    for (entry_tree_object.members) |member| {
        const resource_ir_structure = switch (resource_ir) {
            .structure => |s| s,
            // TODO: there's probably a better way to fail/error here
            else => unreachable,
        };

        for (resource_ir_structure.fields.items) |field_item| {
            if (std.mem.eql(u8, member.key, field_item.name)) {
                matched_fields += 1;

                switch (field_item.type_ref) {
                    .primitive => |p| {
                        try validatePrimitiveTypeFieldItem(p, member, issue_writer, intermediate_representation, ir_crosswalk, version);
                    },
                    else => {},
                }
            }
        }
    }
    // TODO: Walk the resource_ir referencing the entry tree object
}

fn validatePrimitiveTypeFieldItem(
    // TODO: this needs to be properly typed
    p: anytype,
    member: json_tree_builder.ObjectTreeNodeMember,
    issue_writer: *std.Io.Writer,
    intermediate_representation: std.ArrayList(fhir_zig.irTypes.FhirType),
    ir_crosswalk: std.ArrayList([]const u8),
    version: models.SupportedVersion,
) !void {
    for (ir_crosswalk.items, 0..) |crosswalk, i| {
        if (std.mem.eql(u8, crosswalk, p)) {
            std.log.warn("field type primitive: {s}", .{p});
            const type_thing = intermediate_representation.items[i];

            switch (type_thing) {
                .primitive => |inner_p| {
                    if (std.mem.eql(u8, inner_p.name, "id")) {
                        // Handle this in a safer way
                        switch (member.value) {
                            .string => |member_val| {
                                const id_val_maybe = member_val.value;
                                switch (version) {
                                    .R4 => {
                                        const id_result = primitive_validators.r4.isValidFhirId(id_val_maybe);

                                        std.log.info("id result: {}", .{id_result});
                                    },
                                    .R5 => {
                                        const id_result = primitive_validators.r5.isValidFhirId(id_val_maybe);

                                        std.log.info("id result: {}", .{id_result});
                                    },
                                }
                            },
                            else => {
                                var buf: [4096]u8 = undefined;
                                // TODO: don't use fixed buffer writer
                                var fixedWriter: std.Io.Writer = .fixed(&buf);
                                try fixedWriter.flush();
                                const output = fixedWriter.buffered();

                                const issue = models.Issue{
                                    .severity = .@"error",
                                    .code = "invalid",
                                    .details = .{ .text = "Expected string type" },
                                    .expression = &[_][]const u8{"expression goes here"},
                                    .diagnostics = output,
                                    .extension = null,
                                };
                                // try issue.write(writer);
                                try issue.stringify(issue_writer);
                            },
                        }
                    }
                    std.log.info("inner p = {s} - {s} - {s}", .{ member.key, inner_p.type, p });
                },
                else => {},
            }
        }
    }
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
