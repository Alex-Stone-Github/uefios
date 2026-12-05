const std = @import("std");
const uefi = std.os.uefi;

pub fn dbg(src: []const u8) !void {
    var good_enough: [1024]u8 = undefined;
    var fixed = std.heap.FixedBufferAllocator.init(&good_enough);
    const alloc = fixed.allocator();
    const string = try std.unicode.utf8ToUtf16LeAllocZ(alloc, src);

    const con_out = uefi.system_table.con_out orelse
        return error.NoConOut;
    _ = try con_out.outputString(string);
}


extern fn _outb(port: u16, value: u8) callconv(.{ .x86_64_sysv = .{} }) void;
extern fn _inb(port: u16) callconv(.{ .x86_64_sysv = .{} }) u8;

pub fn allocateMemoryMapBuffer() ![]align(8) u8 {
    const boot_services = uefi.system_table.boot_services orelse
        return error.NoBootServices;

    // Get sizing info for a memory app
    const info = try boot_services.getMemoryMapInfo();

    // Allocate a buffer large enough for a memory map with a little extra
    const buffer_size = info.len * info.descriptor_size + 
        (4 * info.descriptor_size);

    return try uefi.pool_allocator.alignedAlloc(u8, std.mem.Alignment.@"8", 
        buffer_size);
}

const MemoryRegion = struct {
    const RegionKind = enum {
        usable,
        acpi_reclaimable,
        reserved,
    };

    base: usize,
    length: usize,
    kind: RegionKind,
};
const BootInfo = struct {
    regions: []MemoryRegion,
};

pub fn parseMemoryMap(mmap: *const uefi.tables.MemoryMapSlice,
    alloc_buffer: []MemoryRegion) ![]MemoryRegion {

    var current_region_len: usize = 0;

    var iter = mmap.iterator();
    while (iter.next()) |desc| {
        const size_bytes = desc.number_of_pages * 4096;
        const phys_start = desc.physical_start;
        const kind = switch (desc.type) {
            .acpi_reclaim_memory => MemoryRegion.RegionKind.acpi_reclaimable,
            .conventional_memory,
            .boot_services_code,
            .boot_services_data, => MemoryRegion.RegionKind.usable,
            .loader_code,
            .loader_data,
            .acpi_memory_nvs,
            .runtime_services_code,
            .runtime_services_data,
            .reserved_memory_type => MemoryRegion.RegionKind.reserved,
            else => MemoryRegion.RegionKind.reserved,
        };
        var region = &alloc_buffer[current_region_len];
        region.base = phys_start;
        region.length = size_bytes;
        region.kind = kind;
        current_region_len += 1;
    }
    return alloc_buffer[0..current_region_len];
}

fn dumb_puts(string: []const u8) void {
    const com1 = 0x3F8;
    for (string) |char| {
        if (char == '\n') _outb(com1, '\r');
        _outb(com1, char);
    }
}

pub fn bootup() !void {
    for (0..3) |_| {
        try dbg("Hi there 3 times dbg!\r\n");
    }
    const boot_services = uefi.system_table.boot_services orelse
        return error.NoBootServices;

    // Get and parse the memory map
    var region_buffer: [256]MemoryRegion = undefined;
    var regions: []MemoryRegion = undefined;
    const memmap_buffer = try allocateMemoryMapBuffer();
    while (true) { // Loop until we successfully leave
        const mmap = try boot_services.getMemoryMap(memmap_buffer);
        boot_services.exitBootServices(uefi.handle, mmap.info.key) catch 
            |err| switch (err) {
            error.InvalidParameter => continue,
            else => return err,
        };
        regions = try parseMemoryMap(&mmap, &region_buffer);
        break;
    }
    dumb_puts("Hi there, I successfully left boot services\n");

    var info_buffer: [256]u8 = undefined;
    const log = try std.fmt.bufPrint(&info_buffer, 
        "Found {} memory regions\n", .{regions.len});
    dumb_puts(log);

    while (true) {}
}

pub fn main() uefi.Status {

    bootup() catch return .unsupported;

    while (true) {
        asm volatile ("hlt");
    }
}
