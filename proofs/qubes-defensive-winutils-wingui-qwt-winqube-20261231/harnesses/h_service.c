/*
 * Source-bound test for SvcSetState() of qubes-windows-utils (src/service.c) and the SERVICE_CONTEXT struct, cut
 * out of the file at the base commit and at the patched commit (SRC_INC, HDR_INC).
 *
 * The model of SetServiceStatus() keeps the last status that the service reported to the service manager.
 *
 * Run:  ./h_service CASE      (one case per process)
 */
#include "winshim.h"

#define SERVICE_STOPPED 1
#define SERVICE_START_PENDING 2
#define SERVICE_RUNNING 4
#define SERVICE_ACCEPT_STOP 1
#define SERVICE_ACCEPT_SHUTDOWN 4
#define NO_ERROR 0

typedef struct
{
    DWORD dwServiceType;
    DWORD dwCurrentState;
    DWORD dwControlsAccepted;
    DWORD dwWin32ExitCode;
    DWORD dwServiceSpecificExitCode;
    DWORD dwCheckPoint;
    DWORD dwWaitHint;
} SERVICE_STATUS;
typedef HANDLE SERVICE_STATUS_HANDLE;
typedef DWORD (*LPHANDLER_FUNCTION_EX)(DWORD, DWORD, void *, void *);
typedef DWORD (*LPTHREAD_START_ROUTINE)(void *);
typedef struct
{
    HANDLE StopEvent;
    void *UserContext;
} SERVICE_WORKER_CONTEXT;

static SERVICE_STATUS g_reported;
static int g_reports;

static BOOL SetServiceStatus(SERVICE_STATUS_HANDLE handle, SERVICE_STATUS *status)
{
    (void)handle;
    g_reported = *status;
    g_reports++;
    return TRUE;
}

#include HDR_INC

PSERVICE_CONTEXT g_Service = NULL;

#include SRC_INC

static void new_service(void)
{
    g_Service = calloc(1, sizeof(*g_Service));
    g_Service->AcceptedControlCodes = 0x10;
}

static int case_exit_code_is_reported(void)
{
    new_service();
    SvcSetState(SERVICE_STOPPED, ERROR_ACCESS_DENIED);

    CHECK(g_reports == 1, "the state is reported");
    CHECK(g_reported.dwCurrentState == SERVICE_STOPPED, "as stopped");
    CHECK(g_reported.dwWin32ExitCode == ERROR_ACCESS_DENIED, "with the exit code that the caller gave");
    free(g_Service);
    return harness_finish();
}

static int case_running_accepts_controls(void)
{
    new_service();
    SvcSetState(SERVICE_RUNNING, NO_ERROR);

    CHECK(g_reported.dwCurrentState == SERVICE_RUNNING, "the state is running");
    CHECK(g_reported.dwControlsAccepted == (SERVICE_ACCEPT_STOP | SERVICE_ACCEPT_SHUTDOWN | 0x10),
        "stop, shutdown and the controls of the service are accepted");
    CHECK(g_reported.dwWin32ExitCode == NO_ERROR, "with no error");
    free(g_Service);
    return harness_finish();
}

static int case_stopped_accepts_nothing(void)
{
    new_service();
    SvcSetState(SERVICE_START_PENDING, NO_ERROR);

    CHECK(g_reported.dwCurrentState == SERVICE_START_PENDING, "the state is start pending");
    CHECK(g_reported.dwControlsAccepted == 0, "no control is accepted");
    free(g_Service);
    return harness_finish();
}

static const struct harness_case cases[] = {
    { "exit_code_is_reported", case_exit_code_is_reported },
    { "running_accepts_controls", case_running_accepts_controls },
    { "pending_accepts_nothing", case_stopped_accepts_nothing },
};

HARNESS_MAIN(cases)
