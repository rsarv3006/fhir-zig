const std = @import("std");
const fhir_zig = @import("fhir_zig");
const validator = @import("fhir_zig_validator");
const Issue = validator.models.Issue;
const OutcomesBundle = @import("file_read.zig").OutcomesBundle;
const readJsonFileIntoStruct = @import("file_read.zig").readJsonFileIntoStruct;
const matched_file = @import("matched_file.zig");
const MatchedResultSaveItem = matched_file.MatchedResultSaveItem;
const models = @import("models.zig");
const utils = @import("utils.zig");

pub fn main(init: std.process.Init) !void {
    const arena: std.mem.Allocator = init.arena.allocator();

    const args = try init.minimal.args.toSlice(arena);
    for (args) |arg| {
        std.log.info("arg: {s}", .{arg});
    }

    if (args.len < 2) {
        std.log.err("usage: zig-validate-test -manifest {{path}}", .{});
        return;
    }

    var manifest_path: []const u8 = "";
    var i: usize = 1;
    while (i < args.len) : (i += 1) {
        if (std.mem.eql(u8, "-manifest", args[i]) and i + 1 < args.len) {
            manifest_path = args[i + 1];
        }
    }

    if (manifest_path.len == 0) {
        std.log.err("Manifest path not found", .{});
    }

    const cwd = std.Io.Dir.cwd();

    const dir = try cwd.openDir(init.io, ".", .{ .iterate = true });
    defer dir.close(init.io);

    const file = try dir.openFile(init.io, manifest_path, .{});
    defer file.close(init.io);

    const stat = try file.stat(init.io);

    const resources_buffer = try arena.alloc(u8, stat.size);
    defer arena.free(resources_buffer);
    var file_reader = file.reader(init.io, resources_buffer);

    const reader = &file_reader.interface;
    try reader.readSliceAll(resources_buffer);

    var local_diagnostics = std.json.Diagnostics{};
    const parsed_manifest = std.json.parseFromSlice(models.Manifest, arena, resources_buffer, .{ .ignore_unknown_fields = true, .diagnostics = &local_diagnostics }) catch |err| {
        var buf: [4096]u8 = undefined;
        var fixedWriter: std.Io.Writer = .fixed(&buf);
        local_diagnostics.dump(&fixedWriter, err, "manifest") catch {};
        try fixedWriter.flush();
        const output = fixedWriter.buffered();
        std.log.warn("{s}", .{output});
        return error.Borked;
    };
    defer parsed_manifest.deinit();

    const r4_ir = try fhir_zig.createR4IntermediateRepresentation(arena, init.io);
    const r4_crosswalk = try fhir_zig.buildIrCrossWalk(arena, r4_ir);
    const r5_ir = try fhir_zig.createR5IntermediateRepresentation(arena, init.io);
    const r5_crosswalk = try fhir_zig.buildIrCrossWalk(arena, r5_ir);

    var match_results_array = try std.ArrayList(MatchedResultSaveItem).initCapacity(arena, 100);
    for (parsed_manifest.value.@"test-cases") |test_case| {
        if (utils.isValidModule(test_case) and utils.hasJavaOutput(test_case) and utils.isInputFileJson(test_case)) {
            const version = utils.parseTestCaseVersion(test_case);

            const input_file_path = try std.fmt.allocPrint(arena, "output/fhir-test-cases/validator/{s}", .{test_case.file});
            defer arena.free(input_file_path);

            const out_file_path = try std.fmt.allocPrint(arena, "output/fhir-zig-test-case-output/{s}", .{test_case.file});

            if (version == .R4) {
                try validator.initiateStreamingValidation(init, arena, input_file_path, version, out_file_path, r4_ir, r4_crosswalk);
            } else {
                try validator.initiateStreamingValidation(init, arena, input_file_path, version, out_file_path, r5_ir, r5_crosswalk);
            }

            const did_match = try checkResultAgainstJavaResult(init, arena, test_case, out_file_path);

            const java_result_file_path = try utils.getManifestResultPath(arena, test_case);
            try match_results_array.append(arena, .{ .didMatch = did_match, .javaPath = java_result_file_path, .validatorPath = out_file_path, .version = utils.versionToString(version) });
        }
    }

    // TODO: This should work if results file doesn't already exist
    const has_regressions = try matched_file.doResultsHaveRegressions(init, arena, dir, match_results_array);

    if (!has_regressions) {
        std.log.debug("No regressions found, writing results...", .{});
        try matched_file.saveMatchedJson(init, arena, dir, match_results_array);
    } else {
        std.log.debug("Regressions found, not writing results.", .{});
    }
}

fn checkResultAgainstJavaResult(
    init: std.process.Init,
    arena: std.mem.Allocator,
    test_case: models.TestCase,
    out_file_path: []const u8,
) !bool {
    const java_result_file_path = try utils.getManifestResultPath(arena, test_case);

    const cwd = std.Io.Dir.cwd();
    const dir = try cwd.openDir(init.io, ".", .{ .iterate = true });
    defer dir.close(init.io);

    const java_result_issues = try readJsonFileIntoStruct(OutcomesBundle, init, arena, dir, java_result_file_path);
    defer java_result_issues.deinit();

    const outfile_issues = try readJsonFileIntoStruct(OutcomesBundle, init, arena, dir, out_file_path);
    defer outfile_issues.deinit();

    const java_issues = java_result_issues.value;
    const validator_issues = outfile_issues.value;
    if (!std.mem.eql(u8, validator_issues.resourceType, java_issues.resourceType)) {
        std.log.warn("Failed to match Resource Type on output", .{});
        return false;
    }

    if (java_issues.issue) |j_issue| {
        if (validator_issues.issue) |v_issue| {
            if (!(j_issue.len == v_issue.len)) {
                std.log.warn("number of issues not the same", .{});
                return false;
            }
        }

        std.log.warn("Failed to match issues", .{});
        return false;
    } else if (validator_issues.issue) |_| {
        std.log.warn("java reported no issues but validator reported issues", .{});
        return false;
    }

    return true;
}
