const std = @import("std");

pub const JavaResultRules = struct {
    errorCount: usize,
    warningCount: ?usize = null,
    infoCount: ?usize = null,
    output: ?[]const []const u8 = null,
};

pub const JavaResult = struct {
    rules: JavaResultRules,
};

pub const TestCase = struct {
    name: []const u8,
    file: []const u8,
    version: ?[]const u8 = null,
    module: ?[]const u8 = null,
    java: ?std.json.Value = null, // []const u8 OR JavaResult
};

pub const Manifest = struct {
    @"test-cases": []TestCase,
};
