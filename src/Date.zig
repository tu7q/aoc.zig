day: usize,
year: usize,

const std = @import("std");
const Date = @This();

pub fn format(date: Date, w: *std.Io.Writer) std.Io.Writer.Error!void {
    try w.print("{d}/{d}", .{ date.day, date.year });
}

pub fn eql(d1: Date, d2: Date) bool {
    return std.meta.eql(d1, d2);
}

pub fn parse(str: []const u8) !Date {
    var it = std.mem.splitScalar(u8, str, '/');

    const lhs = it.next() orelse return error.InvalidFormat;
    const rhs = it.next() orelse return error.InvalidFormat;

    const day: usize = std.fmt.parseInt(usize, lhs, 10) catch return error.InvalidFormat;
    const year: usize = std.fmt.parseInt(usize, rhs, 10) catch return error.InvalidFormat;

    return .{ .day = day, .year = year };
}
