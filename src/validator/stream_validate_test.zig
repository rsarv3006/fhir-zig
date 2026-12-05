const std = @import("std");
const fhir_zig = @import("fhir_zig");
const models = @import("model.zig");
const streamValidate = @import("stream_validate.zig").streamValidate;

test "stream validate" {
    std.testing.log_level = .debug;
    std.log.info("stream validate test R4", .{});
    const version: models.SupportedVersion = .R4;
    const io = std.testing.io;

    var arena_alloc: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena_alloc.deinit();
    var arena = arena_alloc.allocator();

    var tmp_dir = std.testing.tmpDir(.{});
    defer tmp_dir.cleanup();

    try tmp_dir.dir.writeFile(io, .{
        .sub_path = "input.json",
        .data =
        \\{
        \\  "resourceType": "Patient",
        \\  "id": 6754309
        \\}
        ,
    });

    const file = try tmp_dir.dir.openFile(io, "input.json", .{});
    defer file.close(io);

    const intermediate_representation = if (version == .R4) try fhir_zig.createR4IntermediateRepresentation(arena, io) else try fhir_zig.createR5IntermediateRepresentation(arena, io);
    const ir_crosswalk = try fhir_zig.buildIrCrossWalk(arena, intermediate_representation);

    var out_buffer = try arena.alloc(u8, 8192);
    defer arena.destroy(&out_buffer);
    var writer: std.Io.Writer = .fixed(out_buffer);

    try streamValidate(
        arena,
        std.testing.io,
        file,
        .R4,
        &writer,
        intermediate_representation,
        ir_crosswalk,
    );

    std.log.info("buffer: {s}", .{writer.buffered()});
}

test "stream validate R5" {
    std.testing.log_level = .debug;
    std.log.info("stream validate test R5", .{});
    const version: models.SupportedVersion = .R4;
    const io = std.testing.io;

    var arena_alloc: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena_alloc.deinit();
    var arena = arena_alloc.allocator();

    var tmp_dir = std.testing.tmpDir(.{});
    defer tmp_dir.cleanup();

    try tmp_dir.dir.writeFile(io, .{
        .sub_path = "input.json",
        .data =
        \\{
        \\  "resourceType": "Patient",
        \\  "id": 6754309
        \\}
        ,
    });

    const file = try tmp_dir.dir.openFile(io, "input.json", .{});
    defer file.close(io);

    const intermediate_representation = if (version == .R4) try fhir_zig.createR4IntermediateRepresentation(arena, io) else try fhir_zig.createR5IntermediateRepresentation(arena, io);
    const ir_crosswalk = try fhir_zig.buildIrCrossWalk(arena, intermediate_representation);

    var out_buffer = try arena.alloc(u8, 8192);
    defer arena.destroy(&out_buffer);
    var writer: std.Io.Writer = .fixed(out_buffer);

    try streamValidate(
        arena,
        std.testing.io,
        file,
        .R5,
        &writer,
        intermediate_representation,
        ir_crosswalk,
    );

    std.log.info("buffer: {s}", .{writer.buffered()});
}
