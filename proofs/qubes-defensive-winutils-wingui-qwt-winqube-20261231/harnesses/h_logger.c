/*
 * Source-bound test for VchanLogger() of qubes-windows-utils (src/vchan-common.c) and XcLogger() of
 * qubes-gui-agent-windows (gui-agent/capture.c). verify.sh cuts both functions out of the files at the base
 * commit and at the patched commit (SRC_VCHAN_INC, SRC_XC_INC).
 *
 * Both functions format the message of a logging callback into a buffer and pass the buffer to _LogFormat().
 * The model of _LogFormat() records the format string that it gets. A format string that holds conversions but
 * comes with no arguments makes the C runtime of Windows read arguments that were never passed, so the model does
 * not render it. It only notes it in g_unsafe.
 *
 * Run:  ./h_logger CASE      (one case per process)
 */
#include "winshim.h"

typedef int XENCONTROL_LOG_LEVEL;

static int g_calls;
static int g_unsafe;
static wchar_t g_format_seen[1024];
static wchar_t g_logged[1024];

static HRESULT StringCbVPrintfW(WCHAR *dest, size_t cb, const WCHAR *format, va_list args)
{
    vswprintf(dest, cb / sizeof(WCHAR), format, args);
    return 0;
}

static void _LogFormat(int level, BOOL raw, const char *function, const WCHAR *format, ...)
{
    va_list args;

    (void)level; (void)raw; (void)function;
    g_calls++;
    wcsncpy(g_format_seen, format, ARRAYSIZE(g_format_seen) - 1);
    if (wcscmp(format, L"%s") == 0)
    {
        va_start(args, format);
        wcsncpy(g_logged, va_arg(args, const WCHAR *), ARRAYSIZE(g_logged) - 1);
        va_end(args);
    }
    else if (wcschr(format, L'%'))
        g_unsafe = 1;
    else
        wcsncpy(g_logged, format, ARRAYSIZE(g_logged) - 1);
}

#include SRC_VCHAN_INC
#include SRC_XC_INC

static void call_vchan_logger(const wchar_t *format, ...)
{
    va_list args;

    va_start(args, format);
    VchanLogger(4, "test", format, args);
    va_end(args);
}

static void call_xc_logger(const wchar_t *format, ...)
{
    va_list args;

    va_start(args, format);
    XcLogger(4, "test", format, args);
    va_end(args);
}

static int check_percent_message(void (*logger)(const wchar_t *, ...))
{
    logger(L"Value: '%ls'", L"100%s%x%n");

    CHECK(g_calls == 1, "the message is logged once");
    CHECK(!g_unsafe, "the message is not used as a format string");
    CHECK(wcscmp(g_logged, L"Value: '100%s%x%n'") == 0, "the logged text is the message, with its percent signs");
    return harness_finish();
}

static int check_plain_message(void (*logger)(const wchar_t *, ...))
{
    logger(L"domain %d port %d", 3, 7);

    CHECK(g_calls == 1, "the message is logged once");
    CHECK(!g_unsafe, "the message is not used as a format string with conversions");
    CHECK(wcscmp(g_logged, L"domain 3 port 7") == 0, "the logged text is the formatted message");
    return harness_finish();
}

static int case_vchan_percent(void) { return check_percent_message(call_vchan_logger); }
static int case_xc_percent(void) { return check_percent_message(call_xc_logger); }
static int case_vchan_plain(void) { return check_plain_message(call_vchan_logger); }
static int case_xc_plain(void) { return check_plain_message(call_xc_logger); }

static const struct harness_case cases[] = {
    { "vchan_percent", case_vchan_percent },
    { "xc_percent", case_xc_percent },
    { "vchan_plain", case_vchan_plain },
    { "xc_plain", case_xc_plain },
};

HARNESS_MAIN(cases)
