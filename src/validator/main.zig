const std = @import("std");
const model = @import("model.zig");
const streamValidate = @import("stream_validate.zig").streamValidate;

pub fn main(init: std.process.Init) !void {
    const arena: std.mem.Allocator = init.arena.allocator();

    const args = try init.minimal.args.toSlice(arena);
    for (args) |arg| {
        std.log.info("arg: {s}", .{arg});
    }

    if (args.len < 2) {
        std.debug.print("usage: zig-validate <file> [-version 4.0] [-outfilePath {{path}}]\n", .{});
        return;
    }

    const filepath = args[1];

    if (std.mem.endsWith(u8, filepath, ".json")) {} else {
        std.log.err("zig validate only supports .json files at this time\n", .{});
        return;
    }

    var versionStr: []const u8 = "4.0";
    var outfilePath: []const u8 = "test-outcome-output.json";
    var i: usize = 2;
    while (i < args.len) : (i += 1) {
        if (std.mem.eql(u8, "-version", args[i]) and i + 1 < args.len) {
            versionStr = args[i + 1];
            i += 1;
        } else if (std.mem.eql(u8, "-outfilePath", args[i]) and i + 1 < args.len) {
            outfilePath = args[i + 1];
            i += 1;
        }
    }

    const version = convertStringVersionToEnum(versionStr) catch {
        std.log.err("Invalid profile version specified. Received: {s}", .{versionStr});
        return;
    };

    const cwd = std.Io.Dir.cwd();
    const dir = try cwd.openDir(init.io, ".", .{ .iterate = true });
    defer dir.close(init.io);

    const out_file = try dir.createFile(init.io, outfilePath, .{});

    var out_buffer: [4096]u8 = undefined;
    var out_writer = out_file.writer(init.io, &out_buffer);
    var writer = &out_writer.interface;

    _ = try writer.write("{\"resourceType\":\"OperationOutcome\", \"issue\": [ ");

    streamValidate(arena, init.io, filepath, version, writer) catch |err| {
        std.log.err("Error during validation - {any}", .{err});
    };

    _ = try writer.write("]}");
    try writer.flush();
    out_file.close(init.io);

    try cleanUpOutputFile(arena, init, dir, outfilePath);

    std.debug.print("Finished validating file: {s}\n", .{filepath});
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

fn convertStringVersionToEnum(versionStr: []const u8) !model.SupportedVersion {
    if (std.mem.eql(u8, "4.0", versionStr)) {
        return model.SupportedVersion.R4;
    } else if (std.mem.eql(u8, "5.0", versionStr)) {
        return model.SupportedVersion.R5;
    }
    return error.InvalidProfileVersion;
}
