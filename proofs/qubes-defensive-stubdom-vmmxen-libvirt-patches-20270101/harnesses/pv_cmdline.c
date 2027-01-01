/*
 * Runs the kernel command line check from the Xen patch 1014 on a fake
 * /proc/cmdline (the file named by FAKE_CMDLINE). The function caches its
 * answer, so each scenario runs in its own process.
 *
 * Scenarios: flag_present flag_absent reentrant cached_calls
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#include <stdbool.h>

typedef struct libxl__gc { int unused; } libxl__gc;
#define LOG(level, ...) do { fprintf(stderr, __VA_ARGS__); fputc('\n', stderr); } while (0)

static int cmdline_opens;

FILE *__real_fopen(const char *path, const char *mode);
FILE *__wrap_fopen(const char *path, const char *mode)
{
    if (strcmp(path, "/proc/cmdline") == 0) {
        path = getenv("FAKE_CMDLINE");
        cmdline_opens++;
    }
    return __real_fopen(path, mode);
}

#pragma GCC diagnostic push
/* The unmodified patch does not use its gc argument. */
#pragma GCC diagnostic ignored "-Wunused-parameter"
#include CMDLINE_FRAGMENT
#pragma GCC diagnostic pop

int main(int argc, char **argv)
{
    const char *s = argc > 1 ? argv[1] : "";
    libxl__gc gc = { 0 };
    bool enabled;
    int ok;

    if (strcmp(s, "flag_present") == 0) {
        enabled = libxl__is_insecure_pv_passthrough_enabled(&gc);
        ok = enabled;
    } else if (strcmp(s, "flag_absent") == 0) {
        enabled = libxl__is_insecure_pv_passthrough_enabled(&gc);
        ok = !enabled;
    } else if (strcmp(s, "reentrant") == 0) {
        /* Another caller is in the middle of splitting its own string. */
        char other[] = "alpha beta gamma";
        int seen = 1;
        char *tok = strtok(other, " ");

        (void)tok;
        enabled = libxl__is_insecure_pv_passthrough_enabled(&gc);
        while ((tok = strtok(NULL, " ")))
            seen++;
        ok = !enabled && seen == 3;
        printf("%s %s (other caller saw %d of 3 tokens)\n", ok ? "PASS" : "FAIL", s, seen);
        return !ok;
    } else if (strcmp(s, "cached_calls") == 0) {
        /* the second call has to answer from the cache, without the file */
        bool first = libxl__is_insecure_pv_passthrough_enabled(&gc);
        bool second = libxl__is_insecure_pv_passthrough_enabled(&gc);

        ok = !first && !second && cmdline_opens == 1;
        printf("%s %s (opened /proc/cmdline %d times for 2 calls)\n",
               ok ? "PASS" : "FAIL", s, cmdline_opens);
        return !ok;
    } else {
        fprintf(stderr, "unknown scenario '%s'\n", s);
        return 2;
    }
    printf("%s %s (enabled=%d)\n", ok ? "PASS" : "FAIL", s, enabled);
    return !ok;
}
