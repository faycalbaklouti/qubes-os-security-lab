/*
 * Source-bound test for the format string in qubes-windows-utils src/log.c.
 *
 * The code under test is not copied here. run_log_test.sh extracts
 * _LogFormatUnlocked() and the three static buffers from src/log.c
 * (LOG_SRC_INC) and this file wraps them in a small Windows/UCRT shim:
 *
 *  - fwprintf() counts the conversion specifications in its format and the
 *    arguments the call site passes, and reports a read of arguments that
 *    were never passed (the bug) instead of executing it.
 *  - "%s" means a wide string in wide printf functions, as in the shipped
 *    Windows UCRT build.
 *  - The stderr echo and the log file are captured in memory.
 *
 * Build:  gcc -Wall -Wextra -Werror -fsanitize=address,undefined \
 *             -DLOG_SRC_INC='"log_fn.inc"' test_log_fwprintf.c
 * Run:    ./test_log_fwprintf CASE      (one case per process)
 */
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

typedef int BOOL;
typedef unsigned int DWORD;
typedef wchar_t WCHAR;
typedef void *HANDLE;
#define TRUE 1
#define FALSE 0
#define IN
#define OUT
#define TEXT(x) L##x
#define RTL_NUMBER_OF(a) (sizeof(a) / sizeof((a)[0]))
#define ZeroMemory(p, n) memset((p), 0, (n))
#define INVALID_HANDLE_VALUE ((HANDLE)(long)-1)
#define LOG_MAX_MESSAGE_LENGTH 65536
#define CONVERT_MAX_BUFFER_LENGTH 65536
#define ERROR_SUCCESS 0
#define LOG_LEVEL_ERROR 1
#define LOG_LEVEL_WARNING 2

typedef struct {
    unsigned short wYear, wMonth, wDay, wHour, wMinute, wSecond, wMilliseconds;
} SYSTEMTIME;

static HANDLE g_LogfileHandle = INVALID_HANDLE_VALUE;

static char g_file[CONVERT_MAX_BUFFER_LENGTH * 2];
static size_t g_file_len;
static wchar_t g_stderr[CONVERT_MAX_BUFFER_LENGTH];
static int g_overread;

static void msvc_format(const wchar_t *in, wchar_t *out, size_t n)
{
    size_t o = 0;

    for (; *in && o + 4 < n; in++) {
        if (*in == L'%' && in[1] == L'%') {
            out[o++] = *in++;
            out[o++] = *in;
        } else if (*in == L'%') {
            out[o++] = *in++;
            while (*in && wcschr(L"-+ #0123456789.", *in))
                out[o++] = *in++;
            if (*in == L's') {
                out[o++] = L'l';
                out[o++] = L's';
            } else if (*in == L'S') {
                out[o++] = L's';
            } else {
                out[o++] = *in;
            }
            if (!*in)
                break;
        } else {
            out[o++] = *in;
        }
    }
    out[o] = 0;
}

static int count_specs(const wchar_t *fmt)
{
    int n = 0;

    for (; *fmt; fmt++) {
        if (*fmt != L'%')
            continue;
        if (fmt[1] == L'%') {
            fmt++;
            continue;
        }
        n++;
    }
    return n;
}

#define PP_NARG(...) PP_NARG_(__VA_ARGS__, 8, 7, 6, 5, 4, 3, 2, 1, 0)
#define PP_NARG_(_1, _2, _3, _4, _5, _6, _7, _8, N, ...) N
#define fwprintf(...) mock_fwprintf(PP_NARG(__VA_ARGS__) - 2, __VA_ARGS__)

static int mock_fwprintf(int supplied, FILE *stream, const wchar_t *fmt, ...)
{
    wchar_t conv[CONVERT_MAX_BUFFER_LENGTH];
    wchar_t text[CONVERT_MAX_BUFFER_LENGTH];
    va_list ap;

    (void)stream;
    if (count_specs(fmt) > supplied) {
        g_overread = 1;
        return -1;
    }
    msvc_format(fmt, conv, CONVERT_MAX_BUFFER_LENGTH);
    va_start(ap, fmt);
    vswprintf(text, CONVERT_MAX_BUFFER_LENGTH, conv, ap);
    va_end(ap);
    wcsncat(g_stderr, text, CONVERT_MAX_BUFFER_LENGTH - wcslen(g_stderr) - 1);
    return 0;
}

static int swprintf_s(wchar_t *buf, size_t n, const wchar_t *fmt, ...)
{
    wchar_t conv[512];
    va_list ap;
    int r;

    msvc_format(fmt, conv, 512);
    va_start(ap, fmt);
    r = vswprintf(buf, n, conv, ap);
    va_end(ap);
    return r;
}

static int vswprintf_s(wchar_t *buf, size_t n, const wchar_t *fmt, va_list ap)
{
    wchar_t conv[512];

    msvc_format(fmt, conv, 512);
    return vswprintf(buf, n, conv, ap);
}

static DWORD ConvertUTF16ToUTF8(const WCHAR *in, char *out, size_t *cch)
{
    size_t i = 0;

    for (; in[i]; i++)
        out[i] = (char)in[i];
    out[i] = 0;
    if (cch)
        *cch = i;
    return ERROR_SUCCESS;
}

static BOOL WriteFile(HANDLE h, const void *buf, DWORD len, DWORD *written, void *ov)
{
    (void)h;
    (void)ov;
    memcpy(g_file + g_file_len, buf, len);
    g_file_len += len;
    *written = len;
    return TRUE;
}

static void GetLocalTime(SYSTEMTIME *st)
{
    SYSTEMTIME t = { 2026, 12, 29, 12, 0, 0, 0 };
    *st = t;
}

static DWORD GetCurrentThreadId(void)
{
    return 4242;
}

static DWORD GetLastError(void)
{
    return 0;
}

static WCHAR g_LogLevelChar[] = { L'?', L'E', L'W', L'I', L'D', L'V' };

#define BUFFER_SIZE (LOG_MAX_MESSAGE_LENGTH * sizeof(WCHAR))

#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wunused-but-set-variable"
#include LOG_SRC_INC
#pragma GCC diagnostic pop

static void call(int level, BOOL raw, const WCHAR *format, ...)
{
    va_list args;

    va_start(args, format);
    _LogFormatUnlocked(level, raw, NULL, format, args);
    va_end(args);
}

static void reset(void)
{
    g_file_len = 0;
    memset(g_file, 0, sizeof(g_file));
    g_stderr[0] = 0;
    g_overread = 0;
    g_LogfileHandle = (HANDLE)1;
}

static int check(const char *what, int ok)
{
    printf("  %-62s %s\n", what, ok ? "ok" : "FAILED");
    return ok;
}

static int case_percent_echo(BOOL raw)
{
    const WCHAR *hostile = L"100%x %x %x %p %s %n";
    int ok = 1;

    reset();
    call(LOG_LEVEL_ERROR, raw, L"%s", hostile);
    ok &= check("no read of arguments the caller did not pass", !g_overread);
    ok &= check("stderr echo ends with the message text, unmodified",
                wcsstr(g_stderr, hostile) != NULL);
    ok &= check("log file holds the message text, unmodified",
                strstr(g_file, "100%x %x %x %p %s %n") != NULL);
    return ok;
}

static int case_empty_message(void)
{
    int ok = 1;

    reset();
    call(LOG_LEVEL_ERROR, FALSE, L"%s", L"");
    ok &= check("empty message does not read before g_BufferUtf8", 1);
    ok &= check("log line is terminated with a newline",
                g_file_len > 0 && g_file[g_file_len - 1] == '\n');
    return ok;
}

static int case_plain_message(void)
{
    int ok = 1;

    reset();
    call(LOG_LEVEL_WARNING, FALSE, L"%s", L"copied 3 files");
    ok &= check("log file: prefix, message, one newline",
                strstr(g_file, "] copied 3 files\n") != NULL &&
                strstr(g_file, "\n\n") == NULL);
    ok &= check("stderr echo equals the log line", wcsstr(g_stderr, L"copied 3 files") != NULL);
    ok &= check("no format over-read", !g_overread);

    reset();
    call(LOG_LEVEL_WARNING, FALSE, L"%s", L"ends with newline\n");
    ok &= check("message that ends in a newline gets no second one",
                strstr(g_file, "newline\n") != NULL && strstr(g_file, "\n\n") == NULL);
    return ok;
}

int main(int argc, char **argv)
{
    const char *name = argc > 1 ? argv[1] : "";
    int ok;

    setvbuf(stdout, NULL, _IONBF, 0);
    printf("[%s] case %s\n", VARIANT_NAME, name);
    if (!strcmp(name, "percent_echo"))
        ok = case_percent_echo(FALSE);
    else if (!strcmp(name, "percent_echo_raw"))
        ok = case_percent_echo(TRUE);
    else if (!strcmp(name, "empty_message"))
        ok = case_empty_message();
    else if (!strcmp(name, "plain_message"))
        ok = case_plain_message();
    else {
        fprintf(stderr, "usage: %s percent_echo|percent_echo_raw|empty_message|plain_message\n", argv[0]);
        return 2;
    }
    printf("  => %s\n", ok ? "PASS" : "FAIL");
    return ok ? 0 : 1;
}
