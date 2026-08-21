const std = @import("std");
const Io = std.Io;

const fhir_zig = @import("fhir_zig");
const Zprof = @import("zprof").Zprof;

pub fn main(init: std.process.Init) !void {
    // const arena: std.mem.Allocator = init.arena.allocator();

    var debug_alloc: std.heap.DebugAllocator(.{ .stack_trace_frames = 32 }) = .init;
    defer _ = debug_alloc.deinit();

    var zprof: Zprof(.{}) = .init(debug_alloc.allocator(), undefined);

    const allocator = zprof.allocator();

    // try fhir_zig.emitFhirR4Types(allocator, init.io);
    // try fhir_zig.emitFhirR5Types(allocator, init.io);

    try fhir_zig.pocTestJsonRead(allocator, init.io);

    std.debug.print("Has leaks: {}\n", .{zprof.profiler.hasLeaks()});

    // _ = arena;

    // const name: fhir_zig.r4.generated.HumanName = .{
    //     .family = "Test",
    //     .given = &.{"Mc"},
    // };
    // const patient: fhir_zig.r4.generated.Patient = .{ .name = &.{name}, .active = true };

    // _ = patient;

    // const initIo = init.io;

    // const cwd = std.Io.Dir.cwd();
    // const dir = try cwd.openDir(initIo, ".", .{ .iterate = true });
    // defer dir.close(initIo);

    // const file = try dir.openFile(initIo, "output/fhir/Bobbie849_Bernhard322_ed3a8a4e-5acf-17e4-c35c-7b28fdcfd6fb.json", .{});
    // defer file.close(initIo);

    // const stat = try file.stat(initIo);

    // const resourcesBuffer = try allocator.alloc(u8, stat.size);
    // defer allocator.free(resourcesBuffer);
    // var file_reader = file.reader(initIo, resourcesBuffer);

    // const reader = &file_reader.interface;
    // try reader.readSliceAll(resourcesBuffer);

    // const resourcesParsed = try std.json.parseFromSlice(fhir_zig.r4.generated.Bundle, allocator, resourcesBuffer, .{});

    // defer resourcesParsed.deinit();

    // const out_file = try dir.createFile(initIo, "output/fhir/roundtrip.json", .{});
    // defer out_file.close(initIo);

    // var out_buffer: [40096]u8 = undefined;
    // var out_writer = out_file.writer(initIo, &out_buffer);
    // const writer = &out_writer.interface;

    // try std.json.Stringify.value(resourcesParsed.value, .{ .whitespace = .indent_2, .emit_null_optional_fields = false }, writer);
    // try writer.flush();
}
