#include <assert.h>
#include <stdint.h>
#include "Uefi.h"

static_assert(3 == 3, "What does this mean");

void efi_main_entry(void) {}

int32_t add(int32_t a, int32_t b) {
    return a + b;
}
