const std = @import("std");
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
    inputFilePath: []const u8,
    version: models.SupportedVersion,
    outFilePath: []const u8,
) !void {
    const cwd = std.Io.Dir.cwd();
    const dir = try cwd.openDir(init.io, ".", .{ .iterate = true });
    defer dir.close(init.io);

    const out_file = try dir.createFile(init.io, outFilePath, .{});

    var out_buffer: [4096]u8 = undefined;
    var out_writer = out_file.writer(init.io, &out_buffer);
    var writer = &out_writer.interface;

    _ = try writer.write("{\"resourceType\":\"OperationOutcome\", \"issue\": [ ");

    streamValidate(arena, init.io, inputFilePath, version, writer) catch |err| {
        std.log.err("Error during validation - {any}", .{err});
    };

    _ = try writer.write("]}");
    try writer.flush();
    out_file.close(init.io);

    try cleanUpOutputFile(arena, init, dir, outFilePath);

    std.debug.print("Finished validating file: {s}\n", .{inputFilePath});
}

pub fn convertStringVersionToEnum(versionStr: []const u8) !models.SupportedVersion {
    if (std.mem.eql(u8, "4.0", versionStr)) {
        return models.SupportedVersion.R4;
    } else if (std.mem.eql(u8, "5.0", versionStr)) {
        return models.SupportedVersion.R5;
    }
    return error.InvalidProfileVersion;
}

fn cleanUpOutputFile(arena: std.mem.Allocator, init: std.process.Init, dir: std.Io.Dir, filePath: []const u8) !void {
    const file = try dir.openFile(init.io, filePath, .{});
    defer file.close(init.io);

    const stat = try file.stat(init.io);

    const fileBuf = try arena.alloc(u8, stat.size);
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
            try writeEmptyOutputFile(init, dir, filePath);
        }
    } else {
        unreachable;
    }
}

fn writeEmptyOutputFile(init: std.process.Init, dir: std.Io.Dir, filePath: []const u8) !void {
    const out_file = try dir.createFile(init.io, filePath, .{});
    defer out_file.close(init.io);

    var out_buffer: [4096]u8 = undefined;
    var out_writer = out_file.writer(init.io, &out_buffer);
    var writer = &out_writer.interface;

    _ = try writer.write("{\"resourceType\":\"OperationOutcome\"}");
    try writer.flush();
}
