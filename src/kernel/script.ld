ENTRY(_start)

/* ELF header elements */
PHDRS {
    text     PT_LOAD FLAGS(5);
    rodata   PT_LOAD FLAGS(4);
    data     PT_LOAD FLAGS(6);
}

SECTIONS {
    /* Somewhere limine expects */
    . = 1M;

    __kernel_start = .;
    .text ALIGN(4K) : {
        KEEP(*(.multiboot))
        *(.text .text.*)
    } :text

    .rodata ALIGN(4K) : {
        *(.rodata .rodata.*)
    } :rodata

    .data ALIGN(4K) : {
        *(.data *.data.*)
    } :data

    .bss ALIGN(4K) : {
        __bss_start = .;
        *(COMMON)
        *(.bss .bss.*)
        __bss_end = .;

        . = ALIGN(16);
        __stack_start = .;
        *(.stack)
        . += 1M;
        __stack_end = .;
    } :data

    . = ALIGN(4K);
    __kernel_end = .;

    /DISCARD/ : {
        *(.eh_frame*)
        *(.note .note.*)
        *(.comment)
    }
}
