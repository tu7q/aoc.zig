pub fn partOne(init: aoc.Init) !usize {
    var ids: Ids = try .parse(init.gpa, init.src);
    defer ids.deinit(init.gpa);

    const MinHeap = std.PriorityQueue(usize, void, lessThan);

    var lhs_queue: MinHeap = .empty;
    defer lhs_queue.deinit(init.gpa);
    try lhs_queue.pushSlice(init.gpa, ids.lhs);

    var rhs_queue: MinHeap = .empty;
    defer rhs_queue.deinit(init.gpa);
    try rhs_queue.pushSlice(init.gpa, ids.rhs);

    var acc: usize = 0;
    while (true) {
        const lhs = lhs_queue.pop() orelse break;
        const rhs = rhs_queue.pop().?;

        acc += if (lhs > rhs) lhs - rhs else rhs - lhs;
    }

    return acc;
}

pub fn partTwo(init: aoc.Init) !usize {
    var ids: Ids = try .parse(init.gpa, init.src);
    defer ids.deinit(init.gpa);

    var counter: std.AutoArrayHashMapUnmanaged(usize, usize) = .empty;
    defer counter.deinit(init.gpa);

    for (ids.rhs) |id| {
        const entry = try counter.getOrPutValue(init.gpa, id, 0);
        entry.value_ptr.* += 1;
    }

    var acc: usize = 0;
    for (ids.lhs) |id| {
        acc += id * (counter.get(id) orelse 0);
    }

    return acc;
}

pub fn formatResult(writer: *std.Io.Writer, result: usize) !void {
    try writer.print("{d}", .{result});
}

fn lessThan(_: void, a: usize, b: usize) std.math.Order {
    return std.math.order(a, b);
}

const Ids = struct {
    lhs: []const usize,
    rhs: []const usize,

    pub fn deinit(ids: *Ids, gpa: Allocator) void {
        gpa.free(ids.lhs);
        gpa.free(ids.rhs);
        ids.* = undefined;
    }

    pub fn parse(gpa: Allocator, src: []const u8) !Ids {
        var lhs: std.ArrayList(usize) = .empty;
        var rhs: std.ArrayList(usize) = .empty;
        defer lhs.deinit(gpa);
        defer rhs.deinit(gpa);

        var line_it = std.mem.splitScalar(u8, src, '\n');
        while (line_it.next()) |ws_line| {
            const line = std.mem.trim(u8, ws_line, &std.ascii.whitespace);
            if (line.len == 0) continue;

            var it = std.mem.splitSequence(u8, line, "   ");
            try lhs.append(gpa, try std.fmt.parseInt(usize, it.next().?, 10));
            try rhs.append(gpa, try std.fmt.parseInt(usize, it.next().?, 10));
        }

        return .{
            .lhs = try lhs.toOwnedSlice(gpa),
            .rhs = try rhs.toOwnedSlice(gpa),
        };
    }
};

const aoc = @import("../aoc.zig");
const std = @import("std");
const Allocator = std.mem.Allocator;

test {
    const init = aoc.testInit(
        \\3   4
        \\4   3
        \\2   5
        \\1   3
        \\3   9
        \\3   3
    );
    try std.testing.expectEqual(11, partOne(init));
    try std.testing.expectEqual(31, partTwo(init));
}
