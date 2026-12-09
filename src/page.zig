const std = @import("std");

pub const page_size = 4096;
pub const Page = [page_size]u8;

pub const PageAlloc = struct {
    context: *anyopaque,
    allocPageFn: *const fn(*anyopaque) ?*align(page_size) Page,

    const Self = @This();
    pub fn allocPage(self: *const Self) ?*align(page_size) Page {
        return self.allocPageFn(self.context);
    }
    fn allocAllocPage(alloc: *std.mem.Allocator) ?*align(page_size) Page{
        return alloc.alignedAlloc(Page, page_size, 1);
    }
    pub fn initFromAlloc(alloc: *std.mem.Allocator) Self {
        return Self {
            .context = alloc,
            .allocPageFn = @ptrCast(allocAllocPage),
        };
    }
};

pub const PageTableEntry = packed struct(u64) {
    present: bool,
    writeable: bool,
    user_accessible: bool,
    write_through: bool,
    cache_disabled: bool,
    accessed: bool,
    dirty: bool,
    pat: bool,
    global: bool,
    available: u3,

    frame_address: u40,
    available_high: u7,
    protection_key: u4,
    no_execute: bool,
};
pub const PageTable = struct {
    pub const entry_count = 512; // == page_size / @sizeOf(u64)
    entries: [entry_count]PageTableEntry,
};

/// Instead of passing in an allocator, pass the next page that will be used in
/// the next parameter. The function returns true if it used the next page.
fn mapPage(pml4: *align(page_size) PageTable, 
    virtual: *const align(page_size) Page, 
    physical: *const align(page_size) Page,
    palloc: PageAlloc) !void {
    //const page = palloc.allocPage() orelse return error.PageAllocFailed;
    _ = palloc;
    _ = pml4;
    _ = virtual;
    _ = physical;
}
