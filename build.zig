const std = @import("std");

const Build = std.Build;
const Step = Build.Step;

pub fn build(b: *Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const clap = b.dependency("clap", .{});

    const template_exe = b.addExecutable(.{
        .name = "template",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/template.zig"),
            .optimize = .debug,
            .target = target,
            .imports = &.{
                .{ .name = "clap", .module = clap.module("clap") },
            },
        }),
    });

    const template_cmd = b.addRunArtifact(template_exe);
    template_cmd.addPassthruArgs();

    const template_step = b.step("template", "create a template");
    template_step.dependOn(&template_cmd.step);

    const emit_solutions_exe = b.addExecutable(.{
        .name = "emit_solutions",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/emit_solutions.zig"),
            .target = target,
            .optimize = .debug,
            .imports = &.{
                .{ .name = "clap", .module = clap.module("clap") },
            },
        }),
    });

    const run_emit_solutions = b.addRunArtifact(emit_solutions_exe);
    run_emit_solutions.addFileArg(b.path("src/solutions.zig"));

    const emit_step = b.step("emit", "emit solutions file");
    emit_step.dependOn(&run_emit_solutions.step);

    const exe_mod =
        b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "clap", .module = clap.module("clap") },
            },
        });

    const runner_exe = b.addExecutable(.{
        .name = "aoc_runner",
        .root_module = exe_mod,
    });
    runner_exe.step.dependOn(&run_emit_solutions.step);

    const run_runner_exe = b.step("run", "run the aoc runner");
    const run_runner_cmd = b.addRunArtifact(runner_exe);
    run_runner_cmd.addPassthruArgs();
    run_runner_exe.dependOn(&run_runner_cmd.step);

    const test_exe = b.addTest(.{
        .root_module = exe_mod,
    });
    const run_test_cmd = b.addRunArtifact(test_exe);
    run_test_cmd.addPassthruArgs();

    const test_step = b.step("test", "run all tests");
    test_step.dependOn(&run_test_cmd.step);
}
