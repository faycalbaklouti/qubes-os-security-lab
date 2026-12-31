/*
 * Source-bound test for CreatePublicPipeSecurityDescriptor() and CreatePipedProcessAsUser() of qubes-windows-utils
 * (src/exec.c), cut out of the file at the base commit and at the patched commit (SRC_INC).
 *
 * The model of the security descriptor APIs is in winsec.h. The model of the token and process APIs counts the
 * handles that are open: every handle that the code under test gets from the model must be closed again, except
 * the process handle that it returns to the caller.
 *
 * Run:  ./h_exec CASE      (one case per process)
 */
#include "winshim.h"
#include "winsec.h"

#define UNLEN 256
#define MAXIMUM_ALLOWED 0x2000000
#define TEXT(x) L##x
#define LOGON32_LOGON_INTERACTIVE 2
#define LOGON32_PROVIDER_DEFAULT 0
#define STARTF_USESTDHANDLES 0x100
#define NORMAL_PRIORITY_CLASS 0x20
#define CREATE_NO_WINDOW 0x8000000
#define CREATE_UNICODE_ENVIRONMENT 0x400
#define ERROR_NOT_SUPPORTED 50
#define SecurityIdentification 1
#define TokenPrimary 1
#define TokenSessionId 12

typedef struct
{
    HANDLE hProcess, hThread;
    DWORD dwProcessId, dwThreadId;
} PROCESS_INFORMATION;
typedef struct
{
    DWORD cb;
    WCHAR *lpDesktop;
    DWORD dwFlags;
    HANDLE hStdInput, hStdOutput, hStdError;
} STARTUPINFO;
typedef int TOKEN_INFORMATION_CLASS;
typedef int SECURITY_IMPERSONATION_LEVEL;
typedef int TOKEN_TYPE;

struct fake_handle { int open; };
static struct fake_handle g_handles[16];
static int g_handles_used, g_open, g_double_close;
static int g_console_session = 1, g_logon_fails;
static const WCHAR *g_logged_on_user;

static HANDLE new_handle(void)
{
    struct fake_handle *h = &g_handles[g_handles_used++];

    h->open = 1;
    g_open++;
    return h;
}

static BOOL CloseHandle(HANDLE handle)
{
    struct fake_handle *h = handle;

    if (!h->open)
        g_double_close++;
    else
        g_open--;
    h->open = 0;
    return TRUE;
}

static DWORD GetCurrentProcessId(void) { return 1; }
static HANDLE GetCurrentProcess(void) { return INVALID_HANDLE_VALUE; }
static BOOL ProcessIdToSessionId(DWORD pid, DWORD *session) { (void)pid; *session = 0; return TRUE; }
static DWORD WTSGetActiveConsoleSessionId(void) { return g_console_session; }

static VARIANT_SHIM BOOL OpenProcessToken(HANDLE process, DWORD access, HANDLE *token)
{
    (void)process; (void)access;
    *token = new_handle();
    return TRUE;
}

static VARIANT_SHIM BOOL DuplicateTokenEx(HANDLE token, DWORD access, void *attributes,
    SECURITY_IMPERSONATION_LEVEL level, TOKEN_TYPE type, HANDLE *duplicate)
{
    (void)token; (void)access; (void)attributes; (void)level; (void)type;
    *duplicate = new_handle();
    return TRUE;
}

/* GetLoggedOnUserToken() is not under test: it hands out a token of the logged on user, or none */
static HANDLE GetLoggedOnUserToken(PWCHAR userName, DWORD cchUserName)
{
    (void)cchUserName;
    if (!g_logged_on_user)
        return NULL;
    wcscpy(userName, g_logged_on_user);
    return new_handle();
}

static BOOL LogonUser(const WCHAR *user, const WCHAR *domain, const WCHAR *password, DWORD type, DWORD provider,
    HANDLE *token)
{
    (void)user; (void)domain; (void)password; (void)type; (void)provider;
    if (g_logon_fails)
    {
        SetLastError(ERROR_NO_SUCH_USER);
        return FALSE;
    }
    *token = new_handle();
    return TRUE;
}

static BOOL SetTokenInformation(HANDLE token, TOKEN_INFORMATION_CLASS class, void *info, DWORD size)
{
    (void)token; (void)class; (void)info; (void)size;
    return TRUE;
}

static BOOL CreateEnvironmentBlock(void **environment, HANDLE token, BOOL inherit)
{
    (void)token; (void)inherit;
    *environment = malloc(8);
    return TRUE;
}

static BOOL DestroyEnvironmentBlock(void *environment)
{
    free(environment);
    return TRUE;
}

static BOOL CreateProcessAsUser(HANDLE token, const WCHAR *application, WCHAR *commandLine, void *processAttributes,
    void *threadAttributes, BOOL inherit, DWORD flags, void *environment, const WCHAR *directory, STARTUPINFO *si,
    PROCESS_INFORMATION *pi)
{
    (void)token; (void)application; (void)commandLine; (void)processAttributes; (void)threadAttributes;
    (void)inherit; (void)flags; (void)environment; (void)directory; (void)si;
    pi->hProcess = new_handle();
    pi->hThread = new_handle();
    pi->dwProcessId = 7;
    return TRUE;
}

#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wsign-compare"
#include SRC_INC
#pragma GCC diagnostic pop

static int case_security_descriptor_alloc_fails(void)
{
    PSECURITY_DESCRIPTOR sd = (PSECURITY_DESCRIPTOR)0x1;
    PACL acl = (PACL)0x1;
    DWORD status;

    g_fail_local_alloc_n = 1;
    status = CreatePublicPipeSecurityDescriptor(&sd, &acl);

    CHECK(status == ERROR_NOT_ENOUGH_MEMORY, "the error of LocalAlloc() is returned");
    CHECK(sd == NULL, "no security descriptor is returned");
    CHECK(g_live == 0, "the ACL is freed");
    CHECK(g_bad_frees == 0, "only blocks that were allocated are freed");
    return harness_finish();
}

static int case_security_descriptor_built(void)
{
    PSECURITY_DESCRIPTOR sd = NULL;
    PACL acl = NULL;
    DWORD status = CreatePublicPipeSecurityDescriptor(&sd, &acl);

    CHECK(status == ERROR_SUCCESS, "the descriptor is built");
    CHECK(sd != NULL && acl != NULL, "a descriptor and an ACL are returned");
    LocalFree(acl);
    LocalFree(sd);
    CHECK(g_live == 0 && g_bad_frees == 0, "the caller can free both and nothing else is left");
    return harness_finish();
}

static int case_security_descriptor_acl_fails(void)
{
    PSECURITY_DESCRIPTOR sd = NULL;
    PACL acl = NULL;
    DWORD status;

    g_fail_set_entries = ERROR_ACCESS_DENIED;
    status = CreatePublicPipeSecurityDescriptor(&sd, &acl);

    CHECK(status == ERROR_ACCESS_DENIED, "the error of SetEntriesInAcl() is returned");
    CHECK(sd == NULL, "no security descriptor is returned");
    CHECK(g_live == 0 && g_bad_frees == 0, "nothing is left");
    return harness_finish();
}

static int case_other_user_is_refused(void)
{
    HANDLE process = NULL;
    WCHAR command[] = L"cmd";
    DWORD status;

    g_logged_on_user = L"alice";
    status = CreatePipedProcessAsUser(L"bob", L"secret", command, TRUE, INVALID_HANDLE_VALUE, INVALID_HANDLE_VALUE,
        INVALID_HANDLE_VALUE, &process);

    CHECK(status == ERROR_NOT_SUPPORTED, "starting a process as another user is refused");
    CHECK(g_open == 0, "the token of the logon of bob is closed");
    CHECK(g_double_close == 0, "no handle is closed twice");
    return harness_finish();
}

static int case_nobody_logged_on(void)
{
    HANDLE process = NULL;
    WCHAR command[] = L"cmd";
    DWORD status;

    g_logged_on_user = NULL;
    status = CreatePipedProcessAsUser(L"bob", L"secret", command, TRUE, INVALID_HANDLE_VALUE, INVALID_HANDLE_VALUE,
        INVALID_HANDLE_VALUE, &process);

    CHECK(status == ERROR_NOT_SUPPORTED, "starting a process as a user who is not logged on is refused");
    CHECK(g_open == 0, "the token of the logon is closed");
    return harness_finish();
}

static int case_logged_on_user_runs(void)
{
    HANDLE process = NULL;
    WCHAR command[] = L"cmd";
    DWORD status;

    g_logged_on_user = L"alice";
    status = CreatePipedProcessAsUser(L"alice", L"secret", command, TRUE, INVALID_HANDLE_VALUE, INVALID_HANDLE_VALUE,
        INVALID_HANDLE_VALUE, &process);

    CHECK(status == ERROR_SUCCESS, "the process is started");
    CHECK(process != INVALID_HANDLE_VALUE, "its handle is returned");
    CHECK(g_open == 1, "only the process handle is open afterwards");
    return harness_finish();
}

static const struct harness_case cases[] = {
    { "security_descriptor_alloc_fails", case_security_descriptor_alloc_fails },
    { "security_descriptor_built", case_security_descriptor_built },
    { "security_descriptor_acl_fails", case_security_descriptor_acl_fails },
    { "other_user_is_refused", case_other_user_is_refused },
    { "nobody_logged_on", case_nobody_logged_on },
    { "logged_on_user_runs", case_logged_on_user_runs },
};

HARNESS_MAIN(cases)
