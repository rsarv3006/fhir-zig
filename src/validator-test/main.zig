const std = @import("std");
const validator = @import("fhir_zig_validator");

const JavaResultRules = struct {
    errorCount: usize,
    warningCount: ?usize = null,
    infoCount: ?usize = null,
    output: ?[]const []const u8 = null,
};

const JavaResult = struct {
    rules: JavaResultRules,
};

const TestCase = struct {
    name: []const u8,
    file: []const u8,
    version: ?[]const u8 = null,
    module: ?[]const u8 = null,
    java: ?std.json.Value = null, // []const u8 OR JavaResult
};

const Manifest = struct {
    @"test-cases": []TestCase,
};

pub fn main(init: std.process.Init) !void {
    const arena: std.mem.Allocator = init.arena.allocator();

    const args = try init.minimal.args.toSlice(arena);
    for (args) |arg| {
        std.log.info("arg: {s}", .{arg});
    }

    if (args.len < 2) {
        std.log.err("usage: zig-validate-test -manifest {{path}}\n", .{});
        return;
    }

    var manifestPath: []const u8 = "";
    var i: usize = 1;
    while (i < args.len) : (i += 1) {
        if (std.mem.eql(u8, "-manifest", args[i]) and i + 1 < args.len) {
            manifestPath = args[i + 1];
        }
    }

    if (manifestPath.len == 0) {
        std.log.err("Manifest path not found\n", .{});
    }

    const cwd = std.Io.Dir.cwd();

    const dir = try cwd.openDir(init.io, ".", .{ .iterate = true });
    defer dir.close(init.io);

    const file = try dir.openFile(init.io, manifestPath, .{});
    defer file.close(init.io);

    const stat = try file.stat(init.io);

    const resourcesBuffer = try arena.alloc(u8, stat.size);
    defer arena.free(resourcesBuffer);
    var file_reader = file.reader(init.io, resourcesBuffer);

    const reader = &file_reader.interface;
    try reader.readSliceAll(resourcesBuffer);

    var local_diagnostics = std.json.Diagnostics{};
    const parsedManifest = std.json.parseFromSlice(Manifest, arena, resourcesBuffer, .{ .ignore_unknown_fields = true, .diagnostics = &local_diagnostics }) catch |err| {
        var buf: [4096]u8 = undefined;
        var fixedWriter: std.Io.Writer = .fixed(&buf);
        local_diagnostics.dump(&fixedWriter, err, "manifest") catch {};
        try fixedWriter.flush();
        const output = fixedWriter.buffered();
        std.debug.print("{s}", .{output});
        return error.Borked;
    };
    defer parsedManifest.deinit();

    for (parsedManifest.value.@"test-cases") |test_case| {
        if (isValidModule(test_case) and hasJavaOutput(test_case)) {
            try runValidationOnTestCase(init, arena, test_case);
        }
    }
}

fn isValidModule(test_case: TestCase) bool {
    if (test_case.module) |module| {
        if (std.mem.eql(u8, module, "tx")) {
            return true;
        }
    }
    return false;
}

fn hasJavaOutput(test_case: TestCase) bool {
    if (test_case.java) |_| {
        return true;
    }
    return false;
}

fn parseTestCaseVersion(test_case: TestCase) validator.models.SupportedVersion {
    if (test_case.version) |version| {
        if (std.mem.eql(u8, version, "4.0")) {
            return .R4;
        } else if (std.mem.eql(u8, version, "5.0")) {
            return .R5;
        }
    }

    if (test_case.java) |java_val| {
        const java_string = switch (java_val) {
            .string => |s| s,
            else => return .R4,
        };

        if (std.mem.containsAtLeast(u8, java_string, 1, "R5")) {
            return .R5;
        }
    }

    return .R4;
}

fn runValidationOnTestCase(
    init: std.process.Init,
    arena: std.mem.Allocator,
    test_case: TestCase,
) !void {
    const version = parseTestCaseVersion(test_case);

    const outpath = try std.fmt.allocPrint(
        arena,
        "fhir-zig-output/{s}",
        .{test_case.file},
    );
    defer arena.free(outpath);

    try validator.initiateStreamingValidation(init, arena, test_case.file, version, test_case.file);
}
