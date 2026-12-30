/*
 * Source-bound test for GetArgument() in exec.c (qubes-windows-utils), cut out
 * of the file at the base commit and at the patched commit (SRC_INC).
 *
 * GetCommandLineW() returns a buffer that is exactly as long as the command
 * line, so that AddressSanitizer reports a read past its end.
 *
 * Run:  ./h_exec CASE      (one case per process: GetArgument() keeps state)
 */
#include "winshim.h"

static WCHAR *g_command_line;

static WCHAR *GetCommandLineW(void)
{
    return g_command_line;
}

#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wsign-compare"
#include SRC_INC
#pragma GCC diagnostic pop

static void set_command_line(const WCHAR *text)
{
    g_command_line = malloc((wcslen(text) + 1) * sizeof(WCHAR));
    wcscpy(g_command_line, text);
}

static int case_unquoted_without_arguments(void)
{
    set_command_line(L"Q:\\qubes-rpc-services\\file-receiver.exe");

    CHECK(GetArgument() == NULL, "an unquoted path with no arguments has no argument");
    return harness_finish();
}

static int case_unterminated_quote_without_arguments(void)
{
    set_command_line(L"\"Q:\\qubes-rpc-services\\file-receiver.exe");

    CHECK(GetArgument() == NULL, "a path with an opening quote only has no argument");
    return harness_finish();
}

static int case_quoted_without_arguments(void)
{
    set_command_line(L"\"C:\\Program Files\\Qubes Tools\\file-receiver.exe\"");

    CHECK(GetArgument() == NULL, "a quoted path with no arguments has no argument");
    return harness_finish();
}

static int case_empty_command_line(void)
{
    set_command_line(L"");

    CHECK(GetArgument() == NULL, "an empty command line has no argument");
    return harness_finish();
}

static int case_unquoted_with_arguments(void)
{
    PWSTR first, second;

    set_command_line(L"C:\\qwt\\file-receiver.exe one|two");
    first = GetArgument();
    second = GetArgument();

    CHECK(first && wcscmp(first, L"one") == 0, "the first argument is one");
    CHECK(second && wcscmp(second, L"two") == 0, "the second argument is two");
    CHECK(GetArgument() == NULL, "there is no third argument");
    return harness_finish();
}

static int case_quoted_with_arguments(void)
{
    PWSTR first;

    set_command_line(L"\"C:\\Program Files\\Qubes Tools\\file-receiver.exe\"  D:\\incoming");
    first = GetArgument();

    CHECK(first && wcscmp(first, L"D:\\incoming") == 0, "the argument after a quoted path is found");
    return harness_finish();
}

int main(int argc, char **argv)
{
    static const struct
    {
        const char *name;
        int (*run)(void);
    } cases[] = {
        { "unquoted_without_arguments", case_unquoted_without_arguments },
        { "unterminated_quote_without_arguments", case_unterminated_quote_without_arguments },
        { "quoted_without_arguments", case_quoted_without_arguments },
        { "empty_command_line", case_empty_command_line },
        { "unquoted_with_arguments", case_unquoted_with_arguments },
        { "quoted_with_arguments", case_quoted_with_arguments },
    };

    for (size_t i = 0; argc > 1 && i < ARRAYSIZE(cases); i++)
    {
        if (strcmp(argv[1], cases[i].name) == 0)
        {
            printf("[%s] case %s\n", VARIANT_NAME, cases[i].name);
            return cases[i].run();
        }
    }

    fprintf(stderr, "usage: %s CASE\n", argv[0]);
    return 2;
}
