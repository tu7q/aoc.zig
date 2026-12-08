pub fn partOne(init: aoc.Init) !usize {
    var buffer: [1024]u8 = undefined;

    const buttons = try parseButtons(init.gpa, init.src);
    defer init.gpa.free(buttons);

    var seen: std.AutoArrayHashMapUnmanaged(usize, void) = .empty;
    defer seen.deinit(init.gpa);

    var stack: std.ArrayList(struct { usize, usize }) = .empty;
    defer stack.deinit(init.gpa);

    try stack.append(init.gpa, .{ 0, 0 });

    while (stack.pop()) |top| {
        const acc, const depth = top;

        try seen.put(init.gpa, acc, {});
        if (depth == 3) continue;

        for (buttons) |btn| {
            const next = switch (btn.op) {
                .append => append(acc, btn.a.?),
                .multiply => multiply(acc, btn.a.?),
                .divide => divide(acc, btn.a.?),
                .replace => replace(&buffer, acc, btn.a.?, btn.b.?),
                .oct => oct(&buffer, acc),
                .bksp => bksp(acc),
            };

            try stack.append(init.gpa, .{ next, depth + 1 });
        }
    }

    var sum: usize = 0;
    for (seen.keys()) |v| sum += v;
    return sum;
}

pub fn partTwo(init: aoc.Init) !usize {
    // Could probably re-write functions to error or something if they exceed buffer size.
    // Then just set the buffer limit to 4.
    var buffer: [1024]u8 = undefined;

    const buttons = try parseButtons(init.gpa, init.src);
    defer init.gpa.free(buttons);

    var seen: std.AutoArrayHashMapUnmanaged(usize, void) = .empty;
    defer seen.deinit(init.gpa);

    var stack: std.ArrayList(usize) = .empty;
    defer stack.deinit(init.gpa);

    try stack.append(init.gpa, 0);

    while (stack.pop()) |acc| {
        const entry = try seen.getOrPut(init.gpa, acc);
        if (entry.found_existing) continue;

        for (buttons) |btn| {
            const next = switch (btn.op) {
                .append => append(acc, btn.a.?),
                .multiply => multiply(acc, btn.a.?),
                .divide => divide(acc, btn.a.?),
                .replace => replace(&buffer, acc, btn.a.?, btn.b.?),
                .oct => oct(&buffer, acc),
                .bksp => bksp(acc),
            };

            if (next == 0 or countDigits(next) <= 4) try stack.append(init.gpa, next);
        }
    }

    var sum: usize = 0;
    for (seen.keys()) |v| sum += v;
    return sum;
}

pub fn formatResult(writer: *std.Io.Writer, result: usize) !void {
    try writer.print("{d}", .{result});
}

// Perhaps the worst parsing ever
fn parseButtons(gpa: Allocator, ws_src: []const u8) ![]const Button {
    var buttons: std.ArrayList(Button) = .empty;
    defer buttons.deinit(gpa);

    const src = std.mem.trim(u8, ws_src, &std.ascii.whitespace);
    var it = std.mem.splitScalar(u8, src, ' ');
    while (it.next()) |ebtn| {
        const btn = ebtn[1 .. ebtn.len - 1];

        if (std.mem.eql(u8, btn, "oct")) {
            try buttons.append(gpa, .{ .op = .oct });
        } else if (std.mem.eql(u8, btn, "bksp")) {
            try buttons.append(gpa, .{ .op = .bksp });
        } else if (std.mem.find(u8, btn, "->")) |_| {
            var sq = std.mem.splitSequence(u8, btn, "->");

            try buttons.append(gpa, .{
                .op = .replace,
                .a = try std.fmt.parseInt(u8, sq.next().?, 10),
                .b = try std.fmt.parseInt(u8, sq.next().?, 10),
            });
        } else if (btn[0] == '*') {
            try buttons.append(gpa, .{
                .op = .multiply,
                .a = try std.fmt.parseInt(u31, btn[1..], 10),
            });
        } else if (btn[0] == '/') {
            try buttons.append(gpa, .{
                .op = .divide,
                .a = try std.fmt.parseInt(u31, btn[1..], 10),
            });
        } else {
            try buttons.append(gpa, .{
                .op = .append,
                .a = try std.fmt.parseInt(u31, btn, 10),
            });
        }
    }

    return buttons.toOwnedSlice(gpa);
}

const Button = struct {
    op: Op,
    a: ?u31 = null,
    b: ?u31 = null,

    const Op = enum {
        append,
        multiply,
        divide,
        replace,
        oct,
        bksp,
    };
};

fn countDigits(v: usize) usize {
    assert(v != 0);

    var count: usize = 0;
    var n: usize = v;
    while (n > 0) : (count += 1) {
        n /= 10;
    }

    return count;
}

fn digitToChar(digit: usize) u8 {
    std.debug.assert(digit <= 9);
    return std.fmt.digitToChar(@intCast(digit), .lower);
}

fn append(acc: usize, operand: usize) usize {
    return acc * std.math.pow(usize, 10, countDigits(operand)) + operand;
}

fn multiply(acc: usize, operand: usize) usize {
    return acc * operand;
}

fn divide(acc: usize, operand: usize) usize {
    return acc / operand;
}

fn replace(buffer: []u8, acc: usize, op1: usize, op2: usize) usize {
    assert(op1 < 10 and op2 < 10);

    const len = std.fmt.printInt(buffer, acc, 10, .lower, .{});
    const int = buffer[0..len];
    std.mem.replaceScalar(u8, int, digitToChar(op1), digitToChar(op2));
    return std.fmt.parseInt(usize, int, 10) catch unreachable;
}

fn oct(buffer: []u8, acc: usize) usize {
    const len = std.fmt.printInt(buffer, acc, 8, .lower, .{});
    return std.fmt.parseInt(usize, buffer[0..len], 10) catch unreachable;
}

fn bksp(acc: usize) usize {
    return acc / 10;
}

const aoc = @import("../aoc.zig");
const std = @import("std");
const Allocator = std.mem.Allocator;
const assert = std.debug.assert;

test "append" {
    try std.testing.expectEqual(3, append(0, 3));
    try std.testing.expectEqual(33, append(3, 3));
}

test "multiply" {
    try std.testing.expectEqual(0, multiply(0, 11));
    try std.testing.expectEqual(1353, multiply(123, 11));
}

test "divide" {
    try std.testing.expectEqual(16, divide(118, 7));
    try std.testing.expectEqual(2, divide(16, 7));
}

test "replace" {
    var buffer: [1024]u8 = undefined;

    try std.testing.expectEqual(808, replace(&buffer, 101, 1, 8));
    try std.testing.expectEqual(8, replace(&buffer, 0, 0, 8));
}

test "oct" {
    var buffer: [1024]u8 = undefined;

    try std.testing.expectEqual(173, oct(&buffer, 123));
    try std.testing.expectEqual(255, oct(&buffer, 173));
}

test "bksp" {
    try std.testing.expectEqual(2, bksp(26));
    try std.testing.expectEqual(0, bksp(2));
    try std.testing.expectEqual(0, bksp(0));
}

test {
    const init = aoc.testInit(
        \\ [9] [*9] [/2] [1->9] [oct] [bksp]
    );
    try std.testing.expectEqual(4268, partOne(init));
    try std.testing.expectEqual(35332647, partTwo(init));
}
