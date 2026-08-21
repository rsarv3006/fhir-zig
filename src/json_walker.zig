const std = @import("std");
const thing = @import("./r4/generated/fhir.zig");

const LOOP_COUNT: u32 = 10000;

pub fn walkJsonFile(
    arena: std.mem.Allocator,
    initIo: std.Io,
    inputFilePath: []const u8,
) !void {
    std.debug.print("Walking json file: {s}\n", .{inputFilePath});
    const cwd = std.Io.Dir.cwd();

    const dir = try cwd.openDir(initIo, ".", .{ .iterate = true });
    defer dir.close(initIo);

    const file = try dir.openFile(initIo, inputFilePath, .{});
    defer file.close(initIo);

    const buffer = try arena.alloc(u8, 64_000);
    defer arena.free(buffer);

    var bufferedReader = file.reader(initIo, buffer);

    var jsonReader = std.json.Reader.init(arena, &bufferedReader.interface);
    defer jsonReader.deinit();

    std.debug.assert(try jsonReader.next() == .object_begin);

    var shouldLoop = true;
    while (shouldLoop) {
        const token = try jsonReader.next();

        switch (token) {
            .object_end => {
                shouldLoop = false;
            },
            .string => |key| {
                if (std.mem.eql(u8, key, "resourceType")) {
                    const nextFromResourceType = try jsonReader.next();

                    std.debug.print("key: {s} - val: {s}\n", .{ key, nextFromResourceType.string });
                } else if (std.mem.eql(u8, key, "entry")) {
                    break;
                } else {
                    try jsonReader.skipValue();
                }
            },
            else => {},
        }
    }

    std.debug.assert(try jsonReader.next() == .array_begin);

    var entryArena = std.heap.ArenaAllocator.init(arena);
    defer entryArena.deinit();

    var resourceParsedCount: u32 = 0;

    var start = std.Io.Clock.now(.awake, initIo);

    shouldLoop = true;
    while (shouldLoop) {
        const peek = try jsonReader.peekNextTokenType();
        if (peek == .array_end) {
            _ = try jsonReader.next();
            break;
        }

        _ = entryArena.reset(.retain_capacity);

        const entryAllocator = entryArena.allocator();
        const entryValue = try std.json.innerParse(std.json.Value, entryAllocator, &jsonReader, .{
            .max_value_len = std.json.default_max_value_len,
            .parse_numbers = false,
        });

        // std.debug.print("\n=== entryValue ===\n", .{});
        // std.debug.print("{f}\n", .{std.json.fmt(entryValue, .{ .whitespace = .indent_2 })});
        // std.debug.print("\n==================\n", .{});

        if (entryValue.object.get("resource")) |otherThing| {
            const resource = try std.json.parseFromValue(thing.Resource, entryAllocator, otherThing, .{ .parse_numbers = false });
            resourceParsedCount += 1;

            _ = resource;
        }

        if (resourceParsedCount % LOOP_COUNT == 0) {
            const end = std.Io.Clock.now(.awake, initIo);
            const duration = start.durationTo(end);
            std.debug.print("Elapsed time: {} ms\n", .{duration.toMilliseconds()});

            std.debug.print("Parsed Resources: {d} - Elapsed Time: {} ms\n", .{ resourceParsedCount, duration.toMilliseconds() });

            start = std.Io.Clock.now(.awake, initIo);
        }

        // validate(resource)

    }
}
