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

fn putchar(char: u8) void {
    _ = char;
}

pub fn main() uefi.Status {

    for (0..3) |_| {
        _ = dbg("Hi there!\r\n") catch {};
    }

    // Exit boot services then print
    //uefi.system_table.exi
    
    _outb(0x3F8, 'B'); // dubmest way to get a char out
    _outb(0x3F8, 'A'); // dubmest way to get a char out
    _outb(0x3F8, 'D'); // dubmest way to get a char out
    _outb(0x3F8, '!'); // dubmest way to get a char out

    _ = dbg("No Way!\r\n") catch {};

    while (true) {
        asm volatile ("hlt");
    }
}
