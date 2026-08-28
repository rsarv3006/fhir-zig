const std = @import("std");
const model = @import("model.zig");

pub fn validateValue(allocator: std.mem.Allocator, comptime T: type, json: std.json.Value) !model.ValidationOperationOutcome {
    _ = allocator;
    _ = json;
    _ = T;
    unreachable;
}

// pub fn pocTestJsonRead(arena: std.mem.Allocator, initIo: Io) !void {
//     const inputFilePath = "/home/rjs/dev/fhir-zig/synthea/output/all_patients.json";

//     try walk.walkJsonFile(arena, initIo, inputFilePath);
// }
