const std = @import("std");
const fhir_zig = @import("fhir_zig");
pub const models = @import("model.zig");
const streamValidate = @import("stream_validate.zig").streamValidate;

pub fn validateValue(allocator: std.mem.Allocator, comptime T: type, json: std.json.Value) !models.ValidationOperationOutcome {
    _ = allocator;
    _ = json;
    _ = T;
    unreachable;
}

pub fn initiateStreamingValidation(
    init: std.process.Init,
    arena: std.mem.Allocator,
    input_file_path: []const u8,
    version: models.SupportedVersion,
    out_file_path: []const u8,
    intermediate_representation: std.ArrayList(fhir_zig.irTypes.FhirType),
    ir_crosswalk: std.ArrayList([]const u8),
) !void {
    std.log.debug("top of initiate streaming", .{});
    const cwd = std.Io.Dir.cwd();
    const dir = try cwd.openDir(init.io, ".", .{ .iterate = true });
    defer dir.close(init.io);

    const out_file = try dir.createFile(init.io, out_file_path, .{
        .read = true,
        .truncate = true,
    });
    defer out_file.close(init.io);

    var out_buffer = try arena.alloc(u8, 4096);
    defer arena.destroy(&out_buffer);
    var out_writer = out_file.writer(init.io, out_buffer);
    var writer = &out_writer.interface;

    std.log.debug("Walking json file: {s}", .{input_file_path});

    const file = try dir.openFile(init.io, input_file_path, .{});
    defer file.close(init.io);

    _ = try writer.write("{\"resourceType\":\"OperationOutcome\", \"issue\": [ ");

    streamValidate(
        arena,
        init.io,
        file,
        version,
        writer,
        intermediate_representation,
        ir_crosswalk,
    ) catch |err| {
        std.log.err("Error during validation - {any}", .{err});
    };

    _ = try writer.write("]}");
    try writer.flush();

    try cleanUpOutputFile(arena, init, out_file);

    std.log.info("Finished validating file: {s}", .{input_file_path});
}

pub fn convertStringVersionToEnum(versionStr: []const u8) !models.SupportedVersion {
    if (std.mem.eql(u8, "4.0", versionStr)) {
        return models.SupportedVersion.R4;
    } else if (std.mem.eql(u8, "5.0", versionStr)) {
        return models.SupportedVersion.R5;
    }
    return error.InvalidProfileVersion;
}

fn cleanUpOutputFile(arena: std.mem.Allocator, init: std.process.Init, file: std.Io.File) !void {
    const file_size = try file.length(init.io);

    const fileBuf = try arena.alloc(u8, file_size);
    defer arena.free(fileBuf);
    var file_reader = file.reader(init.io, fileBuf);

    const reader = &file_reader.interface;
    try reader.readSliceAll(fileBuf);

    const outcomesValue = try std.json.parseFromSlice(std.json.Value, arena, fileBuf, .{});

    const outcomesObject = switch (outcomesValue.value) {
        .object => |o| o,
        else => return error.outcomesOuputNotObject,
    };

    if (outcomesObject.get("issue")) |maybeIssues| {
        const issuesArr = switch (maybeIssues) {
            .array => |a| a,
            else => return error.ValueNotArray,
        };

        if (issuesArr.items.len == 0) {
            try writeEmptyOutputFile(init, file);
        }
    } else {
        unreachable;
    }
}

fn writeEmptyOutputFile(init: std.process.Init, file: std.Io.File) !void {
    var out_buffer: [4096]u8 = undefined;
    var out_writer = file.writer(init.io, &out_buffer);
    var writer = &out_writer.interface;

    try file.setLength(init.io, 0);

    _ = try writer.write("{\"resourceType\":\"OperationOutcome\"}");
    try writer.flush();
}

test {
    _ = @import("json_tree_builder_test.zig");
}
