const std = @import("std");
const fhir_zig = @import("fhir_zig");

pub const ValidationOperationOutcome = struct {
    resourceType: []const u8 = "OperationOutcome",
    issue: ?[]Issue = null,
};

pub const IssueDetails = struct {
    text: []const u8,
};

pub const IssueExtension = struct {
    url: []const u8 = "http://hl7.org/fhir/StructureDefinition/operationoutcome-issue-context",
    valueString: ?[]const u8 = null,
    valueUrl: ?[]const u8 = null,
};

const IssueSeverity = enum { fatal, @"error", warning, information };

pub const Issue = struct {
    severity: IssueSeverity,
    code: []const u8,
    details: ?IssueDetails = null,
    diagnostics: ?[]const u8 = null,
    expression: ?[]const []const u8 = null,
    extension: ?[]const IssueExtension = null,

    pub fn write(self: Issue, writer: *std.Io.Writer) !void {
        try writer.print("{s} @ {s}", .{
            @tagName(self.severity),
            if (self.expression) |e| e[0] else "?",
        });
        if (self.diagnostics) |d| try writer.print(" {s}", .{d});
        if (self.details) |d| try writer.print(": {s}", .{d.text});
        try writer.print("\n", .{});
    }

    pub fn stringify(self: Issue, writer: *std.Io.Writer) !void {
        try std.json.Stringify.value(self, .{
            .emit_null_optional_fields = false,
        }, writer);
    }
};

pub const SupportedVersion = enum {
    R4,
    R5,
};
