const std = @import("std");
const uefi = std.os.uefi;


const com = @import("com");
const parseElf = @import("parseElf.zig");

pub fn bootPrint(src: []const u8) !void {
    var good_enough: [1024]u8 = undefined;
    var fixed = std.heap.FixedBufferAllocator.init(&good_enough);
    const alloc = fixed.allocator();
    const string = try std.unicode.utf8ToUtf16LeAllocZ(alloc, src);

    const con_out = uefi.system_table.con_out orelse
        return error.NoConOut;
    _ = try con_out.outputString(string);
}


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


pub fn parseMemoryMap(mmap: *const uefi.tables.MemoryMapSlice,
    alloc_buffer: []com.MemoryRegion) ![]com.MemoryRegion {

    var current_region_len: usize = 0;

    var iter = mmap.iterator();
    while (iter.next()) |desc| {
        const size_bytes = desc.number_of_pages * 4096;
        const phys_start = desc.physical_start;
        const kind = switch (desc.type) {
            .acpi_reclaim_memory => com.MemoryRegion.RegionKind.acpi_reclaimable,
            .conventional_memory,
            .boot_services_code,
            .boot_services_data, => com.MemoryRegion.RegionKind.usable,
            .loader_code,
            .loader_data,
            .acpi_memory_nvs,
            .runtime_services_code,
            .runtime_services_data,
            .reserved_memory_type => com.MemoryRegion.RegionKind.reserved,
            else => com.MemoryRegion.RegionKind.reserved,
        };
        var region = &alloc_buffer[current_region_len];
        region.base = phys_start;
        region.length = size_bytes;
        region.kind = kind;
        current_region_len += 1;
    }
    return alloc_buffer[0..current_region_len];
}

fn loadFile(path: []const u8) ![]u8 {
    // Get uefi resources we will need
    const boot_services = uefi.system_table.boot_services orelse
        return error.NoBootServices;
    const loaded_image = (try boot_services.handleProtocol(
            uefi.protocol.LoadedImage,
            uefi.handle
    )) orelse return error.NoLoadedImageProtocol;
    const sfs = (try boot_services.handleProtocol(
            uefi.protocol.SimpleFileSystem,
            loaded_image.device_handle.?,
    )) orelse return error.NoSimpleFSProtocol;

    // Query the fs root
    const root_dir = try sfs.openVolume();
    defer _ = root_dir.close() catch {};

    // Get the file
    var pathbuf: [1024]u8 = undefined;
    var fixed = std.heap.FixedBufferAllocator.init(&pathbuf);
    const alloc = fixed.allocator();
    const sfs_path = try std.unicode.utf8ToUtf16LeAllocZ(alloc, path);
    const file = try root_dir.open(sfs_path, .read, .{});
    defer _ = file.close() catch {};

    // Get the filesize
    var info_buf: [256]u8 align(@alignOf(uefi.protocol.File.Info.File)) = undefined;
    const file_info = try file.getInfo(.file, &info_buf);
    const file_size: usize = @intCast(file_info.file_size);

    // Allocate the memory for the read
    const file_memory = try boot_services.allocatePool(.loader_data, file_size);
    _ = try file.read(file_memory);

    return file_memory;
}



pub fn bootup() !void {
    for (0..3) |_| {
        try bootPrint("BOOT: Hi there 3 times dbg!\r\n");
    }
    const boot_services = uefi.system_table.boot_services orelse
        return error.NoBootServices;

    // Load the kernel into memory
    try bootPrint("BOOT: I am about to load the kernel from disk!\r\n");
    const kernel_mem = try loadFile("\\kernel.elf");
    var info_buffer: [512]u8 = undefined;
    const out_string = try std.fmt.bufPrint(&info_buffer, 
        "BOOT: kernel @ {*} size is {}\r\n", .{
        kernel_mem.ptr, kernel_mem.len,
    });
    try bootPrint(out_string);

    const magic_print = try std.fmt.bufPrint(&info_buffer,
        "BOOT: magic = #{c}{c}{c}{c}#\r\n", .{
            kernel_mem[0],
            kernel_mem[1],
            kernel_mem[2],
            kernel_mem[3],
    });
    try bootPrint(magic_print);

    var enough: [4096]u8 = undefined;
    var fixed = std.heap.FixedBufferAllocator.init(&enough);
    const alloc = fixed.allocator();
    const elf_info = try parseElf.parseElf(alloc, kernel_mem);
    const string = try elf_info.print(fixed.allocator());
    try bootPrint(string.items);

    for (elf_info.copy_cmds) |*copy_cmd| {
        const page_size = 4096;
        const page_count = copy_cmd.dst.len / page_size + 
            @intFromBool(copy_cmd.dst.len % page_size != 0);

        var text_buffer: [1024]u8 = undefined;
        const inf = try std.fmt.bufPrint(&text_buffer, 
            "BOOT: PageCnt: {}, adr: {*}\r\n", .{
            page_count, copy_cmd.dst.ptr
        });
        try bootPrint(inf);

        const status = boot_services._allocatePages(.address, .loader_data, 
            page_count, @ptrCast(@constCast(&copy_cmd.dst.ptr)));

        const stat = try std.fmt.bufPrint(&text_buffer, 
            "BOOT: Allocate Status: {} Adr: {*} DSTLEN: {} > SRCLEN {}\r\n", .{
            status, copy_cmd.dst.ptr, copy_cmd.dst.len, copy_cmd.src.len
        });
        try bootPrint(stat);

        copy_cmd.memcpy();
    }

    // Leave boot services
    try bootPrint("BOOT: I am about to leave boot services!\r\n");
    var region_buffer: [256]com.MemoryRegion = undefined;
    var regions: []com.MemoryRegion = undefined;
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
    com.dumb_puts("BOOT: I successfully left boot services\r\n");
    com.dumb_puts("BOOT: Attempting to start kernel\r\n");


    // Call the kernel
    const boot_info = com.BootInfo {
        .regions = regions,
    };
    const kernel_entry: *const fn(*const com.BootInfo) 
        callconv(.{ .x86_64_sysv = .{} }) void
        = @ptrFromInt(elf_info.entry_point);
    kernel_entry(&boot_info);
    
    com.dumb_puts("BOOT: Kernel Finished. I am now spinning out\r\n");
    while (true) {}
}

pub fn main() uefi.Status {

    bootup() catch return .unsupported;

    while (true) {
        asm volatile ("hlt");
    }
}
