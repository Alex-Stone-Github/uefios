#pragma once

#include <stdarg.h>
#include <stddef.h>
#include <stdint.h>
#include <Uefi.h>

struct Console {
    EFI_SYSTEM_TABLE *system_table;
};
void console_create(struct Console *console, EFI_SYSTEM_TABLE *system_table);
void console_write(struct Console *console, const char *origin);


char* bufprint_uint(char *dst, size_t max_len, uint64_t number);
char* bufprint_int(char *dst, size_t max_len, int64_t number);
char* bufprintf(char *dst, size_t max_len, const char *fmt, ...);
char* bufprint_str(char *dst, size_t max_len, const char *src);
