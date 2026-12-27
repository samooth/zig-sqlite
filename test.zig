const std = @import("std");
const build_options = @import("build_options");
const mem = std.mem;
const testing = std.testing;

const Db = @import("sqlite.zig").Db;
const compat = @import("compat.zig");

pub fn getTestDb() !Db {
    var buf: [1024]u8 = undefined;
    var fba = std.heap.FixedBufferAllocator.init(&buf);

    const mode = dbMode(fba.allocator());

    return try Db.init(.{
        .open_flags = .{
            .write = true,
            .create = true,
        },
        .mode = mode,
    });
}

fn tmpDbPath(allocator: mem.Allocator) ![:0]const u8 {
    const tmp_dir = testing.tmpDir(.{});

    const path = try std.fs.path.join(allocator, &[_][]const u8{
        ".zig-cache",
        "tmp",
        &tmp_dir.sub_path,
        "zig-sqlite.db",
    });
    defer allocator.free(path);

    return compat.dupeZ(allocator, u8, path);
}

fn dbMode(allocator: mem.Allocator) Db.Mode {
    return if (build_options.in_memory) blk: {
        break :blk .{ .Memory = {} };
    } else blk: {
        if (build_options.dbfile) |dbfile| {
            return .{ .File = compat.dupeZ(allocator, u8, dbfile) catch unreachable };
        }

        const path = tmpDbPath(allocator) catch unreachable;

        if (comptime compat.is_zig_15) {
            std.fs.cwd().deleteFile(path) catch {};
        } else {
            std.Io.Dir.cwd().deleteFile(testing.io, path) catch {};
        }
        break :blk .{ .File = path };
    };
}

pub fn testSeed() u64 {
    if (comptime compat.is_zig_15) {
        return @intCast(std.time.milliTimestamp());
    } else {
        const clock = std.Io.Clock.boot;
        return @intCast(clock.now(testing.io).toMilliseconds());
    }
}
