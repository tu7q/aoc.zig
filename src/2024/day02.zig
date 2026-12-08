pub fn partOne(init: aoc.Init) !usize {
    var arena: std.heap.ArenaAllocator = .init(init.gpa);
    defer arena.deinit();

    const reports = try parseReports(arena.allocator(), init.src);

    var acc: usize = 0;
    for (reports) |report| {
        if (isSafe(report)) acc += 1;
    }

    return acc;
}

pub fn partTwo(init: aoc.Init) !usize {
    var arena: std.heap.ArenaAllocator = .init(init.gpa);
    defer arena.deinit();

    const reports = try parseReports(arena.allocator(), init.src);

    var acc: usize = 0;
    for (reports) |report| {
        if (isSafe(report)) {
            acc += 1;
            continue;
        }

        // NOTE: evil const cast. But we do restore the report to its original state anyway.
        var report_list: std.ArrayList(usize) = .fromOwnedSlice(@constCast(report));

        for (0..report.len) |i| {
            const value = report_list.orderedRemove(i);
            defer report_list.insertAssumeCapacity(i, value);

            if (isSafe(report_list.items)) {
                acc += 1;
                break;
            }
        }
    }

    return acc;
}

pub fn formatResult(writer: *std.Io.Writer, result: usize) !void {
    try writer.print("{d}", .{result});
}

fn isSafe(report: []const usize) bool {
    const is_asc = report[1] > report[0];

    var it = std.mem.window(usize, report, 2, 1);
    while (it.next()) |pair| {
        const difference = if (pair[0] > pair[1]) pair[0] - pair[1] else pair[1] - pair[0];

        switch (is_asc) {
            true => if (pair[0] > pair[1]) return false,
            false => if (pair[1] > pair[0]) return false,
        }

        if (difference == 0 or difference > 3) return false;
    }

    return true;
}

fn parseReports(gpa: Allocator, src: []const u8) ![]const []const usize {
    var reports: std.ArrayList([]usize) = .empty;
    defer reports.deinit(gpa);

    var line_it = std.mem.splitScalar(u8, src, '\n');
    while (line_it.next()) |ws_line| {
        const line = std.mem.trim(u8, ws_line, &std.ascii.whitespace);
        if (line.len == 0) continue;

        var levels: std.ArrayList(usize) = .empty;
        defer levels.deinit(gpa);

        var it = std.mem.splitScalar(u8, line, ' ');
        while (it.next()) |level_str| {
            const level = try std.fmt.parseInt(usize, level_str, 10);
            try levels.append(gpa, level);
        }

        try reports.append(gpa, try levels.toOwnedSlice(gpa));
    }

    return reports.toOwnedSlice(gpa);
}

const aoc = @import("../aoc.zig");
const std = @import("std");
const Allocator = std.mem.Allocator;

test {
    const init = aoc.testInit(
        \\7 6 4 2 1
        \\1 2 7 8 9
        \\9 7 6 2 1
        \\1 3 2 4 5
        \\8 6 4 4 1
        \\1 3 6 7 9
    );
    try std.testing.expectEqual(2, partOne(init));
    try std.testing.expectEqual(4, partTwo(init));
}
