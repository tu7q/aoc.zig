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

        // accumulates only the originallly orderered or unordered updates.
        if (std.mem.eql(usize, update, sorted) == ordered) {
            acc += sorted[sorted.len / 2];
        }
    }

    return acc;
}

/// The largest page number.
const MAX_VALUE = 99;
const Set = [MAX_VALUE + 1]bool;
/// An adjacency matrix is used to represent the graph.
/// An edge from i to j => matrix[i][j] == true
/// So all the incoming edges of vertex i are in matrix[i]
const AdjMatrix = [MAX_VALUE + 1]Set;

/// Removes a vertex from the matrix by deleting all of its edges.
fn removeVertex(mat: *AdjMatrix, i: usize) void {
    assert(i <= MAX_VALUE);
    @memset(&mat[i], false);
    for (0..MAX_VALUE + 1) |j| {
        mat[j][i] = false;
    }
}

/// Finds the indegree of a vertex.
fn indegreeOfZero(mat: AdjMatrix, i: usize) bool {
    assert(i <= MAX_VALUE);
    return std.mem.allEqual(bool, &mat[i], false);
}

/// First we remove the edges which do not connect to vertcies in the sequence.
/// Then there must be a page number with nothing in front of it, an indegree of zero.
/// (There could actually be multiple, meaning multiple correct orders.
///  But we assume that this is impossible.)
/// The vertex has its edges removed and it is inserted into the result.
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

    for (0..seq.len) |i| {
        const v1 = queue.pop().?;
        seq[i] = v1;

        // Could also loop through values of `seq` but its clobbered by the above
        // which makes the logic a bit messy.
        for (0..MAX_VALUE + 1) |v2| {
            if (mat[v2][v1] == false) continue;
            mat[v2][v1] = false;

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

    var ordering: AdjMatrix = @splat(@splat(false));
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
