const std = @import("std");
const model = @import("model.zig");
const fhir_zig = @import("fhir_zig");
const models = @import("model.zig");

const LOOP_COUNT: u32 = 10000;

pub fn streamValidate(
    arena: std.mem.Allocator,
    initIo: std.Io,
    inputFilePath: []const u8,
    version: model.SupportedVersion,
    issueWriter: *std.Io.Writer,
) !void {
    std.log.debug("Walking json file: {s}", .{inputFilePath});
    const cwd = std.Io.Dir.cwd();

    const dir = try cwd.openDir(initIo, ".", .{ .iterate = true });
    defer dir.close(initIo);

    const file = try dir.openFile(initIo, inputFilePath, .{});
    defer file.close(initIo);

    const buffer = try arena.alloc(u8, 64_000);
    defer arena.free(buffer);

    var bufferedReader = file.reader(initIo, buffer);

    var diagnostics = std.json.Diagnostics{};
    var jsonReader = std.json.Reader.init(arena, &bufferedReader.interface);
    jsonReader.enableDiagnostics(&diagnostics);

    std.debug.assert(try jsonReader.next() == .object_begin);

    var shouldLoop = true;
    var isBundle = false;
    var topLevelResourceType: []const u8 = undefined;

    while (shouldLoop) {
        const token = try jsonReader.next();

        switch (token) {
            .object_end => {
                shouldLoop = false;
            },
            .string => |key| {
                if (std.mem.eql(u8, key, "resourceType")) {
                    const nextFromResourceType = try jsonReader.next();

                    topLevelResourceType = switch (nextFromResourceType) {
                        .string => |s| s,
                        else => "?",
                    };

                    if (std.mem.eql(u8, "Bundle", topLevelResourceType)) {
                        isBundle = true;
                    } else {
                        break;
                    }
                } else if (std.mem.eql(u8, key, "entry")) {
                    break;
                } else {
                    try jsonReader.skipValue();
                }
            },
            else => {},
        }
    }

    if (!isBundle) {
        bufferedReader = file.reader(initIo, buffer);
        jsonReader = std.json.Reader.init(arena, &bufferedReader.interface);
        diagnostics = std.json.Diagnostics{};
        jsonReader.enableDiagnostics(&diagnostics);
    }
    defer jsonReader.deinit();

    var entryArena = std.heap.ArenaAllocator.init(arena);
    defer entryArena.deinit();

    var resourceParsedCount: u32 = 0;
    var failedResourceCount: u32 = 0;

    var start = std.Io.Clock.now(.awake, initIo);

    if (isBundle == true) {
        std.debug.assert(try jsonReader.next() == .array_begin);
    }
    shouldLoop = true;
    while (shouldLoop) {
        const peek = try jsonReader.peekNextTokenType();
        if (peek == .array_end and isBundle) {
            _ = try jsonReader.next();
            break;
        } else if (!isBundle) {
            shouldLoop = false;
        }

        _ = entryArena.reset(.retain_capacity);

        const entryAllocator = entryArena.allocator();
        const entryValue = try std.json.innerParse(std.json.Value, entryAllocator, &jsonReader, .{
            .max_value_len = std.json.default_max_value_len,
            .parse_numbers = false,
        });

        var resourceToParse: std.json.Value = entryValue;
        if (isBundle == true) {
            if (entryValue.object.get("resource")) |otherThing| {
                resourceToParse = otherThing;
            }
        }

        var local_diagnostics = std.json.Diagnostics{};
        if (version == .R4) {
            const resource = std.json.parseFromValue(fhir_zig.r4.generated.Resource, entryAllocator, resourceToParse, .{ .parse_numbers = false, .diagnostics = &local_diagnostics }) catch |err| {
                const resourceType = if (resourceToParse.object.get("resourceType")) |v| v.string else "unknown";

                const expr = if (isBundle) try std.fmt.allocPrint(entryAllocator, "Bundle.entry[{d}].resource", .{resourceParsedCount}) else try std.fmt.allocPrint(entryAllocator, "{s}", .{resourceType});

                var buf: [4096]u8 = undefined;
                // TODO: don't use fixed buffer writer
                var fixedWriter: std.Io.Writer = .fixed(&buf);
                local_diagnostics.dump(&fixedWriter, err, inputFilePath) catch {};
                try fixedWriter.flush();
                const output = fixedWriter.buffered();

                const issue = models.Issue{
                    .severity = .@"error",
                    .code = "invalid",
                    .details = .{ .text = @errorName(err) },
                    .expression = &[_][]const u8{expr},
                    .diagnostics = output,
                    .extension = null,
                };
                // try issue.write(writer);
                try issue.stringify(issueWriter);

                resourceParsedCount += 1;
                failedResourceCount += 1;
                continue;
            };
            resourceParsedCount += 1;

            _ = resource;
        } else {
            const resource = std.json.parseFromValue(fhir_zig.r5.generated.Resource, entryAllocator, resourceToParse, .{ .parse_numbers = false, .diagnostics = &local_diagnostics }) catch |err| {
                const resourceType = if (resourceToParse.object.get("resourceType")) |v| v.string else "unknown";

                const expr = if (isBundle) try std.fmt.allocPrint(entryAllocator, "Bundle.entry[{d}].resource", .{resourceParsedCount}) else try std.fmt.allocPrint(entryAllocator, "{s}", .{resourceType});

                var buf: [4096]u8 = undefined;
                // TODO: don't use fixed buffer writer
                var fixedWriter: std.Io.Writer = .fixed(&buf);
                local_diagnostics.dump(&fixedWriter, err, inputFilePath) catch {};
                try fixedWriter.flush();
                const output = fixedWriter.buffered();

                const issue = models.Issue{
                    .severity = .@"error",
                    .code = "invalid",
                    .details = .{ .text = @errorName(err) },
                    .expression = &[_][]const u8{expr},
                    .diagnostics = output,
                    .extension = null,
                };
                // try issue.write(writer);
                try issue.stringify(issueWriter);

                resourceParsedCount += 1;
                failedResourceCount += 1;
                continue;
            };
            resourceParsedCount += 1;

            _ = resource;
        }

        if (resourceParsedCount % LOOP_COUNT == 0) {
            try printProgress(initIo, resourceParsedCount, failedResourceCount, start);
            start = std.Io.Clock.now(.awake, initIo);
            try issueWriter.flush();
        }
    }

    try printProgress(initIo, resourceParsedCount, failedResourceCount, start);
    start = std.Io.Clock.now(.awake, initIo);
    try issueWriter.flush();
}

fn printProgress(initIo: std.Io, resourceParsedCount: u32, failedResourceCount: u32, start: std.Io.Timestamp) !void {
    const end = std.Io.Clock.now(.awake, initIo);
    const duration = start.durationTo(end);

    std.log.info("Total Resources: {d} Parsed Resources: {d} Failed Resources: {d} - Elapsed Time: {} ms", .{ resourceParsedCount, resourceParsedCount - failedResourceCount, failedResourceCount, duration.toMilliseconds() });
}
