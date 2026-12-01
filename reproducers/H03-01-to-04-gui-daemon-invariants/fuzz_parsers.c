#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int validate_utf8_char(unsigned char *untrusted_c) {
    int tails_count = 0;
    int total_size = 0;
    if (*untrusted_c <= 0x7F) {
        return 1;
    } else if (*untrusted_c >= 0xC2 && *untrusted_c <= 0xDF) {
        total_size = 2;
        tails_count = 1;
    } else switch (*untrusted_c) {
        case 0xE0:
            untrusted_c++;
            total_size = 3;
            if (*untrusted_c >= 0xA0 && *untrusted_c <= 0xBF) tails_count = 1;
            else return 0;
            break;
        case 0xE1: case 0xE2: case 0xE3: case 0xE4:
        case 0xE5: case 0xE6: case 0xE7: case 0xE8:
        case 0xE9: case 0xEA: case 0xEB: case 0xEC:
        case 0xEE: case 0xEF:
            total_size = 3;
            tails_count = 2;
            break;
        case 0xED:
            untrusted_c++;
            total_size = 3;
            if (*untrusted_c >= 0x80 && *untrusted_c <= 0x9F) tails_count = 1;
            else return 0;
            break;
        case 0xF0:
            untrusted_c++;
            total_size = 4;
            if (*untrusted_c >= 0x90 && *untrusted_c <= 0xBF) tails_count = 2;
            else return 0;
            break;
        case 0xF1: case 0xF2: case 0xF3:
            total_size = 4;
            tails_count = 3;
            break;
        case 0xF4:
            untrusted_c++;
            if (*untrusted_c >= 0x80 && *untrusted_c <= 0x8F) tails_count = 2;
            else return 0;
            break;
        default:
            return 0;
    }
    while (tails_count-- > 0) {
        untrusted_c++;
        if (!(*untrusted_c >= 0x80 && *untrusted_c <= 0xBF))
            return 0;
    }
    return total_size;
}

static void sanitize_string_from_vm(unsigned char *untrusted_s, int allow_utf8) {
    int utf8_ret;
    for (; *untrusted_s; untrusted_s++) {
        if (*untrusted_s >= 0x20 && *untrusted_s <= 0x7E)
            continue;
        if (allow_utf8 && *untrusted_s >= 0x80) {
            utf8_ret = validate_utf8_char(untrusted_s);
            if (utf8_ret > 0) {
                untrusted_s += utf8_ret - 1;
                continue;
            }
        }
        *untrusted_s = '_';
    }
}

static void fuzz_metadata_line(const char *input, size_t len) {
    char vmname[32] = {0};
    char line[256];
    char key[256] = {0};
    char value[256] = {0};
    if (len >= sizeof(line)) len = sizeof(line) - 1;
    memcpy(line, input, len);
    line[len] = '\0';
    if (strlen(line) == 0) return;
    if (line[strlen(line) - 1] != '\n') return;
    line[strlen(line) - 1] = 0;
    if (strcmp(line, "") == 0 || strcmp(line, "{") == 0 || strcmp(line, "}") == 0) return;
    if (sscanf(line, "\"%[A-Za-z0-9_-]\":%[\"A-Za-z0-9_-]", key, value) != 2) return;
    if (strcmp(key, "vmname") == 0) {
        int vlen = (int)strlen(value);
        if ((vlen >= 32 + 2) || (vlen < 2) || (value[0] != '"') || (value[vlen - 1] != '"'))
            return;
        strncpy(vmname, value + 1, strlen(value) - 2);
        return;
    }
    unsigned long dummy = 0;
    (void)sscanf(value, "%lu", &dummy);
}

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
    unsigned char *buf = malloc(size + 1);
    if (!buf) return 0;
    memcpy(buf, data, size);
    buf[size] = 0;
    sanitize_string_from_vm(buf, 1);
    memcpy(buf, data, size);
    buf[size] = 0;
    sanitize_string_from_vm(buf, 0);
    free(buf);
    fuzz_metadata_line((const char *)data, size);
    return 0;
}
