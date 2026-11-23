const std = @import("std");

pub const Location = struct {
    line: u32,
    column: u32,
};

pub const ArrayTreeNode = struct {
    elements: []const TreeNode,
    start_location: Location,
    end_location: Location,
};

pub const ObjectTreeNodeMember = struct {
    key: []const u8,
    key_location: Location,
    value: TreeNode,
};

pub const ObjectTreeNode = struct {
    start_location: Location,
    end_location: Location,
    members: []const ObjectTreeNodeMember,
};

pub const StringTreeNode = struct {
    value: []const u8,
    start_location: Location,
};

pub const NumberTreeNode = struct {
    value: []const u8,
    start_location: Location,
};

pub const BoolTreeNode = struct {
    value: bool,
    start_location: Location,
};

pub const NullTreeNode = struct {
    start_location: Location,
};

pub const TreeNode = union(enum) {
    object: ObjectTreeNode,
    array: ArrayTreeNode,
    string: StringTreeNode,
    number: NumberTreeNode,
    boolean: BoolTreeNode,
    null: NullTreeNode,
};

fn parseValue(
    entry_allocator: std.mem.Allocator,
    json_reader: *std.json.Reader,
    diagnostics: *std.json.Diagnostics,
    depth: *usize,
) !TreeNode {
    depth.* += 1;
    if (depth.* >= 128) {
        return error.DepthExceeded;
    }

    const peek_token = try json_reader.peekNextTokenType();

    const start: Location = .{
        .line = @intCast(diagnostics.getLine()),
        .column = @intCast(diagnostics.getColumn()),
    };

    switch (peek_token) {
        .string => {
            const token = try json_reader.nextAlloc(entry_allocator, .alloc_always);
            const allocated_string = token.allocated_string;
            depth.* -= 1;
            return .{ .string = .{ .value = allocated_string, .start_location = start } };
        },
        .number => {
            const token = try json_reader.nextAlloc(entry_allocator, .alloc_always);
            const allocated_number = token.allocated_number;
            depth.* -= 1;
            return .{ .number = .{ .value = allocated_number, .start_location = start } };
        },
        .false => {
            _ = try json_reader.nextAlloc(entry_allocator, .alloc_always);
            depth.* -= 1;
            return .{ .boolean = .{ .value = false, .start_location = start } };
        },
        .true => {
            _ = try json_reader.nextAlloc(entry_allocator, .alloc_always);
            depth.* -= 1;
            return .{ .boolean = .{ .value = true, .start_location = start } };
        },
        .null => {
            _ = try json_reader.nextAlloc(entry_allocator, .alloc_always);
            depth.* -= 1;
            return .{ .null = .{ .start_location = start } };
        },
        .object_begin => {
            // consume object begin
            _ = try json_reader.nextAlloc(entry_allocator, .alloc_always);

            // loop grab the key
            var members = try std.ArrayList(ObjectTreeNodeMember).initCapacity(entry_allocator, 5);

            var end: Location = .{
                .line = @intCast(diagnostics.getLine()),
                .column = @intCast(diagnostics.getColumn()),
            };

            while (true) {
                const peek_obj_token = try json_reader.peekNextTokenType();

                switch (peek_obj_token) {
                    .string => {
                        const key_location: Location = .{
                            .line = @intCast(diagnostics.getLine()),
                            .column = @intCast(diagnostics.getColumn()),
                        };

                        const key_token = try json_reader.nextAlloc(entry_allocator, .alloc_always);
                        const key = switch (key_token) {
                            .allocated_string => |s| s,
                            else => return error.ExpectedStringForObjectKey,
                        };

                        const value = try parseValue(entry_allocator, json_reader, diagnostics, depth);

                        try members.append(entry_allocator, .{ .key = key, .key_location = key_location, .value = value });
                    },
                    .object_end => {
                        end = .{
                            .line = @intCast(diagnostics.getLine()),
                            .column = @intCast(diagnostics.getColumn()),
                        };
                        _ = try json_reader.nextAlloc(entry_allocator, .alloc_always);
                        break;
                    },
                    else => {
                        return error.ExpectedKeyOrObjectEnd;
                    },
                }
            }

            depth.* -= 1;
            return .{ .object = .{
                .start_location = start,
                .end_location = end,
                .members = try members.toOwnedSlice(entry_allocator),
            } };
        },
        .array_begin => {
            // consume array begin
            _ = try json_reader.nextAlloc(entry_allocator, .alloc_always);

            var elements = try std.ArrayList(TreeNode).initCapacity(entry_allocator, 1);

            var end: Location = .{
                .line = @intCast(diagnostics.getLine()),
                .column = @intCast(diagnostics.getColumn()),
            };

            while (true) {
                const peek_obj_token = try json_reader.peekNextTokenType();

                switch (peek_obj_token) {
                    .array_end => {
                        end = .{
                            .line = @intCast(diagnostics.getLine()),
                            .column = @intCast(diagnostics.getColumn()),
                        };
                        _ = try json_reader.nextAlloc(entry_allocator, .alloc_always);
                        break;
                    },
                    else => {
                        const value = try parseValue(entry_allocator, json_reader, diagnostics, depth);
                        try elements.append(entry_allocator, value);
                    },
                }
            }

            depth.* -= 1;
            return .{ .array = .{
                .start_location = start,
                .end_location = end,
                .elements = try elements.toOwnedSlice(entry_allocator),
            } };
        },
        else => {
            return error.PeekedUnexpectedTokenType;
        },
    }
}

pub fn dumpTree(node: TreeNode, w: *std.Io.Writer, depth: usize) std.Io.Writer.Error!void {
    switch (node) {
        .object => |o| {
            try w.print("{{ @{d}:{d}\n", .{ o.start_location.line, o.start_location.column });
            for (o.members) |m| {
                try indent(w, depth + 1);
                try w.print("\"{s}\" @{d}:{d}: ", .{ m.key, m.key_location.line, m.key_location.column });
                try dumpTree(m.value, w, depth + 1);
            }
            try indent(w, depth);
            try w.print("}} @{d}:{d}\n", .{ o.end_location.line, o.end_location.column });
        },
        .array => |a| {
            try w.print("[ @{d}:{d}\n", .{ a.start_location.line, a.start_location.column });
            for (a.elements) |e| {
                try indent(w, depth + 1);
                try dumpTree(e, w, depth + 1);
            }
            try indent(w, depth);
            try w.print("] @{d}:{d}\n", .{ a.end_location.line, a.end_location.column });
        },
        .string => |s| try w.print("\"{s}\" @{d}:{d}\n", .{ s.value, s.start_location.line, s.start_location.column }),
        .number => |n| try w.print("{s} @{d}:{d}\n", .{ n.value, n.start_location.line, n.start_location.column }),
        .boolean => |b| try w.print("{} @{d}:{d}\n", .{ b.value, b.start_location.line, b.start_location.column }),
        .null => |n| try w.print("null @{d}:{d}\n", .{ n.start_location.line, n.start_location.column }),
    }
}

fn indent(w: *std.Io.Writer, depth: usize) std.Io.Writer.Error!void {
    for (0..depth) |_| try w.writeAll("  ");
}

pub fn buildJsonTree(
    entry_allocator: std.mem.Allocator,
    json_reader: *std.json.Reader,
    diagnostics: *std.json.Diagnostics,
) !TreeNode {
    var depth: usize = 0;
    return parseValue(entry_allocator, json_reader, diagnostics, &depth);
}
