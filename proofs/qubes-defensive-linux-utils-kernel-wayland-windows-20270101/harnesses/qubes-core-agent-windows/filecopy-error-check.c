/*
 * Checks for src/qubes-rpc-services/common/filecopy-error.c. The real source
 * file is compiled on Linux against the stand-in headers in win32-shim/.
 * FcReportError() ends the process, so each case runs in a child process.
 */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <fcntl.h>
#include <sys/wait.h>
#include <unistd.h>

#include FILECOPY_ERROR_SOURCE

/* A crash must not look like the exit status 1 that a case expects. */
const char *__asan_default_options(void);
const char *__asan_default_options(void) { return "detect_leaks=0:exitcode=77"; }
const char *__ubsan_default_options(void);
const char *__ubsan_default_options(void) { return "exitcode=78"; }

static int g_message_boxes;
static int g_callback_calls;
static BOOL g_callback_argument;

void *LocalFree(void *memory)
{
    (void)memory;
    return NULL;
}

DWORD FormatMessage(DWORD flags, const void *source, DWORD message_id, DWORD language_id, WCHAR *buffer,
                    DWORD size, va_list *arguments)
{
    (void)flags; (void)source; (void)message_id; (void)language_id; (void)buffer; (void)size; (void)arguments;
    return 0; /* no system text for this error */
}

int MessageBox(HWND window, const WCHAR *text, const WCHAR *caption, UINT type)
{
    (void)window; (void)text; (void)caption; (void)type;
    g_message_boxes++;
    return 0;
}

DWORD GetLastError(void) { return 0; }

static BOOL g_expect_callback;

/* FcReportError() ends with exit(1). This runs then, and turns the exit
 * status into 3 unless the dialog and the callback were used as expected. */
static void check_what_happened(void)
{
    int ok = g_message_boxes == 1 && g_callback_calls == (g_expect_callback ? 1 : 0) &&
             (!g_expect_callback || g_callback_argument == TRUE);
    if (!ok)
        _exit(3);
}

static void callback(IN BOOL error_occurred)
{
    g_callback_calls++;
    g_callback_argument = error_occurred;
}

/* A dialog with a progress bar is registered, as file-sender does. */
static int case_with_callback(void)
{
    g_expect_callback = TRUE;
    FcSetErrorCallback(NULL, callback);
    FcReportError(ERROR_BAD_ARGUMENTS, L"no file given");
    return 0; /* FcReportError() does not return */
}

/* No dialog is registered, as in qopen-in-vm, which never calls
 * FcSetErrorCallback(). */
static int case_without_callback(void)
{
    FcReportError(ERROR_BAD_ARGUMENTS, L"no file given");
    return 0;
}

struct test_case {
    const char *name;
    int (*run)(void);
};

static const struct test_case cases[] = {
    { "keep-error-with-callback-exits-with-1", case_with_callback },
    { "fix-error-without-callback-exits-with-1", case_without_callback },
};

int main(void)
{
    int failed = 0;
    for (size_t i = 0; i < sizeof(cases) / sizeof(cases[0]); i++) {
        fflush(stdout);
        pid_t pid = fork();
        if (pid < 0)
            return 2;
        if (pid == 0) {
            int null = open("/dev/null", O_WRONLY);
            dup2(null, STDERR_FILENO);
            atexit(check_what_happened);
            cases[i].run();
            _exit(0);
        }
        int status;
        if (waitpid(pid, &status, 0) != pid)
            return 2;
        int pass = WIFEXITED(status) && WEXITSTATUS(status) == 1;
        printf("CASE %s %s\n", cases[i].name, pass ? "PASS" : "FAIL");
        failed |= !pass;
    }
    return failed;
}
