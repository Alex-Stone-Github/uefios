#include <stdint.h>
#include <stdbool.h>
#include <Uefi.h>

#include "fmt.h"

void stall(void) {
    while (true);
}

EFI_STATUS efi_main_entry(EFI_HANDLE image_handle, 
        EFI_SYSTEM_TABLE *system_table) {

    struct Console console;
    console_create(&console, system_table);


    console_write(&console, "My own puts works!!\r\n");

    char int_buf[32];
    bufprint_uint(int_buf, sizeof int_buf, 69420);
    console_write(&console, "69420 = ");
    console_write(&console, int_buf);
    console_write(&console, "\r\nDid it work?\r\n");

    char b2[32];
    bufprint_str(b2, sizeof b2, "FROMBUFPRINT(there)\r\n");
    console_write(&console, b2);


    char b3[100];
    bufprintf(b3, sizeof b3, "PRINTF(%c = u)(a = %c)?\r\n", 'u', 'a');
    console_write(&console, b3);

    char another[100];
    bufprintf(another, sizeof another, "%d + %d %c %u\r\n", 2, 3, '=', 5);
    console_write(&console, another);

    console_write(&console, "Did it work again?\r\n");


    stall();
    return EFI_SUCCESS;
}

