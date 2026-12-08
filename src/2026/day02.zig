pub fn partOne(init: aoc.Init) !usize {
    const program = Color.sliceFromSrc(init.src);

    var acc: usize = 0;
    for (program) |instruction| {
        acc += step(acc % pattern.len, instruction);
    }

    return acc;
}

pub fn partTwo(init: aoc.Init) !usize {
    const program = Color.sliceFromSrc(init.src);

    var counter: Counter = .initFill(0);
    for (program) |inst| {
        counter.getPtr(inst).* += 1;
    }

    var acc: usize = 0;

    for (0..program.len) |_| {
        var it = counter.iterator();

        const ip: usize = acc % pattern.len;

        var best_step: usize = 0;
        var best_inst: Color = undefined;

        while (it.next()) |entry| {
            if (entry.value.* == 0) continue;

            const step_size = step(ip, entry.key);

            if (step_size > best_step) {
                best_step = step_size;
                best_inst = entry.key;
            }
        }

        counter.getPtr(best_inst).* -= 1;
        acc += best_step;
    }

    return acc;
}

pub fn formatResult(writer: *std.Io.Writer, result: usize) !void {
    try writer.print("{d}", .{result});
}

const pattern = Color.sliceFromSrc("roygbv");

const Color = enum(u8) {
    r = 'r',
    o = 'o',
    y = 'y',
    g = 'g',
    b = 'b',
    v = 'v',

    fn sliceFromSrc(src_ws: []const u8) []const Color {
        const src = std.mem.trim(u8, src_ws, &std.ascii.whitespace);
        for (src) |byte| assert(std.enums.fromInt(Color, byte) != null);
        return @ptrCast(src);
    }
};

fn step(ip: usize, instruction: Color) usize {
    assert(ip < pattern.len);

    if (std.mem.findScalar(Color, pattern[ip + 1 ..], instruction)) |i| {
        return 1 + i;
    } else {
        return 1 + pattern[ip + 1 ..].len + std.mem.findScalar(Color, pattern[0 .. ip + 1], instruction).?;
    }
}

const Counter = std.EnumArray(Color, usize);

const aoc = @import("../aoc.zig");
const std = @import("std");
const Allocator = std.mem.Allocator;
const assert = std.debug.assert;

test "part one" {
    {
        const init = aoc.testInit(
            \\obbvb
        );
        try std.testing.expectEqual(16, partOne(init));
    }
    {
        const init = aoc.testInit(
            \\roygbv
        );
        try std.testing.expectEqual(11, partOne(init));
    }
    {
        const init = aoc.testInit(
            \\vbgyor
        );
        try std.testing.expectEqual(30, partOne(init));
    }
    {
        const init = aoc.testInit(
            \\vvvvvv
        );
        try std.testing.expectEqual(35, partOne(init));
    }
}

test "part two" {
    {
        const init = aoc.testInit(
            \\rybryb
        );
        try std.testing.expectEqual(32, partTwo(init));
    }
    {
        const init = aoc.testInit(
            \\vrvbvg
        );
        try std.testing.expectEqual(33, partTwo(init));
    }
    {
        const init = aoc.testInit(
            \\groovyyoyo
        );
        try std.testing.expectEqual(55, partTwo(init));
    }
    {
        const init = aoc.testInit(
            \\roygbvroygbvroygbv
        );
        try std.testing.expectEqual(103, partTwo(init));
    }
}
