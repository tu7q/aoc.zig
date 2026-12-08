pub fn partOne(init: aoc.Init) !usize {
    var grid: Grid = try .parse(init.gpa, init.src);
    defer grid.deinit(init.gpa);

    var acc: usize = 0;

    var base_x: isize = 0;
    while (base_x < grid.w) : (base_x += 1) {
        var base_y: isize = 0;

        while (base_y < grid.h) : (base_y += 1) {
            if (grid.get(base_x, base_y) != 'X') continue;

            loop: for (Vec2i.directions) |delta| {
                var buf: [4]u8 = undefined;
                var list: std.ArrayList(u8) = .initBuffer(&buf);

                inline for (0..buf.len) |i| {
                    const v = grid.get(base_x + delta.x * i, base_y + delta.y * i) orelse continue :loop;
                    list.appendAssumeCapacity(v);
                }

                if (std.mem.eql(u8, list.items, "XMAS")) {
                    acc += 1;
                }
            }
        }
    }

    return acc;
}

pub fn partTwo(init: aoc.Init) !usize {
    var grid: Grid = try .parse(init.gpa, init.src);
    defer grid.deinit(init.gpa);

    var acc: usize = 0;

    var base_x: isize = 0;
    while (base_x < grid.w) : (base_x += 1) {
        var base_y: isize = 0;

        while (base_y < grid.h) : (base_y += 1) {
            if (grid.get(base_x, base_y) != 'A') continue;

            const tl: Vec2i = .{ .x = base_x - 1, .y = base_y - 1 };
            const br: Vec2i = .{ .x = base_x + 1, .y = base_y + 1 };
            const tr: Vec2i = .{ .x = base_x + 1, .y = base_y - 1 };
            const bl: Vec2i = .{ .x = base_x - 1, .y = base_y + 1 };

            const diag_tl_br = switch (grid.getVec(tl) orelse continue) {
                'M' => grid.getVec(br) == 'S',
                'S' => grid.getVec(br) == 'M',
                else => continue,
            };

            const diag_tr_bl = switch (grid.getVec(tr) orelse continue) {
                'M' => grid.getVec(bl) == 'S',
                'S' => grid.getVec(bl) == 'M',
                else => continue,
            };

            if (diag_tl_br and diag_tr_bl) acc += 1;
        }
    }

    return acc;
}

pub fn formatResult(writer: *std.Io.Writer, result: usize) !void {
    try writer.print("{d}", .{result});
}

const Vec2i = struct {
    x: isize,
    y: isize,

    const directions: []const Vec2i = &.{
        .{ .x = -1, .y = -1 },
        .{ .x = -1, .y = 0 },
        .{ .x = -1, .y = 1 },
        .{ .x = 0, .y = -1 },
        .{ .x = 0, .y = 1 },
        .{ .x = 1, .y = -1 },
        .{ .x = 1, .y = 0 },
        .{ .x = 1, .y = 1 },
    };
};

const Grid = struct {
    cells: []const []const u8,
    w: usize,
    h: usize,

    pub fn deinit(self: *Grid, gpa: Allocator) void {
        gpa.free(self.cells);
        self.* = undefined;
    }

    pub fn parse(gpa: Allocator, src: []const u8) !Grid {
        var grid: std.ArrayList([]const u8) = .empty;
        defer grid.deinit(gpa);

        var w: ?usize = null;
        var h: usize = 0;

        var line_it = std.mem.splitScalar(u8, src, '\n');
        while (line_it.next()) |ws_line| {
            const line = std.mem.trim(u8, ws_line, &std.ascii.whitespace);
            if (line.len == 0) break;

            if (w == null) w = line.len;
            assert(line.len == w);
            h += 1;

            try grid.append(gpa, line);
        }

        return .{
            .cells = try grid.toOwnedSlice(gpa),
            .w = w.?,
            .h = h,
        };
    }

    pub fn getVec(grid: Grid, vec: Vec2i) ?u8 {
        return grid.get(vec.x, vec.y);
    }

    pub fn get(grid: Grid, x: isize, y: isize) ?u8 {
        if (x < 0 or x >= grid.w or y < 0 or y >= grid.h) return null;
        return grid.cells[@intCast(y)][@intCast(x)];
    }
};

const aoc = @import("../aoc.zig");
const std = @import("std");
const Allocator = std.mem.Allocator;
const assert = std.debug.assert;

test {
    const init = aoc.testInit(
        \\MMMSXXMASM
        \\MSAMXMSMSA
        \\AMXSXMAAMM
        \\MSAMASMSMX
        \\XMASAMXAMM
        \\XXAMMXXAMA
        \\SMSMSASXSS
        \\SAXAMASAAA
        \\MAMMMXMMMM
        \\MXMXAXMASX
    );
    try std.testing.expectEqual(18, partOne(init));
    try std.testing.expectEqual(9, partTwo(init));
}
