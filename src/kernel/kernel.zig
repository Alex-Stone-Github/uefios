const std = @import("std");
const com = @import("com");

const util = @import("util.zig");
const page = @import("page.zig");
const bootstrap = @import("bootstrap.zig");


pub fn kmain(bootinfo: *const com.BootInfo) !void {
    util.dbgPrintln("Entering kernel main", .{});
    defer util.dbgPrintln("Leaving kernel main", .{});

    for (bootinfo.regions) |*region| {
        util.dbgPrintln("{} Base: {} Length: {}", .{
            region.kind, region.base, region.length
        });
    }
}
