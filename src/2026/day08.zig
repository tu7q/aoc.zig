pub fn partOne(gpa: Allocator, src: []const u8) !usize {
    var input: Input = try .parse(gpa, src);
    defer input.deinit(gpa);

    const start: usize = input.password_start;
    const end: usize = start + input.password_length;

    const result = try gpa.alloc(u8, input.password_length);
    defer gpa.free(result);

    for (start..end, 0..) |i, j| {
        result[j] = trace(input.seed.items, i);
        // break;
    }
    std.debug.print("{s}\n", .{result});

    return error.NotImplemented;
}

pub fn partTwo(gpa: Allocator, src: []const u8) !usize {
    var input: Input = try .parse(gpa, src);
    defer input.deinit(gpa);

    const start: usize = input.password_start + 100000000000000;
    const end: usize = start + input.password_length;

    const result = try gpa.alloc(u8, input.password_length);
    defer gpa.free(result);

    for (start..end, 0..) |i, j| {
        result[j] = trace(input.seed.items, i);
    }
    std.debug.print("{s}\n", .{result});

    return error.NotImplemented;
}

// step starts from 1.
fn extend(gpa: Allocator, str: *std.ArrayList(u8), step: usize) !void {
    assert(step > 0);

    const start: usize = step - 1;
    const end = start + step;

    try str.ensureUnusedCapacity(gpa, step);
    var it = std.mem.reverseIterator(str.items[start..end]);
    while (it.next()) |v| str.appendAssumeCapacity(v);
}

fn trace(seed: []const u8, i: usize) u8 {
    if (i <= seed.len) return seed[i - 1];

    const step = findStepAdded(seed.len, i, std.math.maxInt(u32));
    const len = length(seed.len, step - 1);
    const j = i - len;

    std.debug.print("i:{d} {d} step:{d} len:{d} j:{d}\n", .{ i, 2 * step - j, step, len, j });

    return trace(seed, 2 * step - j);
}

// size + 1 + 2 + 3 + ...
// f(n) = s + n(n + 1) / 2
// want x|f(x) <= i < f(x + 1)
// probably binary searchable...
// take i - f(x)
//
/// Find the step in which `i` was added. (Counting from 1)
fn findStepAdded(s: usize, i: usize, max_step: u32) usize {
    assert(i > s);

    var step: usize = 1;
    var len: usize = max_step;

    while (len > 1) {
        const half: usize = len / 2;
        len -= half;

        if (length(s, step + half) < i) {
            step += half;
        }
    }

    if (step < max_step) {
        step += @intFromBool(length(s, step) < i);
    }

    return step;
}

fn length(s: usize, step: usize) usize {
    return s + @divExact(step * (step + 1), 2);
}

const Input = struct {
    seed: std.ArrayList(u8),
    password_start: usize,
    password_length: usize,

    pub fn deinit(self: *Input, gpa: Allocator) void {
        self.seed.deinit(gpa);
        self.* = undefined;
    }

    pub fn parse(gpa: Allocator, src: []const u8) !Input {
        var line_it: LineIterator = .init(src);

        var inputs: [3][]const u8 = undefined;
        for (0..inputs.len) |i| {
            var it = std.mem.splitSequence(u8, line_it.next().?, ": ");
            _ = it.next().?;
            inputs[i] = it.next().?;
        }

        var seed: std.ArrayList(u8) = .empty;
        errdefer seed.deinit(gpa);
        try seed.appendSlice(gpa, inputs[0]);

        return .{
            .seed = seed,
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

const std = @import("std");
const Allocator = std.mem.Allocator;
const assert = std.debug.assert;

// test {
//     const al = std.testing.allocator;
//     const src: []const u8 =
//         \\Seed: abcde
//         \\Password start: 60
//         \\Password length: 8
//     ;

// try std.testing.expectEqualStrings("dceacbed", try partOne(al, src));
// try std.testing.expectEqualStrings("edebcaac", try partTwo(al, src));
// }

test length {
    const s = "abcde".len;

    try std.testing.expectEqual(s, length(s, 0));
    try std.testing.expectEqual(s + 1, length(s, 1));
    try std.testing.expectEqual(s + 1 + 2, length(s, 2));
    try std.testing.expectEqual(s + 1 + 2 + 3, length(s, 3));
}

test findStepAdded {
    const s = "abcde".len;

    try std.testing.expectEqual(1, findStepAdded(s, 6, std.math.maxInt(u16)));

    try std.testing.expectEqual(2, findStepAdded(s, 7, std.math.maxInt(u16)));
    try std.testing.expectEqual(2, findStepAdded(s, 8, std.math.maxInt(u16)));

    try std.testing.expectEqual(3, findStepAdded(s, 9, std.math.maxInt(u16)));
    try std.testing.expectEqual(3, findStepAdded(s, 10, std.math.maxInt(u16)));
    try std.testing.expectEqual(3, findStepAdded(s, 11, std.math.maxInt(u16)));
}

test extend {
    const al = std.testing.allocator;

    var str: std.ArrayList(u8) = .empty;
    defer str.deinit(al);
    try str.appendSlice(al, "abcde");

    // Step 1:
    try extend(al, &str, 1);
    try std.testing.expectEqualStrings("abcdea", str.items);

    // Step 2:
    try extend(al, &str, 2);
    try std.testing.expectEqualStrings("abcdeacb", str.items);

    // Step 3:
    try extend(al, &str, 3);
    try std.testing.expectEqualStrings("abcdeacbedc", str.items);

    // Step 4:
    try extend(al, &str, 4);
    try std.testing.expectEqualStrings("abcdeacbedccaed", str.items);

    // Step 5:
    try extend(al, &str, 5);
    try std.testing.expectEqualStrings("abcdeacbedccaedebcae", str.items);

    // Step 6:
    try extend(al, &str, 6);
    try std.testing.expectEqualStrings("abcdeacbedccaedebcaecdebca", str.items);

    // Step 7:
    try extend(al, &str, 7);
    try std.testing.expectEqualStrings("abcdeacbedccaedebcaecdebcaaccdebc", str.items);
}
