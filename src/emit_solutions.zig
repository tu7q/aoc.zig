pub fn main(init: std.process.Init) !void {
    const params = comptime clap.parseParamsComptime(
        \\<str>
    );

    var diag = clap.Diagnostic{};
    var res = clap.parse(clap.Help, &params, clap.parsers.default, init.minimal.args, .{
        .diagnostic = &diag,
        .allocator = init.gpa,
    }) catch |err| {
        try diag.reportToFile(init.io, .stderr(), err);
        return err;
    };
    defer res.deinit();

    const output_file_path = res.positionals[0] orelse return;

    const imports = try collectImports(
        init.io,
        try std.Io.Dir.cwd().openDir(init.io, "src", .{ .iterate = true }),
        init.gpa,
        init.arena.allocator(),
    );
    defer init.gpa.free(imports);

    const output_file = try std.Io.Dir.cwd().createFile(init.io, output_file_path, .{});
    defer output_file.close(init.io);

    var buf: [1024]u8 = undefined;
    var writer = output_file.writer(init.io, &buf);
    try writeImports(&writer.interface, imports);
    try writer.flush();
}

const Import = struct {
    day: usize,
    year: usize,
    path: []const u8,
};

fn collectImports(
    io: std.Io,
    src: std.Io.Dir,
    gpa: Allocator,
    arena: Allocator,
) ![]const Import {
    var imports: std.ArrayList(Import) = .empty;
    defer imports.deinit(gpa);

    var src_it = src.iterate();
    while (try src_it.next(io)) |src_entry| {
        if (src_entry.kind != .directory) continue;
        const year = std.fmt.parseInt(usize, src_entry.name, 10) catch continue;

        const year_dir = try src.openDir(io, src_entry.name, .{ .iterate = true });
        var year_it = year_dir.iterateAssumeFirstIteration();
        while (try year_it.next(io)) |year_entry| {
            if (year_entry.kind != .file) continue;

            if (!std.mem.startsWith(u8, year_entry.name, "day")) continue;
            if (!std.mem.endsWith(u8, year_entry.name, ".zig")) continue;
            const fname = year_entry.name;

            const day_str = fname[0 .. fname.len - ".zig".len]["day".len..];
            const day = std.fmt.parseInt(usize, day_str, 10) catch continue;

            try imports.append(gpa, .{
                .day = day,
                .year = year,
                .path = try std.fmt.allocPrint(arena, "{s}/{s}", .{ src_entry.name, year_entry.name }),
            });
        }
    }

    return imports.toOwnedSlice(gpa);
}

fn writeImports(writer: *std.Io.Writer, imports: []const Import) !void {
    try writer.writeAll(
        \\ pub const Solution = @import("Solution.zig");
        \\ pub const all: []const Solution = &.{
        \\
    );

    for (imports) |import| {
        try writer.print(
            "\t.generateBindings(.{{.year = {d}, .day = {d} }}, @import(\"{s}\")),\n",
            .{ import.year, import.day, import.path },
        );
    }

    try writer.writeAll(
        \\};
    );
}

const std = @import("std");
const Allocator = std.mem.Allocator;
const clap = @import("clap");
