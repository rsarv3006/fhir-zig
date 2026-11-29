const std = @import("std");
const models = @import("models.zig");
const validator = @import("fhir_zig_validator");

pub fn isValidModule(test_case: models.TestCase) bool {
    if (test_case.module) |module| {
        if (std.mem.eql(u8, module, "tx")) {
            return true;
        }
    }
    return false;
}

pub fn hasJavaOutput(test_case: models.TestCase) bool {
    if (test_case.java) |_| {
        return true;
    }
    return false;
}

pub fn isInputFileJson(test_case: models.TestCase) bool {
    return std.mem.endsWith(u8, test_case.file, ".json");
}

pub fn versionToString(version: validator.models.SupportedVersion) []const u8 {
    if (version == .R4) {
        return "R4";
    }

    return "R5";
}

pub fn parseTestCaseVersion(test_case: models.TestCase) validator.models.SupportedVersion {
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

pub fn getManifestResultPath(arena: std.mem.Allocator, test_case: models.TestCase) ![]const u8 {
    if (test_case.java) |java| {
        const java_string = switch (java) {
            .string => |s| s,
            else => return error.JavaIsObj,
        };
        return try std.fmt.allocPrint(arena, "output/fhir-test-cases/validator/outcomes/{s}", .{java_string});
    }
    unreachable;
}
