const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const mod = b.addModule("fhir_zig", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
    });

    const validator_mod = b.addModule("fhir_zig_validator", .{
        .root_source_file = b.path("src/validator/root.zig"),
        .target = target,
        .imports = &.{
            .{ .name = "fhir_zig", .module = mod },
        },
    });

    const exe = b.addExecutable(.{
        .name = "fhir_zig",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "fhir_zig", .module = mod },
                .{ .name = "fhir_zig_validator", .module = validator_mod },
            },
        }),
    });

    const zig_validate_exe = b.addExecutable(.{
        .name = "zig_validate",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/validator/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "fhir_zig", .module = mod },
                .{ .name = "fhir_zig_validator", .module = validator_mod },
            },
        }),
    });

    const zig_validate_test_exe = b.addExecutable(.{
        .name = "zig_validate_test",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/validator-test/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "fhir_zig", .module = mod },
                .{ .name = "fhir_zig_validator", .module = validator_mod },
            },
        }),
    });

    b.installArtifact(exe);
    b.installArtifact(zig_validate_exe);
    b.installArtifact(zig_validate_test_exe);

    const run_step = b.step("run", "Run the app");
    const run_validate_cli = b.step("validate", "run validate");
    const run_validate_test_cli = b.step("validate-test", "run validate test");

    const run_cmd = b.addRunArtifact(exe);
    const run_cmd_validate_cli = b.addRunArtifact(zig_validate_exe);
    const run_cmd_validate_test_cli = b.addRunArtifact(zig_validate_test_exe);

    run_step.dependOn(&run_cmd.step);
    run_validate_cli.dependOn(&run_cmd_validate_cli.step);
    run_validate_test_cli.dependOn(&run_cmd_validate_test_cli.step);

    run_cmd.step.dependOn(b.getInstallStep());
    run_cmd_validate_cli.step.dependOn(b.getInstallStep());
    run_cmd_validate_test_cli.step.dependOn(b.getInstallStep());

    if (@hasDecl(@TypeOf(run_cmd.*), "addPassthruArgs")) {
        // zig 0.17.0
        run_cmd.addPassthruArgs();
        run_cmd_validate_cli.addPassthruArgs();
        run_cmd_validate_test_cli.addPassthruArgs();
    } else {
        // zig 0.16.0
        if (b.args) |args| {
            run_cmd.addArgs(args);
            run_cmd_validate_test_cli.addArgs(args);
        }
    }

    const mod_tests = b.addTest(.{
        .root_module = mod,
    });

    const run_mod_tests = b.addRunArtifact(mod_tests);

    const validator_tests = b.addTest(.{ .root_module = validator_mod });
    const run_validator_tests = b.addRunArtifact(validator_tests);

    const exe_tests = b.addTest(.{
        .root_module = exe.root_module,
    });

    const run_exe_tests = b.addRunArtifact(exe_tests);

    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&run_mod_tests.step);
    test_step.dependOn(&run_validator_tests.step);
    test_step.dependOn(&run_exe_tests.step);

    const zprof_dep = b.dependency("zprof", .{
        .target = target,
        .optimize = optimize,
    });

    exe.root_module.addImport("zprof", zprof_dep.module("zprof"));
}
