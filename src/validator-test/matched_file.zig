const std = @import("std");
const validator = @import("fhir_zig_validator");

const readJsonFileIntoStruct = @import("file_read.zig").readJsonFileIntoStruct;

pub const MatchedResultSaveItem = struct {
    didMatch: bool,
    validatorPath: []const u8,
    javaPath: []const u8,
    version: []const u8,
};

pub const MatchedResultSave = struct {
    results: []MatchedResultSaveItem,
};

const matched_result_save_file_path = "output/fhir-zig-test-case-output/matched-result-save.json";

pub fn getMatchedJson(init: std.process.Init, arena: std.mem.Allocator, dir: std.Io.Dir) !std.json.Parsed(MatchedResultSave) {
    return try readJsonFileIntoStruct(MatchedResultSave, init, arena, dir, matched_result_save_file_path);
}

pub fn saveMatchedJson(init: std.process.Init, arena: std.mem.Allocator, dir: std.Io.Dir, results: std.ArrayList(MatchedResultSaveItem)) !void {
    const matched_result_file = try dir.createFile(init.io, matched_result_save_file_path, .{});
    defer matched_result_file.close(init.io);

    const buffer = try arena.alloc(u8, results.items.len * 100);

    const result_to_save: MatchedResultSave = .{
        .results = results.items,
    };

    var file_writer = matched_result_file.writer(init.io, buffer);
    const writer_interface = &file_writer.interface;

    try std.json.Stringify.value(result_to_save, .{ .whitespace = .indent_2 }, writer_interface);
    try writer_interface.flush();
}

pub fn doResultsHaveRegressions(init: std.process.Init, arena: std.mem.Allocator, dir: std.Io.Dir, current_results: std.ArrayList(MatchedResultSaveItem)) !bool {
    var total_count: u32 = 0;
    var matched_count: u32 = 0;
    var regression_count: u32 = 0;

    const previous_results = try getMatchedJson(init, arena, dir);

    for (current_results.items) |current_result| {
        total_count += 1;
        if (current_result.didMatch) {
            matched_count += 1;
        }

        for (previous_results.value.results) |previous_result| {
            if (std.mem.eql(u8, previous_result.javaPath, current_result.javaPath)) {
                if (!current_result.didMatch) {
                    if (current_result.didMatch != previous_result.didMatch) {
                        std.log.warn("Regression Found for validator test case: Validator: {s} Java: {s}", .{ current_result.validatorPath, current_result.javaPath });
                        regression_count += 1;
                    }
                }
            }
        }
    }

    std.log.info("Total Test Cases: {} - Matched Result Test Cases: {} - Regressions: {}", .{ total_count, matched_count, regression_count });

    return regression_count > 0;
}
