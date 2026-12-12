const std = @import("std");
const com = @import("com");

const util = @import("util.zig");
const page = @import("page.zig");
const bootstrap = @import("bootstrap.zig");
const memory = @import("memory.zig");

pub const KernelState = struct {
    acpi: memory.AddressChunk,
    memories: []memory.AddressChunk,
    pml4: *align(page.page_size) page.PageTable,

    const Self = @This();
    pub fn printState(self: *const Self) void {
        for (self.memories) |chunk| {
            util.dbgPrintln("(MEMORY)(ptr={*}, pages={})", .{chunk.ptr, chunk.len});
        }
    }
};


pub fn kmain(bssalloc: *std.mem.Allocator, bootinfo: *const com.BootInfo) !void {
    util.dbgPrintln("Entering kernel main", .{});
    defer util.dbgPrintln("Leaving kernel main", .{});

    // Map in my own virtual memory for the kernel
    util.dbgPrintln("BOOTSTRAP: Creating a temporary stack page alloc", .{});
    const palloc = page.PageAlloc.initFromAlloc(bssalloc);
    util.dbgPrintln("BOOTSTRAP: Creating a pml4 table", .{});
    const pml4 = try page.PageTable.initEmpty(palloc);
    util.dbgPrintln("BOOTSTRAP: Mapping myself into pml4", .{});
    try memory.mapKernel(palloc, pml4);
    util.dbgPrintln("BOOTSTRAP: Swapping to vmm", .{});
    page.loadPML4(pml4);


    // Get the actual kernel allocator ready
    const memories = try memory.getUsableMemory(bssalloc.*, bootinfo);
    const acpi = try memory.getACPI(bootinfo);
    const state = KernelState {
        .memories = memories,
        .acpi = acpi,
        .pml4 = pml4,
    };
    state.printState();

    const vmap_base = 5 * 1024 * 1024; // 5 mib

    var virtual_region: memory.AddressChunk = undefined;
    virtual_region.ptr = @ptrFromInt(vmap_base);
    virtual_region.len = 1;
    for (state.memories) |mem| {
        if (mem.len != virtual_region.len) continue;
        util.dbgPrintln("I found a {}pgr area ptr={*}", .{mem.len, mem.ptr});
        try memory.mapAddresses(palloc, pml4, virtual_region, mem);
        break;
    }
    util.dbgPrintln("I mapped the region at ptr={*}", .{virtual_region.ptr});
    @memset(&virtual_region[0], 3);
    util.dbgPrintln("I accessed the region [66]={}", .{virtual_region[0][66]});
}
