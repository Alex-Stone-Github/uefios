// This is a util library for serial port io used by larger zig project
.code64
.section .text

// void _putchar(char c);
.set COM1, 0x3F8
.global _putchar
_putchar:
    // Save (char c) into general purpose %r8b
    movb %dil, %r8b

    // Spin until the line is free
.wait_tx:
    movw $(COM1 + 5), %dx // Line status port no
    inb %dx, %al          // Read the status from ports[%dx]
    testb $0x20, %al      // [0x20] != 0 means, there is room
    jz .wait_tx           // Wait until uart is ready

    movw $COM1, %dx       // Data register
    movb %r8b, %al        // Restore character
    outb %al, %dx         // Write out the actual byte


