const std = @import("std");
const validator = @import("fhir_zig_validator");
const Issue = validator.models.Issue;

pub const OutcomesBundle = struct {
    resourceType: []const u8,
    issue: ?[]Issue = null,
};

pub fn readJsonFileIntoStruct(comptime T: type, init: std.process.Init, arena: std.mem.Allocator, dir: std.Io.Dir, path: []const u8) !std.json.Parsed(T) {
    const file = try dir.openFile(init.io, path, .{});
    defer file.close(init.io);

    const stat = try file.stat(init.io);

    const buffer = try arena.alloc(u8, stat.size);
    defer arena.free(buffer);

    var reader = file.reader(init.io, buffer);

    const reader_interface = &reader.interface;
    try reader_interface.readSliceAll(buffer);

    var local_diagnostics = std.json.Diagnostics{};

    return std.json.parseFromSlice(T, arena, buffer, .{ .diagnostics = &local_diagnostics }) catch |err| {
        var buf: [4096]u8 = undefined;
        var fixedWriter: std.Io.Writer = .fixed(&buf);
        local_diagnostics.dump(&fixedWriter, err, "test") catch {};
        try fixedWriter.flush();
        const output = fixedWriter.buffered();
        std.log.err("================\n{s}\n===================", .{output});

        return err;
    };
}
