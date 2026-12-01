OUTPUT_FORMAT("elf64-x86-64")
ENTRY(efi_main_entry)

SECTIONS {
    . = 0x0;

    .header : {
        /* DOS header 64 bytes */
        dos_header_start = .;
        SHORT(0x5a4d)
        . += 58;
        LONG(pe_header_start - dos_header_start)

        /* PE signature*/
        pe_header_start = .;
        LONG(0x00004550) /* LE */
        ASSERT((. - dos_header_start) == 64)

        /* COFF file header 20 bytes */
        _coff_file_header_start = .;
        SHORT(0x8664) /* IMAGE_FILE_MACHINE_AMD64 */
        SHORT(2)      /* Section count */
        LONG(0)       /* Timedatestamp */
        LONG(0)       /* *Symbol table */
        LONG(0)       /* Number of symbols */
        LONG(optional_header_end - optional_header_start)
        SHORT(0x0206) /* Characteristics */
        ASSERT((. - _coff_file_header_start) == 20)

        /* PE32+ 'optional' header 240 bytes */
        optional_header_start = .;
        SHORT(0x8664)       /* Magic number */
        BYTE(0)
        BYTE(0)
        LONG(_text_size)    /* Code size */
        LONG(_data_size)    /* Initialized data size */
        LONG(0)             /* Uninitialized data size */
        LONG(efi_main_entry - dos_header_start) /* RVA Entry point */
        LONG(_text_start - dos_header_start)    /* RVA Code base */

        QUAD(0)             /* ImageBase */
        LONG(0x1000)        /* SectionAlignment 4kib */
        SHORT(0) SHORT(0)   /* OS version */
        SHORT(0) SHORT(0)   /* Image version */
        SHORT(0) SHORT(0)   /* Subsystem version */
        LONG(0)             /* Win32 version */
        LONG(_image_end - dos_header_start) /* Image size */
        LONG(_header_end - dos_header)      /* Headers size */
        LONG(0)             /* Checksum */
        SHORT(10)           /* IMAGE_SUBSYSTEM_EFI_APPLICATION */
        SHORT(0)            /* DllCharacteristics */
        QUAD(0x100000)      /* Reserve stack size */
        QUAD(0x1000)        /* Size of stack commit */
        QUAD(0x100000)      /* Reserve heap size */
        QUAD(0x1000)        /* Size of heap commit */
        LONG(0)             /* Loader flags */
        LONG(16)            /* Number of RVA and sizes */
        . += 16 * 8         /* Data directories 0x0 */
        optional_header_end = .;
        ASSERT((optional_header_start - optional_header_end) == 240)

        /* Section table .text 40 bytes */
        LONG(0x7865742e)    /* .tex */
        LONG(0x00000074)    /* t\0\0\0 */
        LONG(_text_size)    /* Virtual size */
        LONG(_text_size - dos_header_start) /* Virtual address */
        LONG(_text_size)    /* Raw size */
        LONG(_text_size - dos_header_start) /* Raw data ptr */
        LONG(0) LONG(0)     /* Relocations, line nos */
        SHORT(0) SHORT(0)   /* Number of relocs */
        LONG(0x60000020)    /* Characteristics */

        /* Section table .data 40 bytes */
        LONG(0x7461642e)    /* .dat */
        LONG(0x00000001)    /* a\0\0\0 */
        LONG(_data_size)    /* Virtual size */
        LONG(_data_start - dos_header) /* Virtual adr */
        LONG(_data_size)    /* Raw size */
        LONG(_data_start - dos_header) /* RVA */
        LONG(0) LONG(0)
        SHORT(0) SHORT(0)
        LONG(0xc0000040)    /* Characteristics */

        ASSERT((. - optional_header_end) == 80)
    }
    . = ALIGN(0x1000);
    _header_end = .;

    _text_start = .;
    .text : {
        *(.text*)
    }
    . = ALIGN(0x1000);
    _text_size = . - _text_start;

    _data_start = .;
    .data : {
        *(.rodata*)
        *(.data*)
        *(.bss*)
        *(COMMON) /* What on earth is this? */
    }
    . = ALIGN(0x1000);
    _data_end = . - _data_start;

    _image_end = .;

    /DISCARD/ : {
        *(.comment)
        *(.note*)
        *(.eh_frame*)
        *(.got*)
        *(.plt*)
        *(.rela*)
    }
}
