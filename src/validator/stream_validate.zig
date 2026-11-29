const std = @import("std");
const model = @import("model.zig");
const fhir_zig = @import("fhir_zig");
const models = @import("model.zig");
const json_tree_builder = @import("json_tree_builder.zig");
const buildJsonTree = json_tree_builder.buildJsonTree;
const validateEntryFromIr = @import("validate_tree_object_with_intermediate_representation.zig").validateEntryFromIR;

const LOOP_COUNT: u32 = 10000;

pub fn streamValidate(
    arena: std.mem.Allocator,
    init_io: std.Io,
    file: std.Io.File,
    version: model.SupportedVersion,
    issue_writer: *std.Io.Writer,
    intermediate_representation: std.ArrayList(fhir_zig.irTypes.FhirType),
    ir_crosswalk: std.ArrayList([]const u8),
) !void {
    _ = version;

    try issue_writer.writeAll("{\"resourceType\":\"OperationOutcome\", \"issue\": [ ");
    // TODO: There has to be a better way

    // This order is important, remember defer unwinds
    defer issue_writer.flush() catch unreachable;
    defer issue_writer.writeAll("]}") catch unreachable;

    const buffer = try arena.alloc(u8, 64_000);
    defer arena.free(buffer);

    var bufferedReader = file.reader(init_io, buffer);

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
        bufferedReader = file.reader(init_io, buffer);
        jsonReader = std.json.Reader.init(arena, &bufferedReader.interface);
        diagnostics = std.json.Diagnostics{};
        jsonReader.enableDiagnostics(&diagnostics);
    }
    defer jsonReader.deinit();

    var entry_arena = std.heap.ArenaAllocator.init(arena);
    defer entry_arena.deinit();

    const resourceParsedCount: u32 = 0;
    const failedResourceCount: u32 = 0;

    var start = std.Io.Clock.now(.awake, init_io);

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

        _ = entry_arena.reset(.retain_capacity);

        const entry_allocator = entry_arena.allocator();
        // const entryValue = try std.json.innerParse(std.json.Value, entryAllocator, &jsonReader, .{
        //     .max_value_len = std.json.default_max_value_len,
        //     .parse_numbers = false,
        // });

        // var resourceToParse: std.json.Value = entryValue;
        // if (isBundle == true) {
        //     if (entryValue.object.get("resource")) |otherThing| {
        //         resourceToParse = otherThing;
        //     }
        // }

        // var local_diagnostics = std.json.Diagnostics{};

        const entry_tree = try buildJsonTree(entry_allocator, &jsonReader, &diagnostics);

        const entry_tree_object = switch (entry_tree) {
            .object => |o| o,
            else => return error.EntryIsNotAnObject,
        };

        for (entry_tree_object.members) |member| {
            if (std.mem.eql(u8, member.key, "resourceType")) {
                const resourceTypeNode = switch (member.value) {
                    .string => |s| s,
                    else => return error.resourceTypeIsNotAString,
                };
                const resourceType = resourceTypeNode.value;

                for (ir_crosswalk.items, 0..) |crosswalk_resource_name, i| {
                    if (std.mem.eql(u8, crosswalk_resource_name, resourceType)) {
                        const resource_ir = intermediate_representation.items[i];

                        std.log.info("found ir for resource type", .{});
                        try validateEntryFromIr(entry_tree_object, resource_ir, issue_writer, intermediate_representation, ir_crosswalk);
                    }
                }
            }
        }

        if (resourceParsedCount % LOOP_COUNT == 0) {
            try printProgress(init_io, resourceParsedCount, failedResourceCount, start);
            start = std.Io.Clock.now(.awake, init_io);
            try issue_writer.flush();
        }
    }

    try printProgress(init_io, resourceParsedCount, failedResourceCount, start);
    start = std.Io.Clock.now(.awake, init_io);
    try issue_writer.flush();
}

fn printProgress(initIo: std.Io, resourceParsedCount: u32, failedResourceCount: u32, start: std.Io.Timestamp) !void {
    const end = std.Io.Clock.now(.awake, initIo);
    const duration = start.durationTo(end);

    std.log.info("Total Resources: {d} Parsed Resources: {d} Failed Resources: {d} - Elapsed Time: {} ms", .{ resourceParsedCount, resourceParsedCount - failedResourceCount, failedResourceCount, duration.toMilliseconds() });
}

// const resource = std.json.parseFromValue(fhir_zig.r4.generated.Resource, entryAllocator, resourceToParse, .{ .parse_numbers = false, .diagnostics = &local_diagnostics }) catch |err| {
//     const resourceType = if (resourceToParse.object.get("resourceType")) |v| v.string else "unknown";

//     const expr = if (isBundle) try std.fmt.allocPrint(entryAllocator, "Bundle.entry[{d}].resource", .{resourceParsedCount}) else try std.fmt.allocPrint(entryAllocator, "{s}", .{resourceType});

//     var buf: [4096]u8 = undefined;
//     // TODO: don't use fixed buffer writer
//     var fixedWriter: std.Io.Writer = .fixed(&buf);
//     local_diagnostics.dump(&fixedWriter, err, inputFilePath) catch {};
//     try fixedWriter.flush();
//     const output = fixedWriter.buffered();

//     const issue = models.Issue{
//         .severity = .@"error",
//         .code = "invalid",
//         .details = .{ .text = @errorName(err) },
//         .expression = &[_][]const u8{expr},
//         .diagnostics = output,
//         .extension = null,
//     };
//     // try issue.write(writer);
//     try issue.stringify(issueWriter);

//     resourceParsedCount += 1;
//     failedResourceCount += 1;
//     continue;
// };
// resourceParsedCount += 1;

// _ = resource;
