pub fn partOne(init: aoc.Init) !usize {
    var grid: Grid = try .parse(init.gpa, init.src);
    defer grid.deinit(init.gpa);

    return solve(init.gpa, grid, false);
}

pub fn partTwo(init: aoc.Init) !usize {
    var grid: Grid = try .parse(init.gpa, init.src);
    defer grid.deinit(init.gpa);

    return solve(init.gpa, grid, true);
}

pub fn formatResult(writer: *std.Io.Writer, result: usize) !void {
    try writer.print("{d}", .{result});
}

fn solve(gpa: Allocator, grid: Grid, allow_rotated: bool) !usize {
    const edges = try grid.getEdges(gpa);
    defer gpa.free(edges);

    var acc: usize = 0;

    for (edges) |edge| {
        const p1 = edge.a;
        const p2 = edge.b;

        const dx = p2.x - p1.x;
        const dy = p2.y - p1.y;

        if (!allow_rotated) if (dx != 0 and dy != 0) continue;

        const delta: Vec2(isize) = .{ .x = dy, .y = -dx };

        const p3: Vec2(isize) = .{ .x = p1.x + delta.x, .y = p1.y + delta.y };
        const p4: Vec2(isize) = .{ .x = p2.x + delta.x, .y = p2.y + delta.y };

        if (grid.isTree(p3) and grid.isTree(p4)) acc += 1;
    }

    return acc / 2;
}

const Grid = struct {
    trees: std.AutoArrayHashMapUnmanaged(Vec2(isize), void),

    pub fn deinit(grid: *Grid, gpa: Allocator) void {
        grid.trees.deinit(gpa);
        grid.* = undefined;
    }

    pub fn parse(gpa: Allocator, src: []const u8) !Grid {
        var trees: std.AutoArrayHashMapUnmanaged(Vec2(isize), void) = .empty;
        errdefer trees.deinit(gpa);

        var w: ?usize = null;
        var h: usize = 0;

        var line_it = std.mem.splitScalar(u8, src, '\n');
        while (line_it.next()) |ws_line| {
            const line = std.mem.trim(u8, ws_line, &std.ascii.whitespace);
            if (line.len == 0) break;

            if (w == null) w = line.len;
            assert(w.? == line.len);
            h += 1;

            for (line, 0..) |char, i| switch (char) {
                '#' => try trees.putNoClobber(gpa, .{ .x = @intCast(i), .y = @intCast(h) }, {}),
                '.' => {},
                else => @panic("unexpected"),
            };
        }

        assert(w.? == h);

        return .{ .trees = trees };
    }

    pub fn getEdges(grid: Grid, gpa: Allocator) ![]const Edge {
        const points = grid.trees.keys();

        var edges: std.ArrayList(Edge) = .empty;
        try edges.ensureTotalCapacityPrecise(gpa, (points.len * (points.len - 1) / 2));

        for (0..points.len) |i| {
            for (i..points.len) |j| {
                if (i == j) continue;

                edges.appendAssumeCapacity(.{ .a = points[i], .b = points[j] });
            }
        }

        return edges.items;
    }

    pub fn isTree(grid: Grid, p: Vec2(isize)) bool {
        return grid.trees.get(p) != null;
    }
};

const Edge = struct {
    a: Vec2(isize),
    b: Vec2(isize),
};

fn Vec2(T: type) type {
    return struct {
        x: T,
        y: T,
    };
}

const aoc = @import("../aoc.zig");
const std = @import("std");
const Allocator = std.mem.Allocator;
const assert = std.debug.assert;

test "part one" {
    {
        const init = aoc.testInit(
            \\#...#
            \\.....
            \\.....
            \\.....
            \\#...#
        );
        try std.testing.expectEqual(1, partOne(init));
    }
    {
        const init = aoc.testInit(
            \\.#..#
            \\.....
            \\.....
            \\.#..#
            \\.....
        );
        try std.testing.expectEqual(1, partOne(init));
    }
    {
        const init = aoc.testInit(
            \\.....
            \\.....
            \\.##..
            \\.##..
            \\.....
        );
        try std.testing.expectEqual(1, partOne(init));
    }
    {
        const init = aoc.testInit(
            \\#.###
            \\.##.#
            \\##.##
            \\.#.#.
            \\.##.#
        );
        try std.testing.expectEqual(1, partOne(init));
    }
    {
        const init = aoc.testInit(
            \\#..#
            \\.##.
            \\.##.
            \\#..#
        );
        try std.testing.expectEqual(2, partOne(init));
    }
    {
        const init = aoc.testInit(
            \\#...#
            \\.....
            \\..#.#
            \\.....
            \\#.#.#
        );
        try std.testing.expectEqual(2, partOne(init));
    }
    {
        const init = aoc.testInit(
            \\#...#..
            \\.......
            \\..#...#
            \\.......
            \\#...#..
            \\.......
            \\..#...#
        );
        try std.testing.expectEqual(2, partOne(init));
    }
    {
        const init = aoc.testInit(
            \\.##..
            \\.##.#
            \\.....
            \\#.##.
            \\..##.
        );
        try std.testing.expectEqual(2, partOne(init));
    }
    {
        const init = aoc.testInit(
            \\#.#.#
            \\.....
            \\#.#.#
            \\.....
            \\#.#.#
        );
        try std.testing.expectEqual(5, partOne(init));
    }
    {
        const init = aoc.testInit(
            \\#####
            \\#####
            \\#####
            \\#####
            \\#####
        );
        try std.testing.expectEqual(30, partOne(init));
    }
}

test "part two" {
    {
        const init = aoc.testInit(
            \\#...#
            \\.....
            \\.....
            \\.....
            \\#...#
        );
        try std.testing.expectEqual(1, partTwo(init));
    }
    {
        const init = aoc.testInit(
            \\.#...
            \\....#
            \\.....
            \\#....
            \\...#.
        );
        try std.testing.expectEqual(1, partTwo(init));
    }
    {
        const init = aoc.testInit(
            \\..#..
            \\.....
            \\#...#
            \\.....
            \\..#..
        );
        try std.testing.expectEqual(1, partTwo(init));
    }
    {
        const init = aoc.testInit(
            \\....#..
            \\.......
            \\#......
            \\.......
            \\......#
            \\.......
            \\..#....
        );
        try std.testing.expectEqual(1, partTwo(init));
    }
    {
        const init = aoc.testInit(
            \\#..#..#
            \\.......
            \\.......
            \\#..#..#
            \\.......
            \\.......
            \\#..#..#
        );
        try std.testing.expectEqual(6, partTwo(init));
    }
    {
        const init = aoc.testInit(
            \\..#....
            \\....#..
            \\.#....#
            \\...#...
            \\#....#.
            \\..#....
            \\....#..
        );
        try std.testing.expectEqual(6, partTwo(init));
    }
    {
        const init = aoc.testInit(
            \\#.###
            \\.##.#
            \\##.##
            \\.#.#.
            \\.##.#
        );
        try std.testing.expectEqual(5, partTwo(init));
    }
    {
        const init = aoc.testInit(
            \\#######
            \\#######
            \\#######
            \\#######
            \\#######
            \\#######
            \\#######
        );
        try std.testing.expectEqual(196, partTwo(init));
    }
}
