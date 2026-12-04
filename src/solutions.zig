 pub const Solution = @import("Solution.zig");
 pub const all: []const Solution = &.{
	.generateBindings(.{.year = 2026, .day = 1 }, @import("2026/day01.zig")),
	.generateBindings(.{.year = 2026, .day = 2 }, @import("2026/day02.zig")),
	.generateBindings(.{.year = 2026, .day = 3 }, @import("2026/day03.zig")),
	.generateBindings(.{.year = 2026, .day = 4 }, @import("2026/day04.zig")),
};