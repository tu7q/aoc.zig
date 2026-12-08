//! Main runner for Advent of Code
//! Responsible for determining which solution needs to run,
//! and fetching inputs from a local cache or the website.

pub fn main(init: std.process.Init) !void {
    const params = comptime clap.parseParamsComptime(
        \\-h, --help Display this help and quit
        \\-s, --src <str> Custom input source location
        \\-1 Enable part one
        \\-2 Enable part two
        \\<date>
    );

    const parsers = comptime .{
        .str = clap.parsers.string,
        .usize = clap.parsers.int(usize, 0),
        .date = Date.parse,
    };

    var diag = clap.Diagnostic{};
    var res = clap.parse(clap.Help, &params, parsers, init.minimal.args, .{
        .diagnostic = &diag,
        .allocator = init.gpa,
    }) catch |err| {
        try diag.reportToFile(init.io, .stderr(), err);
        return err;
    };
    defer res.deinit();

    if (res.args.help != 0) {
        return clap.helpToFile(init.io, .stderr(), clap.Help, &params, .{});
    }

    const requested_date = res.positionals[0] orelse return;

    const solution = for (solutions.all) |solution| {
        if (Date.eql(solution.date, requested_date)) break solution;
    } else return std.log.err("solution for problem {f} does not exist", .{requested_date});

    if (res.args.src) |filename| {
        std.debug.print("{s}\n", .{filename});
    }

    const input =
        if (res.args.src) |path|
            allocReadFilePath(init.io, init.gpa, path) catch |err|
                return std.log.err("Failed to read file: '{s}', {any}", .{ path, err })
        else
            fetchCacheInput(init.io, init.gpa, init.environ_map, requested_date) catch |err|
                return std.log.err("Failed to fetch input: {any}", .{err});
    defer init.gpa.free(input);

    const parts: struct { bool, bool } = blk: {
        var parts: struct { bool, bool } = .{ false, false };
        if (res.args.@"1" != 0)
            parts[0] = true;
        if (res.args.@"2" != 0)
            parts[1] = true;
        if (!parts.@"0" and !parts.@"1")
            parts = .{ true, true };
        break :blk parts;
    };

    var allocating: std.Io.Writer.Allocating = .init(init.gpa);
    defer allocating.deinit();
    const writer = &allocating.writer;

    if (parts.@"0") {
        try writer.writeAll("part one result: ");
        try solution.partOne(writer, init.gpa, input);
        try writer.writeAll("\n");
    }

    if (parts.@"1") {
        try writer.writeAll("part two result: ");
        try solution.partTwo(writer, init.gpa, input);
        try writer.writeAll("\n");
    }

    var stdout = std.Io.File.stdout().writer(init.io, &.{});
    try stdout.interface.writeAll(allocating.written());
}

fn allocReadFilePath(io: std.Io, gpa: Allocator, path: []const u8) ![:0]const u8 {
    return std.Io.Dir.cwd().readFileAllocOptions(io, path, gpa, .unlimited, .of(u8), 0);
}

fn writeFilePath(io: std.Io, path: []const u8, bytes: []const u8) !void {
    const cwd = std.Io.Dir.cwd();

    if (std.fs.path.dirname(path)) |dir_path| {
        cwd.createDirPath(io, dir_path) catch {};
    }

    const file = try cwd.createFile(io, path, .{ .exclusive = true });
    try file.writeStreamingAll(io, bytes);
}

pub fn fetchCacheInput(io: std.Io, gpa: Allocator, env: *const std.process.Environ.Map, date: Date) ![:0]const u8 {
    const filepath = try std.fmt.allocPrint(
        gpa,
        "input/{d}/day{d:02}.txt",
        .{ date.year, date.day },
    );
    defer gpa.free(filepath);

    if (allocReadFilePath(io, gpa, filepath)) |cached|
        return cached
    else |_| {}

    // Get the session token.
    const aoc_session_token = env.get("AOC_SESSION_TOKEN") orelse return error.NoSessionToken;

    const input = try fetchAocInput(io, gpa, date, aoc_session_token);

    // Attempt to cache the input
    writeFilePath(io, filepath, input) catch {};

    return input;
}

pub fn fetchAocInput(io: std.Io, gpa: Allocator, date: Date, aoc_session_token: []const u8) ![:0]const u8 {
    var http_client: std.http.Client = .{ .io = io, .allocator = gpa };
    defer http_client.deinit();

    var response: std.Io.Writer.Allocating = .init(gpa);
    errdefer response.deinit();

    const url = try std.fmt.allocPrint(
        gpa,
        "https://adventofcode.com/{d}/day/{d}/input",
        .{ date.year, date.day },
    );
    defer gpa.free(url);

    const cookie = try std.fmt.allocPrint(gpa, "session={s}", .{aoc_session_token});
    defer gpa.free(cookie);

    const res = try http_client.fetch(.{
        .location = .{ .url = url },
        .method = .GET,
        .extra_headers = &.{.{
            .name = "Cookie",
            .value = cookie,
        }},
        .response_writer = &response.writer,
    });

    if (res.status != .ok) return error.FetchFailed;

    return try response.toOwnedSliceSentinel(0);
}

const solutions = @import("solutions.zig");
const Date = @import("Date.zig");
const clap = @import("clap");
const std = @import("std");
const fs = std.fs;
const Allocator = std.mem.Allocator;
const aoc = @import("aoc");

test {
    std.testing.refAllDecls(@This());
}
