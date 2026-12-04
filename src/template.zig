pub fn main(init: std.process.Init) !void {
    const params = comptime clap.parseParamsComptime(
        \\-y, --year <usize> year
        \\-d, --day <usize> day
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

    const year = res.args.year orelse return;
    const day = res.args.day orelse return;

    // const output_file_path = res.positionals[0] orelse return;
    const output_file_path = try std.fmt.allocPrint(
        init.arena.allocator(),
        "src/{d}/day{d:02}.zig",
        .{ year, day },
    );
    const parent_dir = std.Io.Dir.path.dirname(output_file_path) orelse return;

    const cwd: std.Io.Dir = .cwd();
    try cwd.createDirPath(init.io, parent_dir);

    const output_file = try cwd.createFile(init.io, output_file_path, .{
        .exclusive = true, // Prevent overwriting an already existing solution
    });
    defer output_file.close(init.io);

    try output_file.writePositionalAll(init.io, content, 0);
}

const content =
    \\pub fn partOne(gpa: Allocator, src: []const u8) !usize {
    \\    _ = gpa;
    \\    _ = src;
    \\    return error.NotImplemented;
    \\}
    \\
    \\pub fn partTwo(gpa: Allocator, src: []const u8) !usize {
    \\    _ = gpa;
    \\    _ = src;
    \\    return error.NotImplemented;  
    \\}
    \\
    \\const std = @import("std");
    \\const Allocator = std.mem.Allocator;
    \\
    \\test {
    \\    const al = std.testing.allocator;
    \\    const src: []const u8 = 
    \\        \\
    \\    ;
    \\    try std.testing.expectError(error.NotImplemented, partOne(al, src));
    \\    try std.testing.expectError(error.NotImplemented, partTwo(al, src));
    \\}
;

const std = @import("std");
const clap = @import("clap");
