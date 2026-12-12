const std = @import("std");
const com = @import("com");

const page = @import("page.zig");
const util = @import("util.zig");

// Allocators and such
pub const AddressChunk = []align(page.page_size) page.Page;

pub fn getUsableMemory(alloc: std.mem.Allocator, bootinfo: *const com.BootInfo) 
    ![]AddressChunk {
    var memories = try alloc.alloc(AddressChunk, bootinfo.regions.len);
    var memory_count: usize = 0;

    for (bootinfo.regions) |region| {
        if (region.kind != com.MemoryRegion.RegionKind.usable) continue;
        if (region.base == 0) continue; // No null
        var chunk: AddressChunk = undefined;
        chunk.len = region.length / page.page_size;
        chunk.ptr = @ptrFromInt(region.base);
        memories[memory_count] = chunk;
        memory_count += 1;
    }

    memories.len = memory_count;
    return memories;
}
pub fn getACPI(bootinfo: *const com.BootInfo) !AddressChunk {
    for (bootinfo.regions) |region| {
        if (region.kind == com.MemoryRegion.RegionKind.acpi_reclaimable) {
            var adrs: AddressChunk = undefined;
            adrs.len = region.length / page.page_size;
            adrs.ptr = @ptrFromInt(region.base);
            return adrs;
        }
    }
    return error.NoACPIFound;
}

extern const __kernel_start: u8;
extern const __kernel_end: u8;

pub fn mapKernel(palloc: page.PageAlloc, 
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

pub fn mapAddresses(palloc: page.PageAlloc, 
    pml4: *align(page.page_size) page.PageTable,
    virtual: AddressChunk, physical: AddressChunk) !void {
    if (virtual.len != physical.len) return error.DifferentAddressChunkSizes;

    for (0..virtual.len) |index| {
        const virtual_page: *align(page.page_size) page.Page = &virtual[index];
        const physical_page: *align(page.page_size) page.Page = &physical[index];

        try page.mapPage(palloc, pml4, virtual_page, physical_page);
    }
}
