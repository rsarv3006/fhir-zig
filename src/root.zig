//! fhir-zig: FHIR R4/R5 types and (eventually) validation for Zig.

const std = @import("std");
pub const r4 = @import("r4/mod.zig");
pub const r5 = @import("r5/mod.zig");

const Io = std.Io;

const ir = @import("intermediate_representation.zig");
pub const irTypes = @import("ir.zig");
const emitter = @import("emitter.zig");

pub fn buildIrCrossWalk(
    arena: std.mem.Allocator,
    ir_array: std.ArrayList(irTypes.FhirType),
) !std.ArrayList([]const u8) {
    var ir_name_crosswalk = try std.ArrayList([]const u8).initCapacity(arena, ir_array.items.len);

    for (ir_array.items) |ir_item| {
        switch (ir_item) {
            .primitive => |p| {
                try ir_name_crosswalk.append(arena, p.name);
            },
            .structure => |s| {
                try ir_name_crosswalk.append(arena, s.name);
            },
            .enumeration => |e| {
                try ir_name_crosswalk.append(arena, e.name);
            },
            .oneOf => |o| {
                try ir_name_crosswalk.append(arena, o.name);
            },
        }
    }
    return ir_name_crosswalk;
}

pub fn createIntermediateRepresentation(
    arena: std.mem.Allocator,
    initIo: Io,
    file_paths: std.ArrayList([]const u8),
) !std.ArrayList(irTypes.FhirType) {
    const cwd = std.Io.Dir.cwd();
    const dir = try cwd.openDir(initIo, ".", .{ .iterate = true });
    defer dir.close(initIo);

    var parsed_files = try std.ArrayList(std.json.Parsed(std.json.Value)).initCapacity(arena, file_paths.items.len);

    for (file_paths.items) |file_path| {
        const file = try dir.openFile(initIo, file_path, .{});
        defer file.close(initIo);

        const stat = try file.stat(initIo);

        const resources_buffer = try arena.alloc(u8, stat.size);
        defer arena.free(resources_buffer);
        var file_reader = file.reader(initIo, resources_buffer);

        const reader = &file_reader.interface;
        try reader.readSliceAll(resources_buffer);

        const resourcesParsed = try std.json.parseFromSlice(std.json.Value, arena, resources_buffer, .{});

        try parsed_files.append(arena, resourcesParsed);
    }

    const fhir_types_arr = try ir.buildIntermediateRepresentationFromBundles(arena, try parsed_files.toOwnedSlice(arena));

    const out_file = try dir.createFile(initIo, "ir-rep.debug.json", .{});
    defer out_file.close(initIo);

    var out_buffer: [4096]u8 = undefined;
    var out_writer = out_file.writer(initIo, &out_buffer);
    const writer = &out_writer.interface;

    try std.json.Stringify.value(fhir_types_arr.items, .{ .whitespace = .indent_2 }, writer);
    try writer.flush();

    return fhir_types_arr;
}

fn emitFhirTypes(
    arena: std.mem.Allocator,
    initIo: Io,
    file_paths: std.ArrayList([]const u8),
    fhir_version: []const u8,
) !void {
    const start = std.Io.Clock.now(.awake, initIo);

    var emitter_arena = std.heap.ArenaAllocator.init(arena);
    defer emitter_arena.deinit();

    const fhirTypesArr = try createIntermediateRepresentation(
        emitter_arena.allocator(),
        initIo,
        file_paths,
    );

    std.log.info("fhirTypesArr: {}", .{@TypeOf(fhirTypesArr)});

    const emitted = try emitter.emit(emitter_arena.allocator(), fhirTypesArr);

    const parts = &[_][]const u8{ "src/", fhir_version, "/generated" };

    const cwd = std.Io.Dir.cwd();
    const dir = try cwd.openDir(initIo, ".", .{ .iterate = true });
    defer dir.close(initIo);

    var output_dir: std.Io.Dir = try cwd.openDir(initIo, try std.mem.concat(emitter_arena.allocator(), u8, parts), .{});
    defer output_dir.close(initIo);

    const irFile: std.Io.File = try output_dir.createFile(initIo, "fhir.zig", .{});
    defer irFile.close(initIo);

    var file_writer = irFile.writer(initIo, &.{});
    const writer_zig_out = &file_writer.interface;

    const byte_written = try writer_zig_out.write(emitted);
    std.log.debug("Successfully wrote {d} bytes.", .{byte_written});

    const end = std.Io.Clock.now(.awake, initIo);
    const duration = start.durationTo(end);
    std.log.debug("Elapsed time: {} ms", .{duration.toMilliseconds()});
}

pub fn createR4IntermediateRepresentation(arena: std.mem.Allocator, initIo: Io) !std.ArrayList(irTypes.FhirType) {
    var file_paths = try std.ArrayList([]const u8).initCapacity(arena, 2);
    defer file_paths.deinit(arena);
    try file_paths.append(arena, "schemas/schema-json-r4/profiles-resources.json");
    try file_paths.append(arena, "schemas/schema-json-r4/profiles-types.json");

    return try createIntermediateRepresentation(arena, initIo, file_paths);
}

pub fn createR5IntermediateRepresentation(arena: std.mem.Allocator, initIo: Io) !std.ArrayList(irTypes.FhirType) {
    var file_paths = try std.ArrayList([]const u8).initCapacity(arena, 2);
    defer file_paths.deinit(arena);
    try file_paths.append(arena, "schemas/schema-json-r5/profiles-resources.json");
    try file_paths.append(arena, "schemas/schema-json-r5/profiles-types.json");

    return try createIntermediateRepresentation(arena, initIo, file_paths);
}

// emit types
pub fn emitFhirR4Types(arena: std.mem.Allocator, initIo: Io) !void {
    var filePaths = try std.ArrayList([]const u8).initCapacity(arena, 2);
    defer filePaths.deinit(arena);
    try filePaths.append(arena, "schemas/schema-json-r4/profiles-resources.json");
    try filePaths.append(arena, "schemas/schema-json-r4/profiles-types.json");
    try emitFhirTypes(arena, initIo, filePaths, "r4");
}

pub fn emitFhirR5Types(arena: std.mem.Allocator, initIo: Io) !void {
    var filePaths = try std.ArrayList([]const u8).initCapacity(arena, 2);
    defer filePaths.deinit(arena);
    try filePaths.append(arena, "schemas/schema-json-r5/profiles-resources.json");
    try filePaths.append(arena, "schemas/schema-json-r5/profiles-types.json");
    try emitFhirTypes(arena, initIo, filePaths, "r5");
}

// TODO: Fix the handling here
pub fn emitFhirStu6Types(incArena: std.mem.Allocator, initIo: Io) !void {
    var heapArena = std.heap.ArenaAllocator.init(incArena);
    defer heapArena.deinit();

    const allocator = heapArena.allocator();

    const cwd = std.Io.Dir.cwd();

    const folder = "schemas/schema-json-stu6/";

    const dir = try std.Io.Dir.openDir(cwd, initIo, folder, .{ .iterate = true });
    defer dir.close(initIo);

    var walker = try dir.walk(allocator);
    defer walker.deinit();

    var filePaths = try std.ArrayList([]const u8).initCapacity(allocator, 2);
    defer filePaths.deinit(allocator);

    while (try walker.next(initIo)) |node| {
        if (node.depth() == 1 and node.kind == .file and std.mem.startsWith(u8, node.path, "StructureDefinition")) {
            const parts = &[_][]const u8{ folder, node.path };

            try filePaths.append(allocator, try std.mem.concat(allocator, u8, parts));
        }
    }

    try emitFhirTypes(allocator, initIo, filePaths, "stu6");
}

test {
    _ = @import("json_parse_tests.zig");
    _ = @import("emitter_test.zig");
    _ = @import("utils_test.zig");
    _ = @import("r4/mod.zig");
    _ = @import("r5/mod.zig");
}
