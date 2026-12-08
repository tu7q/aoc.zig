const Fn = *const fn (out: *std.Io.Writer, gpa: Allocator, src: [:0]const u8) anyerror!void;

pub const VTable = struct {
    part_one_fn: ?Fn,
    part_two_fn: ?Fn,
};

date: Date,
vtable: *const VTable,

pub inline fn partOne(
    self: Solution,
    out: *std.Io.Writer,
    gpa: Allocator,
    src: [:0]const u8,
) !void {
    if (self.vtable.part_one_fn) |part_one_fn| {
        return part_one_fn(out, gpa, src);
    }
    return error.NotImplemented;
}

pub inline fn partTwo(
    self: Solution,
    out: *std.Io.Writer,
    gpa: Allocator,
    src: [:0]const u8,
) !void {
    if (self.vtable.part_two_fn) |part_one_fn| {
        return part_one_fn(out, gpa, src);
    }
    return error.NotImplemented;
}

pub fn generateBindings(date: Date, Impl: type) Solution {
    return .{
        .date = date,
        .vtable = &.{
            .part_one_fn = wrapSolve(Impl, "partOne"),
            .part_two_fn = wrapSolve(Impl, "partTwo"),
        },
    };
}

fn wrapSolve(Impl: type, decl: []const u8) ?Fn {
    if (!@hasDecl(Impl, decl)) return null;
    const solve = @field(Impl, decl);

    return struct {
        pub fn inner(out: *std.Io.Writer, gpa: Allocator, src: [:0]const u8) anyerror!void {
            var arena: std.heap.ArenaAllocator = .init(gpa);
            defer arena.deinit();

            const result = try solve(.{
                .gpa = gpa,
                .arena = &arena,
                .src = src,
            });
            try Impl.formatResult(out, result);
        }
    }.inner;
}

const Date = @import("Date.zig");
const Solution = @This();
const std = @import("std");
const Allocator = std.mem.Allocator;
const aoc = @import("aoc.zig");
