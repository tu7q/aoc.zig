pub fn partOne(init: aoc.Init) ![]const u8 {
    const input: Input = try .parse(init.src);
    const result = try init.arena.allocator().alloc(u8, input.password_length);
    password(input.seed, result, input.password_start);
    return result;
}

pub fn partTwo(init: aoc.Init) ![]const u8 {
    const input: Input = try .parse(init.src);
    const result = try init.arena.allocator().alloc(u8, input.password_length);
    password(input.seed, result, input.password_start + 100000000000000);
    return result;
}

pub fn formatResult(writer: *std.Io.Writer, result: []const u8) !void {
    try writer.writeAll(result);
}

fn password(seed: []const u8, output: []u8, start: usize) void {
    const end = start + output.len;
    for (start..end, 0..) |i, j| {
        output[j] = trace(seed, i);
    }
}

/// Trace the entry `i` to its corresponding character
fn trace(seed: []const u8, i: usize) u8 {
    if (i <= seed.len) return seed[i - 1];

    const step = findStepAdded(seed.len, i);
    const len = length(seed.len, step - 1);
    const j = i - len;

    // entry i was inserted in during `step`
    // So it came from [step, 2 * step)
    // j is the subentry of that range
    // but its ancestor would be in reverse order
    // so take s * step - j to get it from the end.
    // Example:
    // abcde|a|cb|edc|caed
    //                  ^ i = 14, step = 4
    // abcdeacbedccaed
    //    |deac| slice = [4, 8)
    //      ^ j = 2, i = (8 - 2) = 6
    // abcde|a|cb|edc|caed
    //
    //     ^ i = 6 <= "abcde".len -> DONE

    return trace(seed, 2 * step - j);
}

/// Let f(n) = s + n(n + 1) / 2
/// Then each step ranges from the values:
///  [f(step), f(step) + step] = [f(step), f(step + 1))
///
/// returns n|f(n) <= i < f(n + 1)
fn findStepAdded(s: usize, i: usize) usize {
    assert(i > s);

    const max: usize = std.math.maxInt(u32);

    var step: usize = 1;
    var len: usize = max;

    while (len > 1) {
        const half: usize = len / 2;
        len -= half;

        if (length(s, step + half) < i) {
            step += half;
        }
    }

    if (step < max) {
        step += @intFromBool(length(s, step) < i);
    }

    return step;
}

/// computes `s` + 1 + 2 + ... + `step`
fn length(s: usize, step: usize) usize {
    return s + @divExact(step * (step + 1), 2);
}

const Input = struct {
    seed: []const u8,
    password_start: usize,
    password_length: usize,

    pub fn parse(src: []const u8) !Input {
        var line_it: LineIterator = .init(src);

        var inputs: [3][]const u8 = undefined;
        for (0..inputs.len) |i| {
            var it = std.mem.splitSequence(u8, line_it.next().?, ": ");
            _ = it.next().?;
            inputs[i] = it.next().?;
        }

        return .{
            .seed = inputs[0],
            .password_start = try std.fmt.parseInt(usize, inputs[1], 10),
            .password_length = try std.fmt.parseInt(usize, inputs[2], 10),
        };
    }
};

const LineIterator = struct {
    lines: std.mem.SplitIterator(u8, .scalar),

    pub fn init(slice: []const u8) LineIterator {
        return .{ .lines = std.mem.splitScalar(u8, slice, '\n') };
    }

    pub fn next(it: *LineIterator) ?[]const u8 {
        return if (it.lines.next()) |ws_line|
            std.mem.trim(u8, ws_line, &std.ascii.whitespace)
        else
            null;
    }
};

const aoc = @import("../aoc.zig");
const std = @import("std");
const Allocator = std.mem.Allocator;
const assert = std.debug.assert;

test {
    const init = aoc.testInit(
        \\Seed: abcde
        \\Password start: 60
        \\Password length: 8
    );
    defer init.arena.deinit();

    try std.testing.expectEqualStrings("dceacbed", try partOne(init));
    try std.testing.expectEqualStrings("edebcaac", try partTwo(init));
}

test length {
    const s = "abcde".len;

    try std.testing.expectEqual(s, length(s, 0));
    try std.testing.expectEqual(s + 1, length(s, 1));
    try std.testing.expectEqual(s + 1 + 2, length(s, 2));
    try std.testing.expectEqual(s + 1 + 2 + 3, length(s, 3));
}

test findStepAdded {
    const s = "abcde".len;

    try std.testing.expectEqual(1, findStepAdded(s, 6));

    try std.testing.expectEqual(2, findStepAdded(s, 7));
    try std.testing.expectEqual(2, findStepAdded(s, 8));

    try std.testing.expectEqual(3, findStepAdded(s, 9));
    try std.testing.expectEqual(3, findStepAdded(s, 10));
    try std.testing.expectEqual(3, findStepAdded(s, 11));
}
