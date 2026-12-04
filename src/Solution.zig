pub const VTable = struct {
    part_one_fn: ?*const fn (gpa: Allocator, src: []const u8) anyerror!usize,
    part_two_fn: ?*const fn (gpa: Allocator, src: []const u8) anyerror!usize,
};

date: Date,
vtable: *const VTable,

pub inline fn partOne(self: Solution, gpa: Allocator, src: []const u8) !usize {
    if (self.vtable.part_one_fn) |part_one_fn| {
        return part_one_fn(gpa, src);
    }
    return error.NotImplemented;
}

pub inline fn partTwo(self: Solution, gpa: Allocator, src: []const u8) !usize {
    if (self.vtable.part_two_fn) |part_one_fn| {
        return part_one_fn(gpa, src);
    }
    return error.NotImplemented;
}

pub fn generateBindings(date: Date, Impl: type) Solution {
    return .{
        .date = date,
        .vtable = &.{
            .part_one_fn = if (@hasDecl(Impl, "partOne")) Impl.partOne else null,
            .part_two_fn = if (@hasDecl(Impl, "partTwo")) Impl.partTwo else null,
        },
    };
}

const Date = @import("Date.zig");
const Solution = @This();
const std = @import("std");
const Allocator = std.mem.Allocator;
