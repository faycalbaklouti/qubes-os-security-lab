/*
 * Source-bound test for qrexec-agent.c (qubes-core-agent-windows):
 * InterceptRPCRequest() and ProcessAutostarts(), cut out of the file at the
 * base commit and at the patched commit (SRC_INC).
 *
 * The model replaces the registry, the service config file, the path helpers
 * of shlwapi and the process start. The service config file and the Autostart
 * value are scripted per case.
 *
 * Run:  ./h_qrexec_agent CASE      (one case per process)
 */
#include "winshim.h"

#define RPC_REQUEST_COMMAND L"QUBESRPC"
#define QREXEC_RPC_DEFINITION_DIR L"qubes-rpc"
#define QREXEC_RPC_HANDLER_DIR L"qubes-rpc-services"
#define REG_CONFIG_AUTOSTART_VALUE L"Autostart"
#define CFG_MODULE_MAX 200
#define GENERIC_READ 0x80000000u
#define FILE_SHARE_READ 1
#define OPEN_EXISTING 3
#define FILE_ATTRIBUTE_NORMAL 0x80
#define PATHCCH_ALLOW_LONG_PATHS 0x1

static const char *g_config_contents;
static const WCHAR *g_autostart_value;
static size_t g_autostart_length;
static WCHAR *g_started[8];
static int g_started_count;
static void *g_converted;

static DWORD GetRpcFile(OUT WCHAR *path, IN const WCHAR *rpcSubdir, IN const WCHAR *serviceFile)
{
    swprintf(path, MAX_PATH_LONG, L"C:\\%ls\\%ls", rpcSubdir, serviceFile);
    return ERROR_SUCCESS;
}

static HANDLE CreateFile(const WCHAR *path, DWORD access, DWORD share, void *security, DWORD disposition,
    DWORD attributes, HANDLE templ)
{
    (void)path; (void)access; (void)share; (void)security; (void)disposition; (void)attributes; (void)templ;
    return (HANDLE)&g_config_contents;
}

static BOOL CloseHandle(HANDLE handle)
{
    (void)handle;
    return TRUE;
}

static DWORD QioReadUntilEof(HANDLE file, void *buffer, DWORD size)
{
    size_t length = strlen(g_config_contents);

    (void)file;
    if (length > size)
        length = size;
    memcpy(buffer, g_config_contents, length);
    SetLastError(ERROR_SUCCESS); /* the end of the data is no error, as in qubes-windows-utils */
    return (DWORD)length;
}

/* Like the real one, it returns a buffer that the next call replaces. The buffer has no space to spare. */
static DWORD ConvertUTF8ToUTF16Static(const char *input, WCHAR **output, size_t *length)
{
    size_t n = strlen(input);
    WCHAR *buffer = malloc((n + 1) * sizeof(WCHAR));

    for (size_t i = 0; i <= n; i++)
        buffer[i] = (unsigned char)input[i];
    free(g_converted);
    g_converted = buffer;
    *output = buffer;
    if (length)
        *length = n;
    return ERROR_SUCCESS;
}

static BOOL PathIsRelative(const WCHAR *path)
{
    if (path[0] == L'\\')
        return FALSE;
    return !(iswalpha(path[0]) && path[1] == L':');
}

static WCHAR *PathGetArgs(WCHAR *path)
{
    BOOL quoted = FALSE;

    for (; *path; path++)
    {
        if (*path == L'"')
            quoted = !quoted;
        else if (*path == L' ' && !quoted)
            return path + 1;
    }
    return path;
}

static void PathRemoveArgs(WCHAR *path)
{
    WCHAR *args = PathGetArgs(path);

    if (*args && args > path)
        args[-1] = L'\0';
}

static BOOL PathUnquoteSpaces(WCHAR *path)
{
    size_t length = wcslen(path);

    if (length >= 2 && path[0] == L'"' && path[length - 1] == L'"')
    {
        memmove(path, path + 1, (length - 2) * sizeof(WCHAR));
        path[length - 2] = L'\0';
    }
    return TRUE;
}

static BOOL PathQuoteSpaces(WCHAR *path)
{
    size_t length = wcslen(path);

    if (!wcschr(path, L' '))
        return TRUE;
    memmove(path + 1, path, length * sizeof(WCHAR));
    path[0] = L'"';
    path[length + 1] = L'"';
    path[length + 2] = L'\0';
    return TRUE;
}

static HRESULT StringCchCopy(WCHAR *dest, size_t cch, const WCHAR *src)
{
    if (wcslen(src) + 1 > cch)
        return -1;
    wcscpy(dest, src);
    return 0;
}

static HRESULT StringCchCat(WCHAR *dest, size_t cch, const WCHAR *src)
{
    if (wcslen(dest) + wcslen(src) + 1 > cch)
        return -1;
    wcscat(dest, src);
    return 0;
}

static HRESULT StringCchCopyN(WCHAR *dest, size_t cch, const WCHAR *src, size_t count)
{
    if (count + 1 > cch)
        return -1;
    wcsncpy(dest, src, count);
    dest[count] = L'\0';
    return 0;
}

static DWORD CfgGetModuleName(WCHAR *moduleName, DWORD cch)
{
    (void)cch;
    wcscpy(moduleName, L"QrexecAgent");
    return ERROR_SUCCESS;
}

static DWORD CfgReadMultiString(const WCHAR *moduleName, const WCHAR *valueName, WCHAR *value, DWORD valueLength,
    BOOL *rootFallback)
{
    (void)moduleName; (void)valueName; (void)valueLength; (void)rootFallback;
    memcpy(value, g_autostart_value, g_autostart_length * sizeof(WCHAR));
    return ERROR_SUCCESS;
}

static DWORD CreateNormalProcessAsCurrentUser(WCHAR *commandLine, HANDLE *process)
{
    g_started[g_started_count++] = wcsdup(commandLine);
    *process = (HANDLE)&g_started_count;
    return ERROR_SUCCESS;
}

#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wsign-compare"
#include SRC_INC
#pragma GCC diagnostic pop

static DWORD intercept(const char *contents, WCHAR **commandLine)
{
    WCHAR request[] = L"QUBESRPC qubes.Test dom0";
    WCHAR *sourceDomain = NULL;
    DWORD status;

    g_config_contents = contents;
    *commandLine = NULL;
    status = InterceptRPCRequest(request, commandLine, &sourceDomain);
    free(sourceDomain);
    return status;
}

static int case_whitespace_only_config(void)
{
    WCHAR *commandLine;
    DWORD status = intercept("\r\n", &commandLine);

    CHECK(status == ERROR_INVALID_DATA, "a config file with only a line break fails with ERROR_INVALID_DATA");
    CHECK(commandLine == NULL, "no command line is returned");
    free(commandLine);
    free(g_converted);
    return harness_finish();
}

static int case_empty_config_file(void)
{
    WCHAR *commandLine;
    DWORD status = intercept("", &commandLine);

    CHECK(status == ERROR_INVALID_DATA, "a config file of 0 bytes fails with ERROR_INVALID_DATA");
    CHECK(commandLine == NULL, "no command line is returned");
    free(commandLine);
    free(g_converted);
    return harness_finish();
}

static int case_valid_config(void)
{
    WCHAR *commandLine;
    DWORD status = intercept("C:\\svc\\handler.exe\r\n", &commandLine);

    CHECK(status == ERROR_SUCCESS, "a config file with a command is accepted");
    CHECK(commandLine && wcscmp(commandLine, L"C:\\svc\\handler.exe") == 0, "the command is the config file text without the line break");
    free(commandLine);
    free(g_converted);
    return harness_finish();
}

static int case_autostart_entries(void)
{
    static const WCHAR value[] = L"a.exe\0b.exe\0c.exe\0";

    g_autostart_value = value;
    g_autostart_length = sizeof(value) / sizeof(value[0]);
    ProcessAutostarts();

    CHECK(g_started_count == 3, "all three Autostart entries are started");
    CHECK(g_started_count > 0 && wcscmp(g_started[0], L"a.exe") == 0, "the first entry is a.exe");
    CHECK(g_started_count > 1 && wcscmp(g_started[1], L"b.exe") == 0, "the second entry is b.exe");
    CHECK(g_started_count > 2 && wcscmp(g_started[2], L"c.exe") == 0, "the third entry is c.exe");
    for (int i = 0; i < g_started_count; i++)
        free(g_started[i]);
    return harness_finish();
}

static int case_autostart_single_entry(void)
{
    static const WCHAR value[] = L"only.exe\0";

    g_autostart_value = value;
    g_autostart_length = sizeof(value) / sizeof(value[0]);
    ProcessAutostarts();

    CHECK(g_started_count == 1 && wcscmp(g_started[0], L"only.exe") == 0, "a single entry is started once");
    for (int i = 0; i < g_started_count; i++)
        free(g_started[i]);
    return harness_finish();
}

int main(int argc, char **argv)
{
    static const struct
    {
        const char *name;
        int (*run)(void);
    } cases[] = {
        { "whitespace_only_config", case_whitespace_only_config },
        { "empty_config_file", case_empty_config_file },
        { "valid_config", case_valid_config },
        { "autostart_entries", case_autostart_entries },
        { "autostart_single_entry", case_autostart_single_entry },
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
