const std = @import("std");
const elf = std.elf;

pub const max_segments = 12;
pub const ElfInfo = struct {
    alloc: std.mem.Allocator,
    copy_cmds: []ElfCopyCmd,
    entry_point: u64,

    const Self = @This();
    pub fn print(self: *const Self, alloc: std.mem.Allocator) 
        !std.ArrayList(u8) {
        var string = try std.ArrayList(u8).initCapacity(alloc, 256);
        var text_buffer: [256]u8 = undefined;
        const entry_text = try std.fmt.bufPrint(&text_buffer, 
            "ELF: Entry: {}\r\n", .{self.entry_point});
        try string.appendSlice(alloc, entry_text);
        for (self.copy_cmds) |copy_cmd| {
            const cmd_text = try std.fmt.bufPrint(&text_buffer, 
                "ELF: Copy {} bytes @ {*} to {} bytes @ {*}\r\n", .{
                copy_cmd.src.len, copy_cmd.src.ptr,
                copy_cmd.dst.len, copy_cmd.dst.ptr});
            try string.appendSlice(alloc, cmd_text);
        }
        return string;

    }
    pub fn deinit(self: *const Self) void {
        self.alloc.free(self.copy_cmds);
    }
};

pub const ElfCopyCmd = struct {
    dst: []u8,
    src: []const u8,

    const Self = @This();

    pub fn memcpy(self: *Self) void {
        std.debug.assert(self.dst.len >= self.src.len);
        @memset(self.dst, 0);
        for (0..self.src.len) |index| {
            self.dst[index] = self.src[index];
        }
    }
};

pub fn parseElf(alloc: std.mem.Allocator, elf_buffer: []const u8) !ElfInfo {
    var info: ElfInfo = undefined;
    // Make sure we have at least a header
    if (elf_buffer.len < @sizeOf(std.elf.Elf64_Ehdr)) return error.InvalidELF;

    // Parse and make sure we have a valid header
    const ehdr: *const std.elf.Elf64_Ehdr = @ptrCast(@alignCast(elf_buffer.ptr));
    if (!std.mem.eql(u8, ehdr.e_ident[0..4], std.elf.MAGIC))
        return error.InvalidELF;
    if (ehdr.e_ident[std.elf.EI_CLASS] != std.elf.ELFCLASS64)
        return error.Not64Bit;

    // Get entry point
    info.entry_point = ehdr.e_entry;

    // Extract program headers
    if (ehdr.e_phentsize != 56) return error.Not64Bit;
    var program_headers: []const elf.Elf64.Phdr = undefined;
    program_headers.len = ehdr.e_phnum;
    program_headers.ptr = @ptrCast(@alignCast(&elf_buffer[ehdr.e_phoff]));

    info.copy_cmds = try alloc.alloc(ElfCopyCmd, program_headers.len);

    for (0..program_headers.len) |index| {
        const program_header = program_headers[index];
        var copy_cmd = &info.copy_cmds[index];

        copy_cmd.src.ptr = @ptrCast(&elf_buffer[program_header.offset]);
        copy_cmd.src.len = program_header.filesz;
        copy_cmd.dst.ptr = @ptrFromInt(program_header.vaddr);
        copy_cmd.dst.len = program_header.memsz;
    }
    return info;
}

