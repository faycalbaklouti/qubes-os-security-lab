#ifndef QUBES_UTIL_PURE_H
#define QUBES_UTIL_PURE_H
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

struct QubesSlice {
    const uint8_t *pointer;
    size_t length;
};

enum QubeNameValidationError {
    QUBE_NAME_OK = 0,
    QUBE_NAME_EMPTY = -1,
};

bool qubes_pure_code_point_safe_for_display(uint32_t code_point);
bool qubes_pure_string_safe_for_display(const char *untrusted_str, size_t line_length);
size_t qubes_pure_sanitize_string_safe_for_display(const char *untrusted_str, char *result, size_t max_line_length);
enum QubeNameValidationError qubes_pure_is_valid_qube_name(const struct QubesSlice untrusted_str);
int qubes_pure_parse_nonneg_ll(const char *untrusted_str, long long *out);

static inline struct QubesSlice qubes_pure_buffer_init_from_nul_terminated_string(const char *str) {
    if (str == NULL)
        abort();
    return (struct QubesSlice){.pointer = (const uint8_t *)str, .length = strlen(str)};
}
#endif
