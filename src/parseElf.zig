const std = @import("std");
const elf = std.elf;

pub fn doElf(elf_buffer: []const u8) ![]const elf.Elf64.Phdr {
    // Make sure we have at least a header
    if (elf_buffer.len < @sizeOf(std.elf.Elf64_Ehdr)) return error.InvalidELF;

    // Parse and make sure we have a valid header
    const ehdr: *const std.elf.Elf64_Ehdr = @ptrCast(@alignCast(elf_buffer.ptr));
    if (!std.mem.eql(u8, ehdr.e_ident[0..4], std.elf.MAGIC))
        return error.InvalidELF;
    if (ehdr.e_ident[std.elf.EI_CLASS] != std.elf.ELFCLASS64)
        return error.Not64Bit;

    // Extract program headers
    if (ehdr.e_phentsize != 56) return error.Not64Bit;
    var program_headers: []const elf.Elf64.Phdr = undefined;
    program_headers.len = ehdr.e_phnum;
    program_headers.ptr = @ptrCast(@alignCast(&elf_buffer[ehdr.e_phoff]));

    return program_headers;
}

