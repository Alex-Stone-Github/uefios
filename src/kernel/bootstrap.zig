const std = @import("std");
const com = @import("com");

const page = @import("page.zig");
const util = @import("util.zig");
const kernel = @import("kernel.zig");

extern const __kernel_start: u8;
extern const __kernel_end: u8;
extern var __stack_end: u8;

fn mapKernel(palloc: page.PageAlloc, 
    pml4: *align(page.page_size) page.PageTable) !void {
    const raw_start = @intFromPtr(&__kernel_start);
    const raw_end = @intFromPtr(&__kernel_end);

    const virt_start = std.mem.alignBackward(usize, raw_start, page.page_size);
    const virt_end = std.mem.alignForward(usize, raw_end, page.page_size);

    var virt = virt_start;
    while (virt < virt_end) : (virt += page.page_size) {
        const adr: *align(page.page_size) page.Page = @ptrFromInt(virt);
        try page.mapPage(palloc, pml4, adr, adr);
    }
}

fn bootstrapKernel(alloc: *std.mem.Allocator) !void {
    // Let's get an allocator
    util.dbgPrintln("BOOTSTRAP: Creating a temporary stack page alloc", .{});
    const palloc = page.PageAlloc.initFromAlloc(alloc);

    // Let's create a pml4 table and map myself into it
    util.dbgPrintln("BOOTSTRAP: Creating a pml4 table", .{});
    const pml4 = try page.PageTable.initEmpty(palloc);
    util.dbgPrintln("BOOTSTRAP: Mapping myself into pml4", .{});
    try mapKernel(palloc, pml4);

    // Perform the switch to virtual memory
    util.dbgPrintln("BOOTSTRAP: Swapping to vmm", .{});
    page.loadPML4(pml4);
}


// Forwards params to kpanicRecover
export fn _start() callconv(.naked) noreturn {
    // Setup stack and jump to kpanicRecover
    asm volatile (
        \\lea __stack_end(%%rip), %%rsp
        \\xor %%rbp, %%rbp
        \\call kpanicRecover
        \\1:
        \\cli
        \\hlt
        \\jmp 1b
    );
}
export fn kpanicRecover(bootinfo: *com.BootInfo) noreturn {
    // 1. Copy bootinfo onto my local stack 
    var large_buf: [page.page_size * 50]u8 = undefined;
    var fixed = std.heap.FixedBufferAllocator.init(&large_buf);
    var alloc = fixed.allocator();
    const bootinfo_copy = bootinfo.clone(alloc) catch {
        panic("Failed to copy bootinfo");
    };
    
    // 2. Boostrap the kernel
    bootstrapKernel(&alloc) catch |err| {
        util.dbgPrintln("Failed to bootstrap kernel!: {}", .{err});
    };

    // 3. Call the kernel main
    kernel.kmain(&bootinfo_copy) catch |err| {
        util.dbgPrintln("Kernel main error: {}", .{err});
    };

    // purposefullly segfault

    // 4. Spinout if the kernel main exits
    panic("Spinning out now! (KERNEL)");
}
fn panic(msg: []const u8) noreturn {
    util.dbgPrintln("{s}", .{msg});
    while (true) {}
}
