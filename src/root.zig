const std = @import("std");
const uefi = std.os.uefi;


pub fn main() uefi.Status {
    const con_out = uefi.system_table.con_out orelse return .unsupported;

    for (0..3) |_| {
        _ = con_out.outputString(&[_:0]u16{'h', 'i', '\r', '\n'}) catch {};
    }

    while (true) {
        asm volatile ("hlt");
    }
}
