const std = @import("std");
const com = @import("com");

fn dbgPrintln(comptime fmt: []const u8, args: anytype) void {
    var good_enough: [1024]u8 = undefined;
    const fmt_str = std.fmt.bufPrint(&good_enough, fmt, args) catch unreachable;
    com.dumb_puts("[KERN DBG]: ");
    com.dumb_puts(fmt_str);
    com.dumb_puts("\n");
}

pub fn kmain(bootinfo: *const com.BootInfo) !void {
    // Broadcast some info about when we are in the kernel vs not
    dbgPrintln("Entering kernel", .{});
    defer dbgPrintln("Leaving kernel", .{});

    // Print memory region info
    dbgPrintln("We were passed {} memory regions", .{bootinfo.regions.len});
}
