const std = @import("std");
const com = @import("com");

const page = @import("page.zig");
const util = @import("util.zig");
const kernel = @import("kernel.zig");

// Forwards params to kpanicRecover
extern var __stack_end: u8;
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
    
    // 3. Call the kernel main
    kernel.kmain(&alloc, &bootinfo_copy) catch |err| {
        util.dbgPrintln("Kernel main error: {}", .{err});
    };

    // 4. Spinout if the kernel main exits
    panic("Spinning out now! (KERNEL)");
}

fn panic(msg: []const u8) noreturn {
    util.dbgPrintln("{s}", .{msg});
    while (true) {}
}
