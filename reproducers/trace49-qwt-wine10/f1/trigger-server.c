/*
 * Win64 test driver for the qrexec agent's qrexec_trigger pipe.
 *
 * Links the real windows-utils.dll pipe server (QpsCreate/QpsMainLoop, and
 * post-fix QpsGetClientToken) and compiles the real qrexec-agent.c functions
 * that serve pipe clients (f1-extract.inc, copied verbatim by extract.py).
 * Only the vchan to dom0 is replaced: VchanSendMessage() records the
 * MSG_TRIGGER_SERVICE request, the test then plays dom0 allowing the call
 * (MSG_SERVICE_CONNECT) and the real HandleServiceConnect()/StartChild()
 * build the qrexec-wrapper.exe command line, which is printed instead of
 * started.
 *
 * usage: f1-trigger-server.exe <qrexec-client-vm.exe> <domain|service|user|command>
 */
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <lmcons.h>
#include <strsafe.h>

#include <qrexec.h>
#include <log.h>
#include <exec.h>
#include <pipe-server.h>
#include <qubes-io.h>
#include <list.h>
#include "qrexec-agent.h"

typedef struct libvchan libvchan_t;
libvchan_t *g_DaemonVchan = (libvchan_t *)1;
CRITICAL_SECTION g_RequestCriticalSection;
LIST_ENTRY g_RequestList;
ULONG g_RequestId = 0;

static HANDLE g_TriggerSent;
static struct trigger_service_params g_Trigger;
static WCHAR g_WrapperCmd[MAX_PATH_LONG];
static char g_ConnectIdent[32];

BOOL VchanSendMessage(libvchan_t *vchan, ULONG messageType, const void *data, ULONG cbData, const PWSTR what)
{
    (void)vchan;
    wprintf(L"[dom0 vchan] agent sent message 0x%x (%s), %lu bytes\n", messageType, what, cbData);
    if (messageType == MSG_TRIGGER_SERVICE && cbData == sizeof(g_Trigger))
    {
        memcpy(&g_Trigger, data, sizeof(g_Trigger));
        SetEvent(g_TriggerSent);
    }
    return TRUE;
}

/* dom0 -> agent: MSG_SERVICE_CONNECT carrying the request id */
BOOL VchanReceiveBuffer(libvchan_t *vchan, void *data, size_t size, const WCHAR *what)
{
    (void)vchan; (void)what;
    struct exec_params *p = data;
    memset(data, 0, size);
    p->connect_domain = 0;
    p->connect_port = 513;
    StringCbCopyA(p->cmdline, size - sizeof(*p), g_ConnectIdent);
    return TRUE;
}

static void register_vchan_connection(HANDLE handle, int domain, int port)
{
    (void)handle; (void)domain; (void)port;
}

static DWORD HarnessCreateNormalProcessAsCurrentUser(PWSTR commandLine, HANDLE *process)
{
    StringCchCopyW(g_WrapperCmd, ARRAYSIZE(g_WrapperCmd), commandLine);
    *process = NULL;
    return ERROR_SUCCESS;
}
#define CreateNormalProcessAsCurrentUser HarnessCreateNormalProcessAsCurrentUser

#include "f1-extract.inc"

#undef CreateNormalProcessAsCurrentUser

/* report an access violation in a readable form (wine would only print a crash dump) */
static LONG WINAPI ReportCrash(EXCEPTION_POINTERS *e)
{
    EXCEPTION_RECORD *r = e->ExceptionRecord;
    if (r->ExceptionCode != EXCEPTION_ACCESS_VIOLATION || r->NumberParameters < 2)
        return EXCEPTION_CONTINUE_SEARCH;
    wprintf(L"[crash] access violation %s address %p\n",
            r->ExceptionInformation[0] ? L"writing" : L"reading", (void *)r->ExceptionInformation[1]);
    fflush(stdout);
    ExitProcess(r->ExceptionCode);
}

int wmain(int argc, WCHAR *argv[])
{
    setvbuf(stdout, NULL, _IONBF, 0);
    AddVectoredExceptionHandler(1, ReportCrash);
    PSECURITY_DESCRIPTOR sd;
    PACL acl;
    SECURITY_ATTRIBUTES sa = { 0 };
    PIPE_SERVER server = NULL;
    WCHAR self[UNLEN + 1];
    DWORD cchSelf = ARRAYSIZE(self);

    if (argc < 3)
    {
        wprintf(L"usage: %s <client.exe> <client arguments>\n", argv[0]);
        return 2;
    }

    InitializeCriticalSection(&g_RequestCriticalSection);
    InitializeListHead(&g_RequestList);
    g_TriggerSent = CreateEvent(NULL, TRUE, FALSE, NULL);

    GetUserNameW(self, &cchSelf);
    wprintf(L"[agent] process account: %s\n", self);

    DWORD status = CreatePublicPipeSecurityDescriptor(&sd, &acl);
    if (status != ERROR_SUCCESS)
        return status;
    sa.nLength = sizeof(sa);
    sa.lpSecurityDescriptor = sd;

    status = QpsCreate(TRIGGER_PIPE_NAME, 4096, 4096, 1000, ClientConnectedCallback, NULL, NULL, NULL, &sa, &server);
    if (status != ERROR_SUCCESS)
        return status;
    CloseHandle(CreateThread(NULL, 0, (LPTHREAD_START_ROUTINE)QpsMainLoop, server, 0, NULL));
    wprintf(L"[agent] listening on %s (Everyone may connect)\n", TRIGGER_PIPE_NAME);

    /* the local client: the real qrexec-client-vm.exe */
    STARTUPINFOW si = { .cb = sizeof(si) };
    PROCESS_INFORMATION pi;
    /* qrexec-client-vm.exe takes its arguments unquoted: domain|service|user|command */
    size_t cchCmd = wcslen(argv[1]) + wcslen(argv[2]) + 4;
    WCHAR *cmd = malloc(cchCmd * sizeof(WCHAR));
    StringCchPrintfW(cmd, cchCmd, L"\"%s\" %s", argv[1], argv[2]);
    wprintf(L"[client] %s\n", cmd);
    if (!CreateProcessW(NULL, cmd, NULL, NULL, FALSE, 0, NULL, NULL, &si, &pi))
    {
        wprintf(L"[client] CreateProcess failed: %lu\n", GetLastError());
        return 3;
    }
    WaitForSingleObject(pi.hProcess, 10000);
    DWORD clientExit = 0;
    GetExitCodeProcess(pi.hProcess, &clientExit);
    wprintf(L"[client] exit code %lu\n", clientExit);

    if (WaitForSingleObject(g_TriggerSent, 5000) != WAIT_OBJECT_0)
    {
        wprintf(L"[result] REFUSED: the agent did not forward the request to dom0\n");
        return 0;
    }
    wprintf(L"[dom0] MSG_TRIGGER_SERVICE: target '%S', service '%S', request id '%S'\n",
            g_Trigger.target_domain, g_Trigger.service_name, g_Trigger.request_id.ident);

    /* PipeClientThread() queues the request right after sending it to dom0; wait for that,
       as dom0's answer would only come after the policy evaluation */
    for (int i = 0; i < 500; i++)
    {
        EnterCriticalSection(&g_RequestCriticalSection);
        BOOL queued = !IsListEmpty(&g_RequestList);
        LeaveCriticalSection(&g_RequestCriticalSection);
        if (queued)
            break;
        Sleep(10);
    }

    /* dom0 policy allows the call (qubes.NotifyTools to dom0 is allowed by default) */
    StringCbCopyA(g_ConnectIdent, sizeof(g_ConnectIdent), g_Trigger.request_id.ident);
    struct msg_header hdr = { .type = MSG_SERVICE_CONNECT,
                              .len = (uint32_t)(sizeof(struct exec_params) + strlen(g_ConnectIdent) + 1) };
    wprintf(L"[dom0] policy allows the call, sending MSG_SERVICE_CONNECT\n");
    status = HandleServiceConnect(&hdr);
    wprintf(L"[agent] HandleServiceConnect -> %lu\n", status);
    wprintf(L"[agent] would start as its own account (SYSTEM in a real install): %s\n", g_WrapperCmd);

    /* qrexec-wrapper.exe <domain>|<port>|<user>|<flags>|<command>; user "(null)" = run as the wrapper's own account */
    WCHAR *user = g_WrapperCmd;
    for (int i = 0; i < 2 && user; i++)
        user = wcschr(user, QUBES_ARGUMENT_SEPARATOR) ? wcschr(user, QUBES_ARGUMENT_SEPARATOR) + 1 : NULL;
    if (!user)
        return 4;
    WCHAR *end = wcschr(user, QUBES_ARGUMENT_SEPARATOR);
    if (end)
        *end = L'\0';
    if (wcscmp(user, L"(null)") == 0)
        wprintf(L"[result] handler user field: '(null)' -> qrexec-wrapper runs the local command as SYSTEM\n");
    else
        wprintf(L"[result] handler user field: '%s' -> qrexec-wrapper runs the local command as that user\n", user);
    return 0;
}
