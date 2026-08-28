const std = @import("std");
const fhir_zig = @import("fhir_zig");

pub const ValidationOperationOutcome = struct {
    resourceType: []const u8 = "OperationOutcome",
    issue: []Issue,
};

pub const Issue_Details = struct {
    text: []const u8,
};

pub const Issue_Extension = struct {
    url: []const u8 = "http://hl7.org/fhir/StructureDefinition/operationoutcome-issue-context",
    valueString: []const u8,
};

pub const Issue = struct {
    severity: enum { fatal, err, warning, information },
    code: []const u8,
    details: ?Issue_Details,
    diagnostics: ?[]const u8,
    expression: ?[][]const u8,
    extension: ?[]const Issue_Extension,
};

pub const SupportedVersion = enum {
    R4,
    R5,
};
