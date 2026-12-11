const std = @import("std");
const com = @import("com");

const util = @import("util.zig");
const page = @import("page.zig");

// Can remove safely, for inspecting sizeof data section
export var test_data_section: [1]u8 = [_]u8{0xAB};

export fn _start(bootinfo: *const com.BootInfo) void {
    util.dbgPrintln("You actually called the kernel", .{});

    kmain(bootinfo) catch |err| {
        util.dbgPrintln("Kernel Error: {}", .{err});
    };
}

pub fn kmain(bootinfo: *const com.BootInfo) !void {
    util.dbgPrintln("Entering kernel", .{});
    defer util.dbgPrintln("Leaving kernel", .{});

    // Print memory region info
    util.dbgPrintln("We were passed {} memory regions", .{bootinfo.regions.len});



    // Let's get an allocator
    var large_buf: [page.page_size * 100]u8 = undefined;
    var fixed = std.heap.FixedBufferAllocator.init(&large_buf);
    var alloc = fixed.allocator();
    const palloc = page.PageAlloc.initFromAlloc(&alloc);

    const pml4 = try page.PageTable.initEmpty(palloc);
    //pml4.dbgPrint();

    util.dbgPrintln("I am about to get a entry (BELOW)", .{});
    const pt_entry = try pml4.getEntry(palloc, 4096);
    pt_entry.dbgPrintln();
    util.dbgPrintln("Gonna set a funny property", .{});
    pt_entry.frame_address = 69420;
    pt_entry.dbgPrintln();

    util.dbgPrintln("I am going to retrieve that same one", .{});
    const pt_entry_get = try pml4.getEntry(palloc, 4096);
    pt_entry_get.dbgPrintln();
    
    util.dbgPrintln("I am going to get a different one", .{});
    const anothera_one = try pml4.getEntry(palloc, 4096 * 2000);
    anothera_one.dbgPrintln();
    anothera_one.frame_address = 33;
    util.dbgPrintln("I am going to get a different one again", .{});
    const anothera_one_get = try pml4.getEntry(palloc, 4096 * 2000);
    anothera_one_get.dbgPrintln();


    for (0..3) |i| {
        util.dbgPrintln("kernel printing {}/3", .{i});
    }
}
