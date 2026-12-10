const std = @import("std");
const fhir_zig = @import("fhir_zig");
const models = @import("model.zig");
const json_tree_builder = @import("json_tree_builder.zig");
const primitive_validators = @import("./primitive-validators/mod.zig");

// TODO: Need to flesh this out
// finish writing out the pirmitive validators
// wire up a hard coded data set types enum per version (at IR creation time this enum needs to be cross checked against the created IR)
// once this is done can switch on the enum
// this should simplify code here and cause a load failure if datatypes change for a spec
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
            else => return error.ResourceIrWasNotAStruct,
        };

        for (resource_ir_structure.fields.items) |field_item| {
            if (std.mem.eql(u8, member.key, field_item.name)) {
                matched_fields += 1;

                switch (field_item.type_ref) {
                    .primitive => |primitive_type_ref| {
                        try validatePrimitiveTypeFieldItem(primitive_type_ref, member, issue_writer, intermediate_representation, ir_crosswalk, version);
                    },
                    else => {},
                }
            }
        }
    }
    // TODO: Walk the resource_ir referencing the entry tree object
}

fn validatePrimitiveTypeFieldItem(
    primitive_type_ref: []const u8,
    member: json_tree_builder.ObjectTreeNodeMember,
    issue_writer: *std.Io.Writer,
    intermediate_representation: std.ArrayList(fhir_zig.irTypes.FhirType),
    ir_crosswalk: std.ArrayList([]const u8),
    version: models.SupportedVersion,
) !void {
    for (ir_crosswalk.items, 0..) |crosswalk, i| {
        if (std.mem.eql(u8, crosswalk, primitive_type_ref)) {
            const type_thing = intermediate_representation.items[i];

            switch (type_thing) {
                .primitive => |inner_p| {
                    if (std.mem.eql(u8, inner_p.name, "id")) {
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
                                const issue = models.Issue{
                                    .severity = .@"error",
                                    .code = "invalid",
                                    .details = .{ .text = "The primitive value must be a string" },
                                    // TODO: should be {{resource}}.{{field}} ie Patient.id
                                    .expression = &[_][]const u8{"expression goes here"},
                                    // TODO: include line numbers
                                    .diagnostics = "Error parsing JSON: the primitive value must be a string",
                                    .extension = null,
                                };
                                try issue.write(issue_writer);
                                try issue_writer.flush();
                                std.log.warn("WHATS TE DIFFERENCE?", .{});

                                try issue.stringify(issue_writer);

                                try issue_writer.flush();
                            },
                        }
                    }
                    std.log.info("inner p = {s} - {s} - {s}", .{ member.key, inner_p.type, primitive_type_ref });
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
