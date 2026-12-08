pub fn partOne(init: aoc.Init) !usize {
    const ids = try parseIds(init.gpa, init.src);
    defer init.gpa.free(ids);

    return solve(init.gpa, ids, .max);
}

pub fn partTwo(init: aoc.Init) !usize {
    const ids = try parseIds(init.gpa, init.src);
    defer init.gpa.free(ids);

    return solve(init.gpa, ids, .min);
}

pub fn formatResult(writer: *std.Io.Writer, result: usize) !void {
    try writer.print("{d}", .{result});
}

fn parseIds(gpa: Allocator, src: []const u8) ![]usize {
    var ids: std.ArrayList(usize) = .empty;
    defer ids.deinit(gpa);

    var it = std.mem.splitScalar(u8, src, '\n');
    while (it.next()) |ws_line| {
        const line = std.mem.trim(u8, ws_line, &std.ascii.whitespace);
        if (line.len == 0) break;

        const id = try std.fmt.parseInt(usize, line, 10);
        try ids.append(gpa, id);
    }

    return ids.toOwnedSlice(gpa);
}

const Counter = std.AutoArrayHashMapUnmanaged(usize, usize);

fn cmpMax(ctx: Counter, a: usize, b: usize) std.math.Order {
    return std.math.order(ctx.get(a).?, ctx.get(b).?);
}

fn cmpMin(ctx: Counter, a: usize, b: usize) std.math.Order {
    return std.math.order(ctx.get(b).?, ctx.get(a).?);
}

const Opt = enum { min, max };

fn solve(gpa: Allocator, ids: []const usize, comptime opt: Opt) !usize {
    var counter: Counter = .empty;
    defer counter.deinit(gpa);

    for (ids) |id| {
        const entry = try counter.getOrPutValue(gpa, id, 0);
        entry.value_ptr.* += 1;
    }

    const cmpFn = if (opt == .max) cmpMax else cmpMin;

    var heap: std.PriorityQueue(usize, Counter, cmpFn) = .initContext(counter);
    defer heap.deinit(gpa);
    try heap.ensureTotalCapacity(gpa, 3);

    for (counter.keys()) |id| {
        if (heap.items.len < 3) {
            heap.push(gpa, id) catch unreachable;
        } else if (cmpFn(counter, id, heap.peek().?) == .gt) {
            _ = heap.pop();
            heap.push(gpa, id) catch unreachable;
        }
    }

    var acc: usize = 1;
    for (heap.items) |id| {
        acc *= id;
    }

    return acc;
}

const aoc = @import("../aoc.zig");
const std = @import("std");
const Allocator = std.mem.Allocator;

test {
    const init = aoc.testInit(
        \\57
        \\57
        \\55
        \\57
        \\76
        \\78
        \\57
        \\45
        \\43
        \\78
        \\43
        \\76
        \\43
        \\78
        \\57
        \\45
        \\57
        \\76
        \\43
        \\43
        \\76
    );
    try std.testing.expectEqual(186276, partOne(init));
    try std.testing.expectEqual(193050, partTwo(init));
}
