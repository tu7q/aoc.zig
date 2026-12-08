pub const Init = struct {
    gpa: Allocator,
    arena: *std.heap.ArenaAllocator,
    src: [:0]const u8,
};

var test_arena: std.heap.ArenaAllocator = .init(std.testing.allocator);

pub fn testInit(src: [:0]const u8) Init {
    return .{
        .gpa = std.testing.allocator,
        .arena = &test_arena,
        .src = src,
    };
}

const std = @import("std");
const Allocator = std.mem.Allocator;
