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
        std.debug.print("usage: zig-validate <file> [-version 4.0]\n", .{});
        return;
    }

    const filepath = args[1];

    if (std.mem.endsWith(u8, filepath, ".json")) {} else {
        std.log.err("zig validate only supports .json files at this time\n", .{});
        return;
    }

    var versionStr: []const u8 = "4.0";
    var i: usize = 2;
    while (i < args.len) : (i += 1) {
        if (std.mem.eql(u8, "-version", args[i]) and i + 1 < args.len) {
            versionStr = args[i + 1];
            i += 1;
        }
    }

    const version = convertStringVersionToEnum(versionStr) catch {
        std.log.err("Invalid profile version specified. Received: {s}", .{versionStr});
        return;
    };

    const stdout = std.Io.File.stdout();
    var buf: [4096]u8 = undefined;
    var writer = stdout.writer(init.io, &buf);

    try streamValidate(arena, init.io, filepath, version, &writer.interface);
    try writer.interface.flush();

    std.debug.print("Finished validating file: {s}\n", .{filepath});
}

fn convertStringVersionToEnum(versionStr: []const u8) !model.SupportedVersion {
    if (std.mem.eql(u8, "4.0", versionStr)) {
        return model.SupportedVersion.R4;
    } else if (std.mem.eql(u8, "5.0", versionStr)) {
        return model.SupportedVersion.R5;
    }
    return error.InvalidProfileVersion;
}
