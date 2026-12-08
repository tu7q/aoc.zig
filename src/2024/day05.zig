pub fn partOne(init: aoc.Init) !usize {
    return solve(init.gpa, init.src, true);
}

pub fn partTwo(init: aoc.Init) !usize {
    return solve(init.gpa, init.src, false);
}

pub fn formatResult(writer: *std.Io.Writer, result: usize) !void {
    try writer.print("{d}", .{result});
}

fn solve(gpa: Allocator, src: []const u8, ordered: bool) !usize {
    var arena_impl: std.heap.ArenaAllocator = .init(gpa);
    defer arena_impl.deinit();
    const arena = arena_impl.allocator();

    const input = try parse(arena, src);

    var list: std.ArrayList(usize) = .empty;
    defer list.deinit(gpa);

    var acc: usize = 0;

    for (input.updates) |update| {
        list.clearRetainingCapacity();
        try list.appendSlice(gpa, update);

        const sorted = list.items;
        kahnSort(input.edges, sorted);

        if (std.mem.eql(usize, update, sorted) == ordered) {
            acc += sorted[sorted.len / 2];
        }
    }

    return acc;
}

// 'page numbers' only range from 0..99
const MAX_VALUE = 99;
// Uses an adjacency matrix for graph representation.
// If there is an edge from i to j <=> matrix[i][j] == true
// Note matrix[i][...] represent incoming edges for i
//
// SIMD might be really fast for all of this stuff actually.
const Set = [MAX_VALUE + 1]bool;
const AdjMatrix = [MAX_VALUE + 1]Set;

fn removeVertex(mat: *AdjMatrix, i: usize) void {
    assert(i <= MAX_VALUE);
    @memset(&mat[i], false);
    for (0..MAX_VALUE + 1) |j| {
        mat[j][i] = false;
    }
}

fn indegreeOfZero(mat: AdjMatrix, i: usize) bool {
    assert(i <= MAX_VALUE);
    return std.mem.allEqual(bool, &mat[i], false);
}

// Take each vertex of indegree zero. That vertex is removed from the graph and inserted into the result.
// Multiple vertices could have indegree zero which result in different orderings. We assume that this is impossible.
fn kahnSort(
    const_mat: AdjMatrix,
    seq: []usize,
) void {
    var mat: AdjMatrix = const_mat;

    // Remove irrelevant vertices from the matrix.
    for (0..MAX_VALUE + 1) |i| {
        if (std.mem.containsAtLeastScalar(usize, seq, i, 1)) continue;
        removeVertex(&mat, i);
    }

    // Assume only one vertex at a time can have indegree of zero.
    var qbuf: [1]usize = undefined;
    var queue: std.ArrayList(usize) = .initBuffer(&qbuf);

    for (seq) |v| {
        if (indegreeOfZero(mat, v)) queue.appendAssumeCapacity(v);
    }

    var i: usize = 0;
    while (queue.pop()) |v1| : (i += 1) {
        seq[i] = v1;

        for (seq[i + 1 ..]) |v2| {
            if (mat[v2][v1] == false) continue; // only need to consider vertices connected to v1
            mat[v2][v1] = false; // remove from `v1` from matrix.

            if (indegreeOfZero(mat, v2)) queue.appendAssumeCapacity(v2);
        }
    }
}

const Input = struct {
    edges: AdjMatrix,
    updates: []const []const usize,
};

fn parse(arena: Allocator, src: []const u8) !Input {
    var line_it = std.mem.splitScalar(u8, src, '\n');

    var ordering = std.mem.zeroes(AdjMatrix);
    var updates: std.ArrayList([]const usize) = .empty;

    while (line_it.next()) |ws_line| {
        const line = std.mem.trim(u8, ws_line, &std.ascii.whitespace);
        if (line.len == 0) break;

        var it = std.mem.splitScalar(u8, line, '|');
        const before = try std.fmt.parseInt(usize, it.next().?, 10);
        const after = try std.fmt.parseInt(usize, it.next().?, 10);

        assert(before <= MAX_VALUE and after <= MAX_VALUE);

        ordering[after][before] = true;
    }

    while (line_it.next()) |ws_line| {
        const line = std.mem.trim(u8, ws_line, &std.ascii.whitespace);
        if (line.len == 0) break;

        var update: std.ArrayList(usize) = .empty;

        var it = std.mem.splitScalar(u8, line, ',');
        while (it.next()) |id_str| {
            const id = try std.fmt.parseInt(usize, id_str, 10);
            assert(id <= MAX_VALUE);
            try update.append(arena, id);
        }

        try updates.append(arena, try update.toOwnedSlice(arena));
    }

    return .{
        .edges = ordering,
        .updates = try updates.toOwnedSlice(arena),
    };
}

const aoc = @import("../aoc.zig");
const std = @import("std");
const Allocator = std.mem.Allocator;
const assert = std.debug.assert;

test {
    const init = aoc.testInit(
        \\47|53
        \\97|13
        \\97|61
        \\97|47
        \\75|29
        \\61|13
        \\75|53
        \\29|13
        \\97|29
        \\53|29
        \\61|53
        \\97|53
        \\61|29
        \\47|13
        \\75|47
        \\97|75
        \\47|61
        \\75|61
        \\47|29
        \\75|13
        \\53|13
        \\
        \\75,47,61,53,29
        \\97,61,53,29,13
        \\75,29,13
        \\75,97,47,61,53
        \\61,13,29
        \\97,13,75,29,47
    );
    try std.testing.expectEqual(143, partOne(init));
    try std.testing.expectEqual(123, partTwo(init));
}
