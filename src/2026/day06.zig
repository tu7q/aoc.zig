//! Unwrapping the lights algorithm looks pretty messy. Not sure if I like its implementation
//! Computing the transformation is also very terrible. Probably want a base library for math.

pub fn partOne(init: aoc.Init) !usize {
    var graph = try parseGraph(init.gpa, init.src);
    defer graph.deinit(init.gpa);

    const grid = try untangleLights(init.gpa, graph);
    defer init.gpa.free(grid);

    return grid[grid.len / 2];
}

pub fn partTwo(init: aoc.Init) !Vec2(usize) {
    var graph = try parseGraph(init.gpa, init.src);
    defer graph.deinit(init.gpa);

    const grid = try untangleLights(init.gpa, graph);
    defer init.gpa.free(grid);

    const w = std.math.sqrt(grid.len);

    const y = try computeTransformation(
        [3]Vec2f{
            Vec2f.fromIndex(w, std.mem.indexOfScalar(usize, grid, 1).?),
            Vec2f.fromIndex(w, std.mem.indexOfScalar(usize, grid, 2).?),
            Vec2f.fromIndex(w, std.mem.indexOfScalar(usize, grid, 3).?),
        },
        [3]Vec2f{
            .{ .x = 47, .y = 30 },
            .{ .x = 29, .y = 59 },
            .{ .x = 56, .y = 35 },
        },
        Vec2f.fromIndex(w, std.mem.indexOfScalar(usize, grid, 2026).?),
    );

    return .{ .x = @trunc(y.x), .y = @trunc(y.y) };
}

pub fn formatResult(writer: *std.Io.Writer, result: anytype) !void {
    switch (@TypeOf(result)) {
        usize => try writer.print("{d}", .{result}),
        Vec2(usize) => try writer.print("{d},{d}", .{ result.x, result.y }),
        else => unreachable,
    }
}

fn computeTransformation(xs: [3]Vec2f, ys: [3]Vec2f, x: Vec2f) !Vec2f {
    const x_1, const x_2, const x_3 = xs;
    const y_1, const y_2, const y_3 = ys;

    const u: Vec2f = .sub(x_2, x_1);
    const v: Vec2f = .sub(x_3, x_1);
    const p: Vec2f = .sub(y_2, y_1);
    const q: Vec2f = .sub(y_3, y_1);

    const d: f64 = (u.x * v.y) - (u.y * v.x);

    if (d == 0) return error.ColinearPoints;

    const a = (Mat2x2i{
        .a = (p.x * v.y) - (q.x * u.y),
        .b = (-p.x * v.x) + (q.x * u.x),
        .c = (p.y * v.y) - (q.y * u.y),
        .d = (-p.y * v.x) + (q.y * u.x),
    }).scale(1.0 / d);

    const t: Vec2f = y_1.sub(a.mul(x_1));

    return .add(a.mul(x), t);
}

const Mat2x2i = struct {
    a: f64,
    b: f64,
    c: f64,
    d: f64,

    fn mul(mat: @This(), vec: Vec2f) Vec2f {
        return .{
            .x = (mat.a * vec.x) + (mat.b * vec.y),
            .y = (mat.c * vec.x) + (mat.d * vec.y),
        };
    }

    fn scale(mat: @This(), s: f64) Mat2x2i {
        return .{
            .a = mat.a * s,
            .b = mat.b * s,
            .c = mat.c * s,
            .d = mat.d * s,
        };
    }
};

const Vec2f = Vec2(f64);
fn Vec2(T: type) type {
    return struct {
        x: T,
        y: T,

        pub fn fromIndex(width: usize, index: usize) @This() {
            return .{ .x = @floatFromInt(index % width), .y = @floatFromInt(index / width) };
        }

        pub fn sub(a: @This(), b: @This()) @This() {
            return .{ .x = a.x - b.x, .y = a.y - b.y };
        }

        pub fn add(a: @This(), b: @This()) @This() {
            return .{ .x = a.x + b.x, .y = a.y + b.y };
        }
    };
}

fn untangleLights(gpa: Allocator, graph: Graph) ![]const usize {
    const corner = blk: {
        var it = graph.iterator();
        while (it.next()) |entry| {
            if (entry.value_ptr.len == 2) break :blk entry.key_ptr.*;
        }
        unreachable;
    };

    const edge_one = try collectEdge(gpa, graph, corner, 0);
    defer gpa.free(edge_one);
    const edge_two = try collectEdge(gpa, graph, corner, 1);
    defer gpa.free(edge_two);

    assert(edge_one.len == edge_two.len);
    const w = edge_one.len;

    const grid = try gpa.alloc(usize, w * w);
    errdefer gpa.free(grid);
    const rows = try gpa.alloc([]usize, w);
    defer gpa.free(rows);

    for (rows, 0..w) |*row, i| {
        row.* = grid[i * w .. i * w + w];
    }

    @memcpy(rows[0], edge_one);
    for (edge_two[1..], 1..w) |start, i| {
        collectRow(graph, start, rows[i - 1], rows[i]);
    }

    return grid;
}

fn collectRow(
    graph: Graph,
    origin: usize,
    layer: []const usize,
    output: []usize,
) void {
    assert(layer.len == output.len);

    output[0] = origin;

    for (1..layer.len) |i| {
        const a = graph.get(output[i - 1]).?;
        const b = graph.get(layer[i]).?;
        var intersection = Edges.intersection(a, b);
        assert(intersection.len == 2);
        intersection.remove(layer[i - 1]);
        assert(intersection.len == 1);
        output[i] = intersection.ids[0];
    }
}

fn collectEdge(
    gpa: Allocator,
    graph: Graph,
    corner: usize,
    child: u1,
) ![]const usize {
    assert(graph.get(corner).?.len == 2);

    var ids: std.ArrayList(usize) = .empty;
    defer ids.deinit(gpa);

    try ids.append(gpa, corner);

    var prev: usize = corner;
    var curr = graph.get(corner).?.slice()[child];

    while (true) {
        try ids.append(gpa, curr);

        const edges = graph.get(curr).?;
        if (edges.len != 3) break;

        for (edges.slice()) |edge| {
            if (graph.get(edge).?.len == 4) continue;
            if (edge == prev) continue;
            prev = curr;
            curr = edge;
            break;
        }
    }

    return ids.toOwnedSlice(gpa);
}

const Edges = struct {
    ids: [4]usize,
    len: usize,

    pub const empty: Edges = .{ .ids = undefined, .len = 0 };

    pub fn add(edges: *Edges, value: usize) void {
        if (!std.mem.containsAtLeastScalar(usize, edges.slice(), value, 1)) {
            assert(edges.len < 4);

            edges.ids[edges.len] = value;
            edges.len += 1;
        }
    }

    pub fn remove(edges: *Edges, v: usize) void {
        if (std.mem.indexOfScalar(usize, edges.slice(), v)) |idx| {
            edges.mutSlice()[idx] = edges.slice()[edges.len - 1];
            edges.len -= 1;
        }
    }

    pub fn mutSlice(edges: *Edges) []usize {
        return edges.ids[0..edges.len];
    }

    pub fn slice(edges: *const Edges) []const usize {
        return edges.ids[0..edges.len];
    }

    pub fn intersection(a: Edges, b: Edges) Edges {
        var r: Edges = .empty;
        for (a.slice()) |edge| {
            if (std.mem.containsAtLeastScalar(usize, b.slice(), edge, 1)) r.add(edge);
        }
        return r;
    }
};

const Graph = std.AutoArrayHashMapUnmanaged(usize, Edges);

fn parseGraph(gpa: Allocator, src: []const u8) !Graph {
    var graph: Graph = .empty;
    errdefer graph.deinit(gpa);

    var line_it = std.mem.splitScalar(u8, src, '\n');
    while (line_it.next()) |ws_line| {
        const line = std.mem.trim(u8, ws_line, &std.ascii.whitespace);
        if (line.len == 0) continue;

        const id_str, const edges_str = blk: {
            var it = std.mem.splitScalar(u8, line, '-');
            break :blk .{ it.next().?, it.next().? };
        };

        const id = try std.fmt.parseInt(usize, id_str, 10);

        var edge_it = std.mem.splitScalar(u8, edges_str, ',');
        while (edge_it.next()) |edge_str| {
            const edge = try std.fmt.parseInt(usize, edge_str, 10);

            const id_entry = try graph.getOrPutValue(gpa, id, .empty);
            id_entry.value_ptr.add(edge);

            const ed_entry = try graph.getOrPutValue(gpa, edge, .empty);
            ed_entry.value_ptr.add(id);
        }
    }

    return graph;
}

const aoc = @import("../aoc.zig");
const std = @import("std");
const Allocator = std.mem.Allocator;
const assert = std.debug.assert;

test "part one" {
    const init = aoc.testInit(
        \\7-8
        \\6-9,8
        \\1-4,6
        \\5-7,6,2
        \\9-2,4
        \\3-1
        \\8-3
    );
    try std.testing.expectEqual(6, partOne(init));
}

test computeTransformation {
    try std.testing.expectEqual(Vec2f{ .x = 12, .y = 22 }, computeTransformation(
        [3]Vec2f{
            .{ .x = 0, .y = 1 },
            .{ .x = 2, .y = 0 },
            .{ .x = 0, .y = 2 },
        },
        [3]Vec2f{
            .{ .x = 11, .y = 20 },
            .{ .x = 10, .y = 22 },
            .{ .x = 12, .y = 20 },
        },
        .{ .x = 2, .y = 2 },
    ));
}
