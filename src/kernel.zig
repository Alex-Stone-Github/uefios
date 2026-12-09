const std = @import("std");
const com = @import("com");

// Can remove safely, for inspecting sizeof data section
export var test_data_section: [1]u8 = [_]u8{0xAB};

fn dbgPrintln(comptime fmt: []const u8, args: anytype) void {
    var good_enough: [1024]u8 = undefined;
    const fmt_str = std.fmt.bufPrint(&good_enough, fmt, args) catch unreachable;
    com.dumb_puts("[KERN DBG]: ");
    com.dumb_puts(fmt_str);
    com.dumb_puts("\n");
}

export fn _start(bootinfo: *const com.BootInfo) void {
    dbgPrintln("You actually called the kernel", .{});

    kmain(bootinfo) catch |err| {
        dbgPrintln("Kernel Error: {}", .{err});
    };
}

pub fn kmain(bootinfo: *const com.BootInfo) !void {
    // Broadcast some info about when we are in the kernel vs not
    dbgPrintln("Entering kernel", .{});
    defer dbgPrintln("Leaving kernel", .{});

    // Print memory region info
    dbgPrintln("We were passed {} memory regions", .{bootinfo.regions.len});

    for (0..3) |i| {
        dbgPrintln("kernel printing {}/3", .{i});
    }
}
