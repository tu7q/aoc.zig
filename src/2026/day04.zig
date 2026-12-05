pub fn partOne(gpa: Allocator, src: []const u8) !usize {
    const barcodes = try parseMany(gpa, src);
    defer gpa.free(barcodes);

    var acc: usize = 0;

    for (barcodes) |barcode| {
        for (1..barcode.len + 1) |size| {
            if (testBarcodeSize(barcode, size)) {
                acc += size;
                break;
            }
        }
    }

    return acc;
}

pub fn partTwo(gpa: Allocator, src: []const u8) !usize {
    const barcode = try parseOne(gpa, src);
    defer gpa.free(barcode);

    var eliminated: std.bit_set.Dynamic = try .initEmpty(gpa, barcode.len + 1);
    defer eliminated.deinit(gpa);

    var size: usize = barcode.len;
    var wsize: usize = undefined;

    while (size > 1) : (size -= 1) {
        if (eliminated.isSet(size)) continue;

        if (!testBarcodeSize(barcode, size)) {
            for (1..size - 1) |d| {
                if (size % d == 0) eliminated.set(d);
            }
        } else {
            wsize = size;
        }
    }

    return wsize;

    // This is simpler.
    // for (1..barcode.len + 1) |size| {
    //     if (testBarcodeSize(barcode, size)) {
    //         return size;
    //     }
    // }
    // unreachable;
}

fn parseMany(gpa: Allocator, src: []const u8) ![]const []const Code {
    var barcodes: std.ArrayList([]const Code) = .empty;
    defer barcodes.deinit(gpa);

    var line_it = std.mem.splitScalar(u8, src, '\n');
    while (line_it.next()) |ws_line| {
        const line = std.mem.trim(u8, ws_line, &std.ascii.whitespace);
        if (line.len == 0) continue;

        for (line) |char| assert(std.enums.fromInt(Code, char) != null);

        try barcodes.append(gpa, @ptrCast(line));
    }

    return barcodes.toOwnedSlice(gpa);
}

fn parseOne(gpa: Allocator, src: []const u8) ![]const Code {
    var codes: std.ArrayList(Code) = .empty;
    defer codes.deinit(gpa);

    for (src) |char| {
        if (std.enums.fromInt(Code, char)) |code| {
            try codes.append(gpa, code);
        }
    }

    return codes.toOwnedSlice(gpa);
}

fn testBarcodeSize(codes: []const Code, count: usize) bool {
    assert(count > 0 and codes.len > 0);

    for (0..count) |ip| {
        var restriction: Code = .any;

        var cp: usize = ip;
        while (cp < codes.len) : (cp += count) {
            if (codes[cp] == .any) continue;
            if (restriction == .any) restriction = codes[cp];
            if (restriction != codes[cp]) return false;
        }
    }

    return true;
}

const Code = enum(u8) {
    r = 'r',
    o = 'o',
    y = 'y',
    g = 'g',
    b = 'b',
    v = 'v',
    any = '?',
};

const std = @import("std");
const Allocator = std.mem.Allocator;
const assert = std.debug.assert;

test "part one" {
    const al = std.testing.allocator;
    const src =
        \\rgbrgbrgbr
        \\?rv
        \\o??v???y
        \\??bg?v??
        \\??b?????
        \\???
    ;
    try std.testing.expectEqual(16, partOne(al, src));
}

test "part two" {
    const al = std.testing.allocator;
    {
        const src =
            \\rro??
            \\?g
            \\?g???
            \\??r?????
            \\??g?
            \\??
            \\yy?v?o
            \\???v
            \\b?g??
            \\?y??v?or
            \\????r?o
            \\??
            \\?????
            \\?r??v?r
        ;
        try std.testing.expectEqual(16, partTwo(al, src));
    }
}
