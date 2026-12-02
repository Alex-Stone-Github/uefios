#include "fmt.h"

#include <stdint.h>
#include <stdarg.h>
#include <string.h>

size_t strlen(const char *origin) {
    size_t len = 0;
    for (; *origin != '\0'; origin ++) len ++;
    return len;
}
void *memset(void *origin, int32_t value, size_t size) {
    for (size_t i = 0; i < size; i ++)
        ((char*)origin)[i] = value;
    return origin;
}

void console_create(struct Console *console, EFI_SYSTEM_TABLE *system_table) {
    console->system_table = system_table;
}
void console_write(struct Console *console, const char *origin) {
    constexpr size_t good_enough = 1024;
    wchar_t buffer[good_enough];
    size_t i = 0;
    for (; origin[i] != 0 || i == good_enough - 1; i ++)
        buffer[i] = ((unsigned char*)origin)[i];
    buffer[i++] = L'\0';

    console->system_table->ConOut->OutputString(
            console->system_table->ConOut, buffer);
}

char* bufprint_uint(char *dst, size_t max_len, uint64_t number) {
    const char* dst_end = dst + max_len;
    unsigned char buffer[32]; // 32 digit max
    memset(buffer, 11, sizeof buffer);
    size_t rev_digit_string_offset = 0;

    // 123 -> leaves 11 3 2 1 11 11 11 11 11
    //                      ^
    do {
        uint8_t popped_last_digit = number % 10; number /= 10;
        buffer[++rev_digit_string_offset] = popped_last_digit;
    } while (number != 0);

    // Print out buffer in reverse order
    size_t i = 0;
    while (true) {
        uint8_t next_digit = buffer[rev_digit_string_offset--];

        if (next_digit == 11) break;

        constexpr uint8_t magic = 48; // add to cvt to ascii
        unsigned char next_char = next_digit + magic;

        if (dst == dst_end) break;
        *(dst++) = next_char;
    }

    if (dst != dst_end) *dst = '\0';

    return dst;
}
char* bufprint_int(char *dst, size_t max_len, int64_t number) {
    if (max_len == 0) return dst;
    if (number < 0) {
        number *= -1;
        *(dst++) = '-';
        max_len --;
    }
    return bufprint_uint(dst, max_len, number);
}
char* bufprint_str(char *dst, size_t max_len, const char *src) {
    char* dst_end = dst + max_len;
    while ((*src != '\0') && (dst != dst_end))
        *(dst++) = *(src++);
    if (dst != dst_end) *dst = '\0';
    return dst;
}
char* bufprintf(char *dst, size_t max_len, const char *fmt, ...) {
    va_list args;
    va_start(args);

    int32_t count = 0;
    size_t i;
    for (i = 0; (fmt[i] != '\0') && (i != max_len); i ++) {
        bool is_placeholder = fmt[i] == '%' && fmt[i+1] != '\0';

        if (!is_placeholder) {
            *(dst++) = fmt[i]; 
            max_len --;
            continue; 
        }

        // We are dealing with a placeholder
        char placeholder_kind = fmt[++i];
        char* origin;
        switch (placeholder_kind) {
        case 'c':
            char character_buffer[] = {'\0', '\0'};
            character_buffer[0] = (char)va_arg(args, int32_t);
            origin = dst;
            dst = bufprint_str(dst, max_len, character_buffer);
            max_len -= (dst-origin); // skip
            break;
        case 's':
            origin = dst;
            dst = bufprint_str(dst, max_len, 
                (const char*)va_arg(args, const char*));
            max_len -= (dst-origin);
        case 'd':
            origin = dst;
            dst = bufprint_int(dst, max_len, (int32_t)va_arg(args, int32_t));
            max_len -= (dst-origin);
            break;
        case 'u':
            origin = dst;
            dst = bufprint_uint(dst, max_len, (uint32_t)va_arg(args, uint32_t));
            max_len -= (dst-origin);
            break;
        default:
            origin = dst;
            dst = bufprint_str(dst, max_len, "(BAD FORMAT)");
            max_len -= (dst-origin);
            break;
        }
    }
    if (i != max_len) *dst = '\0';
    return dst;
}
