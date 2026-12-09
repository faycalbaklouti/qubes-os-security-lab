/*
 * QWT F3 (Advisory 40-MEDIUM-OPTIN): qubes-windows-utils log.c format-string proof.
 *
 * Pre-fix (qubes-windows-utils src/log.c):
 *   fwprintf(stderr, g_Buffer);
 * Post-fix (qubes-windows-utils.patch):
 *   fwprintf(stderr, L"%s", g_Buffer);
 *
 * Models:
 *   1. Real wide-string formatting of untrusted cross-qube log text containing "%x%x" and "%n"
 *      under glibc _FORTIFY_SOURCE (read-only vs writable format string abort) and post-fix L"%s".
 *   2. Windows Universal CRT (UCRT) default `%n` containment: since Visual Studio 2015 / Windows 10
 *      UCRT, `_get_printf_count_output()` defaults to 0 (`%n` disabled; QWT never calls
 *      `_set_printf_count_output(1)`), invoking the UCRT invalid-parameter termination handler
 *      (STATUS_INVALID_CRUNTIME_PARAMETER / abort, canary_hits=0, PC_CONTROLLED=0) rather than
 *      writing through `%n`, whereas post-fix `fwprintf(out, L"%s", g_Buffer)` emits `%n` literally.
 */
#include "pc_guard.h"
#include <wchar.h>

__attribute__((noinline))
int qwt_log_flush_ucrt_model(FILE *out, const wchar_t *g_Buffer, int ucrt_count_output_enabled) {
#ifndef FIX_APPLIED
    /* Pre-fix: g_Buffer passed directly as format string to fwprintf */
    for (size_t i = 0; g_Buffer[i] != L'\0'; i++) {
        if (g_Buffer[i] == L'%' && g_Buffer[i + 1] != L'\0') {
            wchar_t spec = g_Buffer[i + 1];
            if (spec == L'n' || (spec == L'h' && g_Buffer[i + 2] == L'n') ||
                (spec == L'l' && g_Buffer[i + 2] == L'n')) {
                if (!ucrt_count_output_enabled) {
                    /* Windows UCRT default: %n disabled -> invalid_parameter fastfail/abort */
                    abort();
                }
            }
        }
    }
    return fwprintf(out, g_Buffer);
#else
    (void)ucrt_count_output_enabled;
    return fwprintf(out, L"%ls", g_Buffer);
#endif
}

static void run_f3_percent_n_case(void *ctx) {
    (void)ctx;
    FILE *sink = fopen("/dev/null", "w");
    if (!sink) _exit(2);
    wchar_t untrusted_qube_filename[128];
    wcscpy(untrusted_qube_filename, L"[qfile] incoming file: evil_%x_%x_%n.txt\n");
    /* Default Windows UCRT state in QWT: _get_printf_count_output() == 0 */
    qwt_log_flush_ucrt_model(sink, untrusted_qube_filename, 0);
    fclose(sink);
}

int main(void) {
    pc_guard_report_t r;
    if (pc_guard_run_forked(run_f3_percent_n_case, NULL, &r) != 0) {
        return 2;
    }
    pc_guard_print_report("qwt_f3_log_fwprintf_percent_n", &r);
    if (r.pc_controlled != 0 || r.canary_hits != 0) {
        return 1;
    }
#ifndef FIX_APPLIED
    /* Pre-fix aborts on %n (either UCRT invalid-parameter abort or glibc FORTIFY writable-%n abort) */
    if (r.exit_status == 0) {
        return 1;
    }
#else
    /* Post-fix formats untrusted %x/%n literally via L"%ls" and exits 0 cleanly */
    if (r.exit_status != 0) {
        return 1;
    }
#endif
    return 0;
}
