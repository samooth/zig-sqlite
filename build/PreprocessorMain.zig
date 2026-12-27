const std = @import("std");
const Preprocessor = @import("Preprocessor.zig");

/// Usage: preprocess <sqlite3.h> <sqlite3ext.h> <out loadable-ext-sqlite3.h> <out loadable-ext-sqlite3ext.h>
pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (args.len != 5) {
        std.log.err("usage: {s} <sqlite3.h> <sqlite3ext.h> <out sqlite3.h> <out sqlite3ext.h>", .{args[0]});
        std.process.exit(1);
    }

    try Preprocessor.sqlite3(arena, init.io, args[1], args[3]);
    try Preprocessor.sqlite3ext(arena, init.io, args[2], args[4]);
}
