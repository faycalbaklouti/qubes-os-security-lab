/*
 * Source-bound test for watchdog.c (qubes-gui-agent-windows):
 * StartTargetProcess() and IsProcessRunning(), cut out of the file at the base
 * commit and at the patched commit (SRC_INC).
 *
 * The model has tokens and process handles that it counts while they are open,
 * a CreateProcessAsUser() that records the application name it gets, and a
 * list of processes that WTSEnumerateProcesses() returns. Failures of the token
 * and process calls are set per case. The unused local variable in the real
 * IsProcessRunning() is a warning for gcc only: watchdog.vcxproj builds at
 * warning level 3 without /WX.
 *
 * Run:  ./h_watchdog CASE      (one case per process)
 */
#include "winshim.h"

typedef struct
{
    DWORD SessionId;
    DWORD ProcessId;
    WCHAR *pProcessName;
    void *pUserSid;
} WTS_PROCESS_INFO;
typedef struct
{
    HANDLE hProcess;
    HANDLE hThread;
    DWORD dwProcessId;
    DWORD dwThreadId;
} PROCESS_INFORMATION;
typedef struct
{
    DWORD cb;
    char reserved[64];
} STARTUPINFO;

#define WTS_CURRENT_SERVER ((HANDLE)0)
#define TOKEN_ALL_ACCESS 0xF01FF
#define SecurityImpersonation 2
#define TokenPrimary 1
#define TokenSessionId 12

static int g_open_handles;
static int g_fail_duplicate, g_fail_session, g_fail_create_process;
static int g_app_name_seen, g_app_name_is_path;
static const WCHAR *g_exe_path;
static const WTS_PROCESS_INFO *g_process_list;
static DWORD g_process_count;

static HANDLE new_handle(void)
{
    g_open_handles++;
    return malloc(1);
}

static BOOL CloseHandle(HANDLE handle)
{
    if (handle == INVALID_HANDLE_VALUE)
        return TRUE;
    free(handle);
    g_open_handles--;
    return TRUE;
}

static HANDLE GetCurrentProcess(void)
{
    return INVALID_HANDLE_VALUE;
}

static DWORD WTSGetActiveConsoleSessionId(void)
{
    return 1;
}

static BOOL OpenProcessToken(HANDLE process, DWORD access, HANDLE *token)
{
    (void)process; (void)access;
    *token = new_handle();
    return TRUE;
}

static BOOL GetTokenInformation(HANDLE token, int type, void *info, DWORD size, DWORD *returned)
{
    (void)token; (void)type;
    memset(info, 0, size);
    *returned = size;
    return TRUE;
}

static BOOL DuplicateTokenEx(HANDLE token, DWORD access, void *attributes, int level, int type, HANDLE *newToken)
{
    (void)token; (void)access; (void)attributes; (void)level; (void)type;
    if (g_fail_duplicate)
        return FALSE;
    *newToken = new_handle();
    return TRUE;
}

static BOOL SetTokenInformation(HANDLE token, int type, void *info, DWORD size)
{
    (void)token; (void)type; (void)info; (void)size;
    return !g_fail_session;
}

static BOOL CreateProcessAsUser(HANDLE token, const WCHAR *application, WCHAR *commandLine, void *processAttributes,
    void *threadAttributes, BOOL inherit, DWORD flags, void *environment, const WCHAR *directory, STARTUPINFO *startup,
    PROCESS_INFORMATION *process)
{
    (void)token; (void)commandLine; (void)processAttributes; (void)threadAttributes; (void)inherit; (void)flags;
    (void)environment; (void)directory; (void)startup;
    g_app_name_seen = application != NULL;
    g_app_name_is_path = application != NULL && wcscmp(application, g_exe_path) == 0;
    if (g_fail_create_process)
        return FALSE;
    process->hProcess = new_handle();
    process->hThread = new_handle();
    return TRUE;
}

static BOOL WTSEnumerateProcesses(HANDLE server, DWORD reserved, DWORD version, WTS_PROCESS_INFO **info, DWORD *count)
{
    (void)server; (void)reserved; (void)version;
    *info = malloc(g_process_count * sizeof(**info));
    memcpy(*info, g_process_list, g_process_count * sizeof(**info));
    *count = g_process_count;
    return TRUE;
}

static void WTSFreeMemory(void *memory)
{
    free(memory);
}

#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wsign-compare"
#pragma GCC diagnostic ignored "-Wunused-variable"
#include SRC_INC
#pragma GCC diagnostic pop

static void start(void)
{
    static const WCHAR path[] = L"C:\\Program Files\\Invisible Things Lab\\Qubes Tools\\bin\\gui-agent.exe";
    WCHAR *copy = wcsdup(path);

    g_exe_path = path;
    StartTargetProcess(copy);
    free(copy);
}

static int case_application_name_is_the_path(void)
{
    start();

    CHECK(g_app_name_seen, "CreateProcessAsUser() gets an application name");
    CHECK(g_app_name_is_path, "the application name is the path of the agent");
    return harness_finish();
}

static int case_tokens_closed_after_start(void)
{
    start();

    CHECK(g_open_handles == 0, "no token or process handle is left open");
    return harness_finish();
}

static int case_tokens_closed_when_create_fails(void)
{
    g_fail_create_process = 1;
    start();

    CHECK(g_open_handles == 0, "no token handle is left open when CreateProcessAsUser() fails");
    return harness_finish();
}

static int case_tokens_closed_when_duplicate_fails(void)
{
    g_fail_duplicate = 1;
    start();

    CHECK(g_open_handles == 0, "no token handle is left open when DuplicateTokenEx() fails");
    return harness_finish();
}

static int case_tokens_closed_when_session_fails(void)
{
    g_fail_session = 1;
    start();

    CHECK(g_open_handles == 0, "no token handle is left open when SetTokenInformation() fails");
    return harness_finish();
}

static int case_longer_process_name_ignored(void)
{
    static WCHAR other[] = L"gui-agent.exe.exe";
    static const WTS_PROCESS_INFO list[] = { { 2, 5, other, NULL } };
    DWORD pid = 0;

    g_process_list = list;
    g_process_count = 1;

    CHECK(!IsProcessRunning(L"gui-agent.exe", &pid, NULL), "gui-agent.exe.exe is not the agent");
    return harness_finish();
}

static int case_exact_process_name_found(void)
{
    static WCHAR explorer[] = L"explorer.exe";
    static WCHAR agent[] = L"GUI-AGENT.EXE";
    static const WTS_PROCESS_INFO list[] = { { 1, 4, explorer, NULL }, { 1, 7, agent, NULL } };
    DWORD pid = 0, session = 99;
    BOOL running;

    g_process_list = list;
    g_process_count = 2;
    running = IsProcessRunning(L"gui-agent.exe", &pid, &session);

    CHECK(running, "the agent is found whatever the case of its name");
    CHECK(pid == 7 && session == 1, "its process and session ids are returned");
    return harness_finish();
}

int main(int argc, char **argv)
{
    static const struct
    {
        const char *name;
        int (*run)(void);
    } cases[] = {
        { "application_name_is_the_path", case_application_name_is_the_path },
        { "tokens_closed_after_start", case_tokens_closed_after_start },
        { "tokens_closed_when_create_fails", case_tokens_closed_when_create_fails },
        { "tokens_closed_when_duplicate_fails", case_tokens_closed_when_duplicate_fails },
        { "tokens_closed_when_session_fails", case_tokens_closed_when_session_fails },
        { "longer_process_name_ignored", case_longer_process_name_ignored },
        { "exact_process_name_found", case_exact_process_name_found },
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
