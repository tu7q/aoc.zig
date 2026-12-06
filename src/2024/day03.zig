pub fn partOne(gpa: Allocator, src: []const u8) !usize {
    const tokens = try parseTokens(gpa, src);
    defer gpa.free(tokens);

    var acc: usize = 0;

    var i: usize = 0;
    while (i < tokens.len) : (i += 1) {
        const token = tokens[i];
        switch (token.tag) {
            .@"mul(" => {
                if (i + 4 >= tokens.len) continue;

                const a = expectInteger(src, tokens[i + 1]) orelse continue;
                if (tokens[i + 2].tag != .comma) continue;
                const b = expectInteger(src, tokens[i + 3]) orelse continue;
                if (tokens[i + 4].tag != .r_paren) continue;

                acc += a * b;
            },
            else => {},
        }
    }

    return acc;
}

pub fn partTwo(gpa: Allocator, src: []const u8) !usize {
    const tokens = try parseTokens(gpa, src);
    defer gpa.free(tokens);

    var enabled: bool = true;
    var acc: usize = 0;

    var i: usize = 0;
    while (i < tokens.len) : (i += 1) {
        const token = tokens[i];
        switch (token.tag) {
            .@"mul(" => {
                if (!enabled) continue;
                if (i + 4 >= tokens.len) continue;

                const a = expectInteger(src, tokens[i + 1]) orelse continue;
                if (tokens[i + 2].tag != .comma) continue;
                const b = expectInteger(src, tokens[i + 3]) orelse continue;
                if (tokens[i + 4].tag != .r_paren) continue;

                acc += a * b;
            },
            .@"don't()" => enabled = false,
            .@"do()" => enabled = true,
            else => {},
        }
    }

    return acc;
}

fn slice(src: []const u8, loc: Token.Loc) []const u8 {
    return src[loc.start..loc.end];
}

fn expectInteger(src: []const u8, token: Token) ?usize {
    if (token.tag != .number) return null;
    return std.fmt.parseInt(usize, slice(src, token.loc), 10) catch unreachable;
}

fn parseTokens(gpa: Allocator, src: []const u8) ![]Token {
    var tokens: std.ArrayList(Token) = .empty;
    defer tokens.deinit(gpa);

    // a bit shit.
    const srcz = try gpa.dupeSentinel(u8, src, 0);
    defer gpa.free(srcz);

    var tokenizer: Tokenizer = .{
        .i = 0,
        .src = srcz,
    };

    while (tokenizer.next()) |token| {
        try tokens.append(gpa, token);
    }

    return tokens.toOwnedSlice(gpa);
}

const Token = struct {
    tag: Tag,
    loc: Loc,

    pub const Loc = struct {
        start: usize,
        end: usize,
    };

    pub const Tag = enum {
        corrupted,
        @"do()",
        @"don't()",
        @"mul(",
        comma,
        r_paren,
        number,
    };
};

// NOTE: State machine is overkill, but the logic isn't complicated.

const Tokenizer = struct {
    i: usize,
    src: [:0]const u8,

    const State = enum {
        start,
        d,
        do,
        @"do(",
        don,
        @"don'",
        @"don't",
        @"don't(",
        m,
        mu,
        mul,
        number,
    };

    fn expect(self: *Tokenizer, char: u8) bool {
        if (self.src[self.i] == char) {
            self.i += 1;
            return true;
        }
        return false;
    }

    pub fn next(self: *Tokenizer) ?Token {
        var result: Token = .{
            .tag = undefined,
            .loc = .{
                .start = self.i,
                .end = undefined,
            },
        };

        state: switch (State.start) {
            .start => switch (self.src[self.i]) {
                0 => {
                    assert(self.i == self.src.len);
                    return null;
                },
                'm' => {
                    self.i += 1;
                    continue :state .m;
                },
                'd' => {
                    self.i += 1;
                    continue :state .d;
                },
                '0'...'9' => {
                    result.tag = .number;
                    self.i += 1;
                    continue :state .number;
                },
                ',' => {
                    self.i += 1;
                    result.tag = .comma;
                },
                ')' => {
                    self.i += 1;
                    result.tag = .r_paren;
                },
                else => {
                    self.i += 1;
                    result.tag = .corrupted;
                },
            },
            .m => switch (self.expect('u')) {
                true => continue :state .mu,
                false => result.tag = .corrupted,
            },
            .mu => switch (self.expect('l')) {
                true => continue :state .mul,
                false => result.tag = .corrupted,
            },
            .mul => switch (self.expect('(')) {
                true => result.tag = .@"mul(",
                false => result.tag = .corrupted,
            },
            .d => switch (self.expect('o')) {
                true => continue :state .do,
                false => result.tag = .corrupted,
            },
            .do => switch (self.src[self.i]) {
                '(' => {
                    self.i += 1;
                    continue :state .@"do(";
                },
                'n' => {
                    self.i += 1;
                    continue :state .don;
                },
                else => result.tag = .corrupted,
            },
            .@"do(" => switch (self.expect(')')) {
                true => result.tag = .@"do()",
                false => result.tag = .corrupted,
            },
            .don => switch (self.expect('\'')) {
                true => continue :state .@"don'",
                false => result.tag = .corrupted,
            },
            .@"don'" => switch (self.expect('t')) {
                true => continue :state .@"don't",
                false => result.tag = .corrupted,
            },
            .@"don't" => switch (self.expect('(')) {
                true => continue :state .@"don't(",
                false => result.tag = .corrupted,
            },
            .@"don't(" => switch (self.expect(')')) {
                true => result.tag = .@"don't()",
                false => result.tag = .corrupted,
            },
            .number => switch (self.src[self.i]) {
                '0'...'9' => {
                    self.i += 1;
                    continue :state .number;
                },
                else => {},
            },
        }

        result.loc.end = self.i;
        return result;
    }
};

const std = @import("std");
const Allocator = std.mem.Allocator;
const assert = std.debug.assert;

test "part one" {
    const al = std.testing.allocator;
    const src: []const u8 =
        \\xmul(2,4)%&mul[3,7]!@^do_not_mul(5,5)+mul(32,64]then(mul(11,8)mul(8,5))
    ;

    try std.testing.expectEqual(161, partOne(al, src));
}

test "part two" {
    const al = std.testing.allocator;
    const src: []const u8 =
        \\xmul(2,4)&mul[3,7]!^don't()_mul(5,5)+mul(32,64](mul(11,8)undo()?mul(8,5))
    ;
    try std.testing.expectEqual(48, partTwo(al, src));
}
