/*
 * Typed replacement for the Log*() macros of winshim.h. Include it after winshim.h.
 *
 * On Windows the C runtime validates the format string of every log message at run time. A conversion that has no
 * type character ("%ll") makes it call the invalid parameter handler, and "%s" with an integer argument reads the
 * integer as a pointer. These macros check the same two things for each message that a case really logs, and count
 * the messages that fail in g_log_format_errors. It does not call the wide character functions of the C library,
 * so that it also works when the harness is built with -fshort-wchar. The check follows the type class of each argument
 * (__builtin_classify_type), so it is not a general printf checker: "%s" and "%p" need a pointer argument, the
 * integer conversions need an integer argument.
 */
#pragma once

#undef LogVerbose
#undef LogDebug
#undef LogInfo
#undef LogWarning
#undef LogError

static int g_log_format_errors;
static char g_log_format_error[256];

static inline int harness_in(const wchar_t *set, wchar_t c)
{
    for (; *set; set++)
    {
        if (*set == c)
            return 1;
    }
    return 0;
}

static inline void harness_note_format_error(const wchar_t *format, const char *why)
{
    size_t n = 0;

    if (g_log_format_errors++ != 0)
        return;
    for (; format[n] && n < 120; n++)
        g_log_format_error[n] = (char)format[n];
    snprintf(g_log_format_error + n, sizeof(g_log_format_error) - n, ": %s", why);
}

/* classes holds one character per argument: '1' to '4' for integer types, '5' for pointers */
static inline void harness_logc(int level, const wchar_t *format, const char *classes, ...)
{
    size_t arg = 0;

    (void)level;
    for (const wchar_t *p = format; *p; p++)
    {
        if (*p != L'%')
            continue;
        if (*++p == L'%')
            continue;
        while (harness_in(L"-+ #0", *p))
            p++;
        while ((*p >= L'0' && *p <= L'9') || *p == L'*' || *p == L'.')
            p++;
        while (harness_in(L"hlLzjtI", *p) || (*p >= L'0' && *p <= L'9'))
            p++;
        if (!*p || !harness_in(L"diouxXcCsSpeEfgGaAn", *p))
        {
            harness_note_format_error(format, "a conversion without a type character");
            return;
        }
        if (classes[arg] == 0)
        {
            harness_note_format_error(format, "a conversion without an argument");
            return;
        }
        if (harness_in(L"sSp", *p) && classes[arg] != '5')
            harness_note_format_error(format, "a pointer conversion with an integer argument");
        if (harness_in(L"diouxXcC", *p) && classes[arg] == '5')
            harness_note_format_error(format, "an integer conversion with a pointer argument");
        arg++;
    }
}

#define H_CLASS(x) ((char)('0' + __builtin_classify_type((x) + 0)))
#define H_N_(_0, _1, _2, _3, _4, _5, _6, N, ...) N
#define H_N(...) H_N_(0, ##__VA_ARGS__, 6, 5, 4, 3, 2, 1, 0)
#define H_CAT_(a, b) a##b
#define H_CAT(a, b) H_CAT_(a, b)
#define H_LIST0() 0
#define H_LIST1(a) H_CLASS(a), 0
#define H_LIST2(a, b) H_CLASS(a), H_CLASS(b), 0
#define H_LIST3(a, b, c) H_CLASS(a), H_CLASS(b), H_CLASS(c), 0
#define H_LIST4(a, b, c, d) H_CLASS(a), H_CLASS(b), H_CLASS(c), H_CLASS(d), 0
#define H_LIST5(a, b, c, d, e) H_CLASS(a), H_CLASS(b), H_CLASS(c), H_CLASS(d), H_CLASS(e), 0
#define H_LIST6(a, b, c, d, e, f) H_CLASS(a), H_CLASS(b), H_CLASS(c), H_CLASS(d), H_CLASS(e), H_CLASS(f), 0
#define H_LIST(...) H_CAT(H_LIST, H_N(__VA_ARGS__))(__VA_ARGS__)

#define LOG_CHECKED(level, format, ...) \
    harness_logc(level, L##format, (const char[]){ H_LIST(__VA_ARGS__) })
#define LogVerbose(format, ...) LOG_CHECKED(0, format, ##__VA_ARGS__)
#define LogDebug(format, ...) LOG_CHECKED(1, format, ##__VA_ARGS__)
#define LogInfo(format, ...) LOG_CHECKED(2, format, ##__VA_ARGS__)
#define LogWarning(format, ...) LOG_CHECKED(3, format, ##__VA_ARGS__)
#define LogError(format, ...) LOG_CHECKED(4, format, ##__VA_ARGS__)
