/*
 * Source-bound test for autologon.c (qubes-core-agent-windows). verify.sh cuts
 * the functions out of the file at the base commit and at the patched commit
 * (SRC_INC), and main() is renamed to autologon_main().
 *
 * The model has two user sessions. The installer runs autologon.exe as SYSTEM
 * in session 0, which has no user (WTS_CURRENT_SESSION is that session), and a
 * user is logged on in the console session 1. A shim records the calls that
 * change the system, in order, and whether the password was wiped.
 *
 * Run:  ./h_autologon CASE      (one case per process)
 */
#define SecureZeroMemory(p, n) harness_wipe((p), (n))
#include "winshim.h"

typedef int NTSTATUS;
typedef void *HKEY;
typedef void *LSA_HANDLE;
typedef struct { int unused; } LSA_OBJECT_ATTRIBUTES;
typedef struct { unsigned short Length, MaximumLength; WCHAR *Buffer; } LSA_UNICODE_STRING;
typedef struct { WCHAR *usri1003_password; } USER_INFO_1003;

#define WTS_CURRENT_SERVER_HANDLE ((HANDLE)0)
#define WTS_CURRENT_SESSION ((DWORD)-1)
#define WTSUserName 5
#define LM20_PWLEN 14
#define HKEY_LOCAL_MACHINE ((HKEY)1)
#define KEY_READ 1
#define KEY_WRITE 2
#define REG_SZ 1
#define POLICY_CREATE_SECRET 0x20
#define BCRYPT_USE_SYSTEM_PREFERRED_RNG 2
#define NERR_UserNotFound 2221
#define NT_SUCCESS(status) ((status) >= 0)
#define STATUS_ACCESS_DENIED ((NTSTATUS)0xC0000022)

static int g_wipes;
static size_t g_wiped_size;
static void harness_wipe(void *p, size_t n)
{
    memset(p, 0, n);
    g_wipes++;
    g_wiped_size = n;
}

static const char *g_log[8];
static int g_log_count;
static char g_names[4][32];
static int g_names_count;
static int g_lsa_fails;
static int g_session0_has_user;
static int g_allocated, g_freed;

static void record(const char *entry)
{
    g_log[g_log_count++] = entry;
}

static DWORD WTSGetActiveConsoleSessionId(void) __attribute__((unused));
static DWORD WTSGetActiveConsoleSessionId(void)
{
    return 1;
}

static BOOL WTSQuerySessionInformationW(HANDLE server, DWORD session, int type, WCHAR **buffer, DWORD *size)
{
    const WCHAR *name = (session == 1 || g_session0_has_user) ? L"alice" : L"";

    (void)server; (void)type;
    *buffer = wcsdup(name);
    *size = (DWORD)((wcslen(name) + 1) * sizeof(WCHAR));
    g_allocated++;
    return TRUE;
}

static void WTSFreeMemory(void *buffer)
{
    free(buffer);
    g_freed++;
}

static DWORD NetUserSetInfo(const WCHAR *server, const WCHAR *username, DWORD level, const unsigned char *buffer,
    DWORD *parameterError)
{
    (void)server; (void)level; (void)buffer; (void)parameterError;
    snprintf(g_names[g_names_count], sizeof(g_names[0]), "%ls", username);
    record("password");
    g_names_count++;
    return username[0] == L'\0' ? NERR_UserNotFound : ERROR_SUCCESS;
}

static DWORD RegOpenKeyExW(HKEY parent, const WCHAR *path, DWORD options, DWORD access, HKEY *key)
{
    (void)parent; (void)path; (void)options; (void)access;
    *key = (HKEY)1;
    return ERROR_SUCCESS;
}

static DWORD RegSetValueExW(HKEY key, const WCHAR *name, DWORD reserved, DWORD type, const unsigned char *value, DWORD size)
{
    (void)key; (void)reserved; (void)type; (void)value; (void)size;
    if (wcscmp(name, L"DefaultUserName") == 0)
        record("registry");
    return ERROR_SUCCESS;
}

static NTSTATUS LsaOpenPolicy(void *server, LSA_OBJECT_ATTRIBUTES *attributes, DWORD access, LSA_HANDLE *policy)
{
    (void)server; (void)attributes; (void)access;
    *policy = (LSA_HANDLE)1;
    return 0;
}

static void RtlInitUnicodeString(LSA_UNICODE_STRING *string, WCHAR *buffer)
{
    string->Buffer = buffer;
    string->Length = (unsigned short)(wcslen(buffer) * sizeof(WCHAR));
    string->MaximumLength = string->Length;
}

static NTSTATUS LsaStorePrivateData(LSA_HANDLE policy, LSA_UNICODE_STRING *name, LSA_UNICODE_STRING *data)
{
    (void)policy; (void)name; (void)data;
    record("lsa");
    return g_lsa_fails ? STATUS_ACCESS_DENIED : 0;
}

static DWORD LsaNtStatusToWinError(NTSTATUS status)
{
    return status == 0 ? ERROR_SUCCESS : ERROR_ACCESS_DENIED;
}

static DWORD RtlNtStatusToDosError(NTSTATUS status)
{
    (void)status;
    return ERROR_ACCESS_DENIED;
}

static NTSTATUS BCryptGenRandom(void *algorithm, unsigned char *buffer, ULONG size, ULONG flags)
{
    (void)algorithm; (void)flags;
    memset(buffer, 7, size);
    return 0;
}

#define main autologon_main
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wsign-compare"
#include SRC_INC
#pragma GCC diagnostic pop
#undef main

static int index_of(const char *entry)
{
    for (int i = 0; i < g_log_count; i++)
    {
        if (strcmp(g_log[i], entry) == 0)
            return i;
    }
    return -1;
}

static int case_console_session_user(void)
{
    int status = autologon_main();

    CHECK(status == 0, "autologon succeeds when a user is logged on in the console session");
    CHECK(g_names_count == 1 && strcmp(g_names[0], "alice") == 0, "the password of the console user is changed");
    return harness_finish();
}

static int case_password_changed_last(void)
{
    int status;

    g_session0_has_user = 1;
    g_lsa_fails = 1;
    status = autologon_main();

    CHECK(status != 0, "a failing LSA secret is reported");
    CHECK(index_of("registry") >= 0 && index_of("lsa") >= 0, "the registry and the LSA secret were tried");
    CHECK(index_of("password") < 0, "the user keeps the old password when a step before the change fails");
    return harness_finish();
}

static int case_password_changed_after_the_secret(void)
{
    int status;

    g_session0_has_user = 1;
    status = autologon_main();

    CHECK(status == 0, "autologon succeeds");
    CHECK(index_of("password") > index_of("lsa") && index_of("lsa") > index_of("registry"), "the password changes after the registry and the secret");
    return harness_finish();
}

static int case_wiped_on_failure(void)
{
    g_session0_has_user = 1;
    g_lsa_fails = 1;
    autologon_main();

    CHECK(g_wipes >= 1 && g_wiped_size == LM20_PWLEN * sizeof(WCHAR), "the password buffer is wiped when a step fails");
    CHECK(g_allocated == g_freed, "the user name buffer is freed when a step fails");
    return harness_finish();
}

static int case_wiped_on_success(void)
{
    g_session0_has_user = 1;
    autologon_main();

    CHECK(g_wipes >= 1 && g_wiped_size == LM20_PWLEN * sizeof(WCHAR), "the password buffer is wiped");
    CHECK(g_allocated == g_freed, "the user name buffer is freed");
    return harness_finish();
}

int main(int argc, char **argv)
{
    static const struct
    {
        const char *name;
        int (*run)(void);
    } cases[] = {
        { "console_session_user", case_console_session_user },
        { "password_changed_last", case_password_changed_last },
        { "password_changed_after_the_secret", case_password_changed_after_the_secret },
        { "wiped_on_failure", case_wiped_on_failure },
        { "wiped_on_success", case_wiped_on_success },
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
