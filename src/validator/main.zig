const std = @import("std");
const fhir_zig = @import("fhir_zig");
const model = @import("model.zig");
const validator = @import("root.zig");

pub fn main(init: std.process.Init) !void {
    const arena: std.mem.Allocator = init.arena.allocator();

    const args = try init.minimal.args.toSlice(arena);
    for (args) |arg| {
        std.log.info("arg: {s}", .{arg});
    }

    if (args.len < 2) {
        std.log.err("usage: zig-validate <file> [-version 4.0] [-outfilePath {{path}}]", .{});
        return;
    }

    const filepath = args[1];

    if (std.mem.endsWith(u8, filepath, ".json")) {} else {
        std.log.err("zig validate only supports .json files at this time", .{});
        return;
    }

    var versionStr: []const u8 = "4.0";
    var out_file_path: []const u8 = "test-outcome-output.json";
    var i: usize = 2;
    while (i < args.len) : (i += 1) {
        if (std.mem.eql(u8, "-version", args[i]) and i + 1 < args.len) {
            versionStr = args[i + 1];
            i += 1;
        } else if (std.mem.eql(u8, "-outfilePath", args[i]) and i + 1 < args.len) {
            out_file_path = args[i + 1];
            i += 1;
        }
    }

    const version = validator.convertStringVersionToEnum(versionStr) catch {
        std.log.err("Invalid profile version specified. Received: {s}", .{versionStr});
        return;
    };

    const intermediate_representation = if (version == .R4) try fhir_zig.createR4IntermediateRepresentation(arena, init.io) else try fhir_zig.createR5IntermediateRepresentation(arena, init.io);
    const ir_crosswalk = try fhir_zig.buildIrCrossWalk(arena, intermediate_representation);

    for (intermediate_representation.items) |fhir_type| {
        switch (fhir_type) {
            .primitive => |p| {
                std.log.warn("p name: {s}", .{p.name});
                switch (version) {
                    .R4 => {
                        if (std.meta.stringToEnum(fhir_zig.r4.Primitives, p.name) == null) return error.PrimitiveInIRNotInEnum;
                    },
                    .R5 => {
                        if (std.meta.stringToEnum(fhir_zig.r5.Primitives, p.name) == null) return error.PrimitiveInIRNotInEnum;
                    },
                }
            },
            else => {},
        }
    }

    try validator.initiateStreamingValidation(init, arena, filepath, version, out_file_path, intermediate_representation, ir_crosswalk);
}
