const std = @import("std");

const util = @import("util.zig");

pub const page_size = 4096;
pub const Page = [page_size]u8;

pub const PageAlloc = struct {
    pub const Error = error {
        NoMemory,
    };
    context: *anyopaque,
    allocPageFn: *const fn(*anyopaque) Error!*align(page_size) Page,

    const Self = @This();
    pub fn allocPage(self: *const Self) Error!*align(page_size) Page {
        return self.allocPageFn(self.context);
    }
    fn allocAllocPage(context: *anyopaque) Error!*align(page_size) Page {
        const alloc: *std.mem.Allocator = @ptrCast(@alignCast(context));
        const res = alloc.alignedAlloc(Page, .fromByteUnits(page_size), 1)
            catch {
            return Error.NoMemory;
        };

        return &res[0];
    }
    pub fn initFromAlloc(alloc: *std.mem.Allocator) Self {
        return Self {
            .allocPageFn = &allocAllocPage,
            .context = alloc,
        };
    }
};

pub const PageTableEntry = packed struct(u64) {
    present: bool,              // Is mapped in physical memory?
    writeable: bool,            // 1 = Read/Write 0 = Read only
    user_accessible: bool,      // 1 = User Mode  0 = Kernel only
    write_through: bool,        // Page level write through caching
    cache_disabled: bool,       // Page level cache disable
    accessed: bool,             // Set by the cpu when read / written
    dirty: bool,                // Set by the cpu when written
    pat: bool,                  // 0 = points to the next table 1 = huge page 2Mb 1 Gb
    global: bool,               // Prevents tlb flush on cr3 reload
    available_low: u3,          // Mine
    frame_no: u40,              // Physical frame number (4kb aligned >> 12)
    available_high: u11,        // Mine
    no_execute: bool,           // Prevents execution
    
    const Self = @This();
    pub fn initEmpty() Self {
        return Self {
            .present = false,
            .writeable = false,
            .user_accessible = false,
            .write_through = false,
            .cache_disabled = false,
            .accessed = false,
            .dirty = false,
            .pat = false,
            .global = false,
            .available_low = 0,
            .frame_no = 0,
            .available_high = 0,
            .no_execute = false,
        };
    }
    pub fn initAllPerm(frame_no: u40) Self {
        var self = Self.initEmpty();
        self.present = true;
        self.writeable = true;
        self.user_accessible = true;
        self.frame_no = frame_no;
        return self;
    }
    pub fn ptrToPfn(page: *const align(page_size) PageTable) u40 {
        const off = @intFromPtr(page);
        return @truncate(off >> 12);
    }
    pub fn pfnToPtr(no: u40) *align(page_size) PageTable {
        const adr = no << 12;
        return @ptrFromInt(adr);
    }
    pub fn dbgPrintln(self: *const Self) void {
        util.dbgPrintln("Pres:{} W:{} ~E:{} U:{} F:{}", .{
                self.present, self.writeable, self.no_execute,
                self.user_accessible, self.frame_no
        });
    }
};
pub const PageTable = struct {
    pub const entry_count = 512; // == page_size / @sizeOf(u64)
    entries: [entry_count]PageTableEntry,

    const Self = @This();
    pub fn dbgPrint(self: *const align(4096) Self) void {
        const frame_no = PageTableEntry.ptrToPfn(@ptrCast(self));
        util.dbgPrintln("(PAGE TABLE)Frame No = {}", .{frame_no});

        for (self.entries) |entry| {
            entry.dbgPrintln();
        }

    }
    pub fn initEmpty(palloc: PageAlloc) !*align(page_size) Self {
        const page = try palloc.allocPage();
        const pml4: *align(page_size) Self = @ptrCast(page);
        for (&pml4.entries) |*entry| {
            entry.* = PageTableEntry.initEmpty();
        }
        return pml4;
    }
    pub fn getEntry(pml4: *Self, palloc: PageAlloc, vadr: u64) !*PageTableEntry {
        if (!std.mem.isAligned(vadr, page_size))
            return error.InvalidPointerAlignment;
        // Get Page Directory Pointer Table
        const pml4_index: u9 = @truncate(vadr >> 39); //512gib
        const pml4_entry = &pml4.entries[pml4_index];
        if (!pml4_entry.present) {
            util.dbgPrintln("Creating page directory pointer table", .{});
            const pdpt = try initEmpty(palloc);
            pml4_entry.* = PageTableEntry.initAllPerm(
                PageTableEntry.ptrToPfn(pdpt));
        }
        const pdpt = PageTableEntry.pfnToPtr(pml4_entry.frame_no);

        // Get Page Directory Table
        const pdpt_index: u9 = @truncate(vadr >> 30); //gib
        const pdpt_entry = &pdpt.entries[pdpt_index];
        if (!pdpt_entry.present) {
            util.dbgPrintln("Creating page directory table", .{});
            const pdt = try initEmpty(palloc);
            pdpt_entry.* = PageTableEntry.initAllPerm(
                PageTableEntry.ptrToPfn(pdt));
        }
        const pdt = PageTableEntry.pfnToPtr(pdpt_entry.frame_no);

        // Get Page Table
        const pdt_index: u9 = @truncate(vadr >> 21); //2mib
        const pdt_entry = &pdt.entries[pdt_index];
        if (!pdt_entry.present) {
            util.dbgPrintln("Creating page table", .{});
            const pt = try initEmpty(palloc);
            pdt_entry.* = PageTableEntry.initAllPerm(
                PageTableEntry.ptrToPfn(pt));
        }
        const pt = PageTableEntry.pfnToPtr(pdt_entry.frame_no);

        // Const map the page
        const pt_index: u9 = @truncate(vadr >> 12); //4kib
        const pt_entry = &pt.entries[pt_index];

        return pt_entry;
    }
};

pub fn mapPage(palloc: PageAlloc,
    pml4: *align(page_size) PageTable, 
    virtual: *const align(page_size) Page, 
    physical: *const align(page_size) Page) !void {
    const vadr = @intFromPtr(virtual);
    const entry = try pml4.getEntry(palloc, vadr);

    const physical_frame_no = PageTableEntry.ptrToPfn(@ptrCast(physical));
    entry.frame_no = physical_frame_no;
    entry.present = true;
    entry.writeable = true;
    entry.user_accessible = true;
    entry.no_execute = false; // already set
}

pub extern fn loadPML4(pml4: *const align(4096) PageTable) 
    callconv(.c) void;



