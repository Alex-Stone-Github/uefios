// This is a util library for serial port io used by larger zig project
.code64
.section .text

// fn _outb(port: u16, value: u8) callconv(.x86_64_sysv) void;
.global _outb
_outb:
    // Move to applicable registers(cannot directly deref di
    movw %di, %dx
    movb %sil, %al
    outb %al, %dx
    ret

// fn _inb(port: u16) callconv(.x86_64_sysv) u8;
.global _inb
_inb:
    // Move to applicable registers(cannot directly deref di
    movw %di, %dx
    xorl %eax, %eax
    inb %dx, %al
    ret
