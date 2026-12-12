const std = @import("std");

pub const elf = @import("parseElf.zig");

// Depends on util.s
extern fn _outb(port: u16, value: u8) callconv(.{ .x86_64_sysv = .{} }) void;
extern fn _inb(port: u16) callconv(.{ .x86_64_sysv = .{} }) u8;

pub fn dumb_puts(string: []const u8) void {
    const com1 = 0x3F8;
    for (string) |char| {
        _outb(com1, char);
    }
}
pub const MemoryRegion = struct {
    pub const RegionKind = enum {
        usable,
        acpi_reclaimable,
        reserved,
    };

    base: usize,
    length: usize,
    kind: RegionKind,
};
pub const BootInfo = struct {
    regions: []MemoryRegion,
    
    const Self = @This();
    pub fn clone(self: *const Self, alloc: std.mem.Allocator) !Self {
        const regions = try alloc.dupe(MemoryRegion, self.regions);
        return Self {
            .regions = regions,
        };
    }
};
