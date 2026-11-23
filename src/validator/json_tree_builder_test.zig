const std = @import("std");
const json_tree_builder = @import("json_tree_builder.zig");
const buildJsonTree = json_tree_builder.buildJsonTree;
const dumpTree = json_tree_builder.dumpTree;

fn testValueParse(doc: []const u8, expected_string: []const u8) !void {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();

    var diagnostics = std.json.Diagnostics{};
    var stream: std.Io.Reader = .fixed(doc);
    var json_reader: std.json.Scanner.Reader = .init(arena.allocator(), &stream);
    json_reader.enableDiagnostics(&diagnostics);
    defer json_reader.deinit();
    const tree_node = try buildJsonTree(arena.allocator(), &json_reader, &diagnostics);

    var allocating_writer: std.Io.Writer.Allocating = .init(arena.allocator());
    defer allocating_writer.deinit();
    try dumpTree(tree_node, &allocating_writer.writer, 0);
    try std.testing.expectEqualStrings(expected_string, allocating_writer.written());
}

test {
    try testValueParse(
        \\{}
    ,
        \\{ @1:1
        \\} @1:2
        \\
        ,
    );

    try testValueParse(
        \\[]
    ,
        \\[ @1:1
        \\] @1:2
        \\
        ,
    );

    try testValueParse(
        \\[{}]
    ,
        \\[ @1:1
        \\  { @1:2
        \\  } @1:3
        \\] @1:4
        \\
        ,
    );

    try testValueParse(
        \\{
        \\ "a": "test",
        \\ "b": [1, 2, 3],
        \\ "c": {
        \\   "d": [
        \\          {
        \\              "e": "test place 2",
        \\              "f": 5
        \\          }
        \\   ]
        \\  }
        \\}
    ,
        \\{ @1:1
        \\  "a" @2:2: "test" @2:7
        \\  "b" @3:2: [ @3:7
        \\    1 @3:8
        \\    2 @3:11
        \\    3 @3:14
        \\  ] @3:15
        \\  "c" @4:2: { @4:7
        \\    "d" @5:4: [ @5:9
        \\      { @6:11
        \\        "e" @7:15: "test place 2" @7:20
        \\        "f" @8:15: 5 @8:20
        \\      } @9:11
        \\    ] @10:4
        \\  } @11:3
        \\} @12:1
        \\
        ,
    );

    try testValueParse(
        \\{"a":"é","b":1}
    ,
        \\{ @1:1
        \\  "a" @1:2: "é" @1:6
        \\  "b" @1:11: 1 @1:15
        \\} @1:16
        \\
        ,
    );
}
