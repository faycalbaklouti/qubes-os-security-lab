/* Builds the real validate_utf8_char() and sanitize_string_from_vm() of
 * qubes-guid.
 *
 * Expected: base FAIL, fixed PASS. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "harness.h"

#include "validate_utf8_char.inc"
#include "sanitize_string_from_vm.inc"

struct utf8_case {
    const char *name;
    const char *str;
    int size; /* expected return of validate_utf8_char(), 0 for invalid */
};

static const struct utf8_case cases[] = {
    { "U+0080", "\xC2\x80", 2 },
    { "U+0800", "\xE0\xA0\x80", 3 },
    { "U+1F600", "\xF0\x9F\x98\x80", 4 },
    { "U+100000", "\xF4\x80\x80\x80", 4 },
    { "U+10FFFF", "\xF4\x8F\xBF\xBF", 4 },
    { "above U+10FFFF", "\xF4\x90\x80\x80", 0 },
    { "lead byte F5", "\xF5\x80\x80\x80", 0 },
    { "truncated F4 sequence", "\xF4\x80\x80", 0 },
    { "surrogate", "\xED\xA0\x80", 0 },
};

static void case_validate(void)
{
    unsigned i;

    for (i = 0; i < sizeof(cases) / sizeof(cases[0]); i++) {
        unsigned char buf[16];
        int size;

        strcpy((char *) buf, cases[i].str);
        size = validate_utf8_char(buf);
        CHECK(size == cases[i].size, "%s: validate_utf8_char() returned %d, expected %d",
              cases[i].name, size, cases[i].size);
    }
}

static void case_sanitize(void)
{
    unsigned i;

    for (i = 0; i < sizeof(cases) / sizeof(cases[0]); i++) {
        unsigned char buf[16] = "A";
        int kept;

        strcat((char *) buf, cases[i].str);
        strcat((char *) buf, "B");
        sanitize_string_from_vm(buf, 1);
        kept = buf[1] == (unsigned char) cases[i].str[0];
        CHECK(kept == (cases[i].size > 0),
              "%s: title kept=%d, expected %d", cases[i].name, kept,
              cases[i].size > 0);
    }
}

int main(void)
{
    int failed = 0;

    failed |= run_case("validate_utf8_char() sizes", case_validate);
    failed |= run_case("window titles keep valid characters", case_sanitize);
    return failed;
}
