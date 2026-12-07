pub const VTable = struct {
    part_one_fn: ?*const fn (gpa: Allocator, src: [:0]const u8) anyerror!usize,
    part_two_fn: ?*const fn (gpa: Allocator, src: [:0]const u8) anyerror!usize,
};

date: Date,
vtable: *const VTable,

pub inline fn partOne(self: Solution, gpa: Allocator, src: [:0]const u8) !usize {
    if (self.vtable.part_one_fn) |part_one_fn| {
        return part_one_fn(gpa, src);
    }
    return error.NotImplemented;
}

pub inline fn partTwo(self: Solution, gpa: Allocator, src: [:0]const u8) !usize {
    if (self.vtable.part_two_fn) |part_one_fn| {
        return part_one_fn(gpa, src);
    }
    return error.NotImplemented;
}

pub fn generateBindings(date: Date, Impl: type) Solution {
    const part_one = if (@hasDecl(Impl, "partOne")) Impl.partOne else null;
    const part_two = if (@hasDecl(Impl, "partTwo")) Impl.partTwo else null;

    return .{
        .date = date,
        .vtable = &.{
            .part_one_fn = wrapSolve(part_one),
            .part_two_fn = wrapSolve(part_two),
        },
    };
}

fn wrapSolve(func: anytype) ?*const fn (gpa: Allocator, src: [:0]const u8) anyerror!usize {
    if (@typeInfo(@TypeOf(func)) != .@"fn" and func == null) return null;

    return struct {
        pub fn solve(gpa: Allocator, src: [:0]const u8) anyerror!usize {
            return func(gpa, @ptrCast(src));
        }
    }.solve;
}

// fn wrapSolution(func: anytype) type {
//     return struct {};
// }

// fn stringify(writer: *std.Io.Writer, result: anytype) !void {
//     writer.print("{any}", .{result});
// }

const Date = @import("Date.zig");
const Solution = @This();
const std = @import("std");
const Allocator = std.mem.Allocator;
