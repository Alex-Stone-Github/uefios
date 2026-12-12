const std = @import("std");
const com = @import("com");

pub fn dbgPrintln(comptime fmt: []const u8, args: anytype) void {
    var good_enough: [1024]u8 = undefined;
    const fmt_str = std.fmt.bufPrint(&good_enough, fmt, args) catch unreachable;
    com.dumb_puts("[KERN DBG]: ");
    com.dumb_puts(fmt_str);
    com.dumb_puts("\n");
}

