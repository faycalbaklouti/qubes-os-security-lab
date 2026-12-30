/*
 * Source-bound test for pipe-server.c (qubes-windows-utils). verify.sh cuts
 * the structs and the functions under test out of the file at the base commit
 * and at the patched commit (SRC_INC).
 *
 * The model has no threads. It replaces what the pipe server uses:
 *  - a critical section that can run a hook the moment a lock is released,
 *    which stands for another thread running in that gap;
 *  - handles of the pipes and the reader and writer threads. A thread is
 *    "blocked" in an I/O operation on a pipe until the operation is cancelled.
 *    CancelIo() cancels only operations of the calling thread, so it never
 *    cancels the ones of the reader and writer threads, and CancelIoEx()
 *    cancels the operations of every thread (Microsoft documentation);
 *  - CreateNamedPipe() that fails, and Sleep(), which stops a loop that waits
 *    for ever.
 *
 * Run:  ./h_pipe_server CASE      (one case per process)
 */
#define HARNESS_CUSTOM_CS
#include "winshim.h"

typedef struct { int depth; } CRITICAL_SECTION;
static void (*g_leave_hook)(void);
static CRITICAL_SECTION *g_hook_cs;
static void InitializeCriticalSection(CRITICAL_SECTION *cs) { cs->depth = 0; }
static void DeleteCriticalSection(CRITICAL_SECTION *cs) { (void)cs; }
static void EnterCriticalSection(CRITICAL_SECTION *cs) { cs->depth++; }
static void LeaveCriticalSection(CRITICAL_SECTION *cs)
{
    cs->depth--;
    if (cs == g_hook_cs && g_leave_hook)
    {
        void (*hook)(void) = g_leave_hook;

        g_leave_hook = NULL;
        hook();
    }
}

typedef struct _LIST_ENTRY
{
    struct _LIST_ENTRY *Flink;
    struct _LIST_ENTRY *Blink;
} LIST_ENTRY, *PLIST_ENTRY;

static void InitializeListHead(PLIST_ENTRY head)
{
    head->Flink = head->Blink = head;
}

static void InsertTailList(PLIST_ENTRY head, PLIST_ENTRY entry)
{
    PLIST_ENTRY blink = head->Blink;

    entry->Flink = head;
    entry->Blink = blink;
    blink->Flink = entry;
    head->Blink = entry;
}

static BOOLEAN RemoveEntryList(PLIST_ENTRY entry)
{
    PLIST_ENTRY flink = entry->Flink;
    PLIST_ENTRY blink = entry->Blink;

    blink->Flink = flink;
    flink->Blink = blink;
    return flink == blink;
}

typedef struct _CMQ_BUFFER CMQ_BUFFER;
typedef void *PSECURITY_ATTRIBUTES;
typedef struct _PIPE_SERVER *PIPE_SERVER;
typedef void (*QPS_CLIENT_CONNECTED)(IN PIPE_SERVER Server, IN LONGLONG ClientId, IN PVOID Context);
typedef void (*QPS_CLIENT_DISCONNECTED)(IN PIPE_SERVER Server, IN LONGLONG ClientId, IN PVOID Context);
typedef void (*QPS_DATA_RECEIVED)(IN PIPE_SERVER Server, IN LONGLONG ClientId, IN PVOID Data, IN DWORD DataSize,
    IN PVOID Context);

static void CmqDestroy(CMQ_BUFFER *buffer)
{
    free(buffer);
}

static LONG InterlockedIncrement(volatile LONG *value)
{
    return __sync_add_and_fetch(value, 1);
}

static LONG InterlockedDecrement(volatile LONG *value)
{
    return __sync_sub_and_fetch(value, 1);
}

static LONGLONG InterlockedIncrement64(volatile LONGLONG *value)
{
    return __sync_add_and_fetch(value, 1);
}

static LONGLONG InterlockedDecrement64(volatile LONGLONG *value)
{
    return __sync_sub_and_fetch(value, 1);
}

#define WAIT_OBJECT_0 0
#define WAIT_TIMEOUT 258
#define PIPE_ACCESS_INBOUND 1
#define PIPE_ACCESS_OUTBOUND 2
#define PIPE_TYPE_BYTE 0
#define PIPE_WAIT 0
#define PIPE_UNLIMITED_INSTANCES 255

struct fake_handle
{
    struct fake_handle *blocked_on;
    int cancelled;
    int closed;
};

static int g_terminate_calls;
static int g_sleep_calls;
static int g_create_pipe_calls, g_create_pipe_succeeds;
static struct fake_handle g_outbound_pipe;
static jmp_buf g_spin_jmp;

static DWORD WaitForSingleObject(HANDLE handle, DWORD milliseconds)
{
    struct fake_handle *h = handle;

    (void)milliseconds;
    if (h->blocked_on && !h->blocked_on->cancelled)
        return WAIT_TIMEOUT;
    return WAIT_OBJECT_0;
}

static VARIANT_SHIM BOOL CancelIo(HANDLE handle)
{
    (void)handle;
    return TRUE;
}

static VARIANT_SHIM BOOL CancelIoEx(HANDLE handle, void *overlapped)
{
    (void)overlapped;
    ((struct fake_handle *)handle)->cancelled = 1;
    return TRUE;
}

static BOOL TerminateThread(HANDLE thread, DWORD exitCode)
{
    (void)thread; (void)exitCode;
    g_terminate_calls++;
    return TRUE;
}

static BOOL CloseHandle(HANDLE handle)
{
    ((struct fake_handle *)handle)->closed++;
    return TRUE;
}

static void Sleep(DWORD milliseconds)
{
    (void)milliseconds;
    if (++g_sleep_calls > 100)
        longjmp(g_spin_jmp, 1);
}

static HANDLE CreateNamedPipe(const WCHAR *name, DWORD openMode, DWORD pipeMode, DWORD maxInstances, DWORD outSize,
    DWORD inSize, DWORD timeout, PSECURITY_ATTRIBUTES security)
{
    (void)name; (void)openMode; (void)pipeMode; (void)maxInstances; (void)outSize; (void)inSize; (void)timeout;
    (void)security;
    if (g_create_pipe_calls++ < g_create_pipe_succeeds)
        return &g_outbound_pipe;
    SetLastError(ERROR_ACCESS_DENIED);
    return INVALID_HANDLE_VALUE;
}

static BOOL ConnectNamedPipe(HANDLE pipe, void *overlapped)
{
    (void)overlapped;
    if (pipe == &g_outbound_pipe)
        return TRUE;
    SetLastError(pipe == INVALID_HANDLE_VALUE ? ERROR_INVALID_HANDLE : ERROR_PIPE_CONNECTED);
    return FALSE;
}

static BOOL GetNamedPipeClientProcessId(HANDLE pipe, ULONG *pid)
{
    (void)pipe;
    *pid = 1;
    return TRUE;
}

static HRESULT StringCbPrintf(WCHAR *buffer, size_t size, const WCHAR *format, ...)
{
    (void)size; (void)format;
    buffer[0] = L'\0';
    return 0;
}

static BOOL WriteFile(HANDLE file, const void *buffer, DWORD size, DWORD *written, void *overlapped)
{
    (void)file; (void)buffer; (void)overlapped;
    *written = size;
    return TRUE;
}

static void QpsDisconnectClientInternal(IN PIPE_SERVER Server, IN LONGLONG ClientId, IN BOOL WriterExiting,
    IN BOOL ReaderExiting);

static DWORD QpsConnectClient(IN PIPE_SERVER Server, IN LONGLONG ClientId, IN HANDLE WritePipe, IN HANDLE ReadPipe)
{
    (void)Server; (void)ClientId; (void)WritePipe; (void)ReadPipe;
    return ERROR_SUCCESS;
}

#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wsign-compare"
#include SRC_INC
#pragma GCC diagnostic pop

static PIPE_SERVER new_server(void)
{
    PIPE_SERVER server = calloc(1, sizeof(*server));

    InitializeListHead(&server->Clients);
    InitializeCriticalSection(&server->Lock);
    server->AcceptConnections = TRUE;
    server->WriteTimeout = 1000;
    wcscpy(server->PipeName, L"\\\\.\\pipe\\test");
    return server;
}

static PPIPE_CLIENT new_client(PIPE_SERVER server, LONGLONG id)
{
    PPIPE_CLIENT client = calloc(1, sizeof(*client));

    client->Id = id;
    client->RefCount = 1;
    InitializeCriticalSection(&client->Lock);
    InsertTailList(&server->Clients, &client->ListEntry);
    server->NumberClients++;
    return client;
}

static PIPE_SERVER g_race_server;
static PPIPE_CLIENT g_race_client;

static void other_thread_releases_the_client(void)
{
    QpsReleaseClient(g_race_server, g_race_client);
}

static int case_refcount_race(void)
{
    PIPE_SERVER server = new_server();
    PPIPE_CLIENT client = new_client(server, 1);
    PPIPE_CLIENT found;

    g_race_server = server;
    g_race_client = client;
    g_hook_cs = &server->Lock;
    g_leave_hook = other_thread_releases_the_client;
    found = QpsGetClient(server, 1);

    CHECK(found == client, "the client is found");
    CHECK(found && found->RefCount == 1, "the other thread's release left the reference of the caller");
    if (found)
        QpsReleaseClient(server, found);
    CHECK(server->NumberClients == 0, "the last release frees the client");
    free(server);
    return harness_finish();
}

static int case_cancel_blocked_io(void)
{
    PIPE_SERVER server = new_server();
    PPIPE_CLIENT client = new_client(server, 1);
    struct fake_handle readPipe = { 0 }, writePipe = { 0 }, readerThread = { 0 }, writerThread = { 0 };

    readerThread.blocked_on = &readPipe;
    writerThread.blocked_on = &writePipe;
    client->ReadPipe = &readPipe;
    client->WritePipe = &writePipe;
    client->ReaderThread = &readerThread;
    client->WriterThread = &writerThread;

    QpsDisconnectClient(server, 1);

    CHECK(g_terminate_calls == 0, "no thread has to be killed with TerminateThread()");
    CHECK(readPipe.closed == 1 && writePipe.closed == 1, "both pipes are closed once");
    CHECK(readerThread.closed == 1 && writerThread.closed == 1, "both thread handles are closed once");
    CHECK(server->NumberClients == 0, "the client is freed");
    free(server);
    return harness_finish();
}

static int case_disconnect_idle_client(void)
{
    PIPE_SERVER server = new_server();
    PPIPE_CLIENT client = new_client(server, 1);
    struct fake_handle readPipe = { 0 }, writePipe = { 0 }, readerThread = { 0 }, writerThread = { 0 };

    client->ReadPipe = &readPipe;
    client->WritePipe = &writePipe;
    client->ReaderThread = &readerThread;
    client->WriterThread = &writerThread;

    QpsDisconnectClient(server, 1);

    CHECK(g_terminate_calls == 0, "threads that are not blocked exit without TerminateThread()");
    CHECK(server->NumberClients == 0, "the client is freed");
    free(server);
    return harness_finish();
}

static int case_create_pipe_failure(void)
{
    PIPE_SERVER server = new_server();
    volatile int spun = 0;
    volatile DWORD status = ERROR_SUCCESS;

    if (setjmp(g_spin_jmp) == 0)
        status = QpsMainLoop(server);
    else
        spun = 1;

    CHECK(!spun, "QpsMainLoop() does not retry for ever when the pipe can't be created");
    CHECK(status == ERROR_ACCESS_DENIED, "QpsMainLoop() returns the error of CreateNamedPipe()");
    free(server);
    return harness_finish();
}

static int case_create_inbound_pipe_failure(void)
{
    PIPE_SERVER server = new_server();
    volatile int spun = 0;
    volatile DWORD status = ERROR_SUCCESS;

    g_create_pipe_succeeds = 1;
    if (setjmp(g_spin_jmp) == 0)
        status = QpsMainLoop(server);
    else
        spun = 1;

    CHECK(!spun, "QpsMainLoop() does not retry for ever when the second pipe can't be created");
    CHECK(status == ERROR_ACCESS_DENIED, "QpsMainLoop() returns the error of CreateNamedPipe()");
    CHECK(g_outbound_pipe.closed == 1, "the pipe that was created before is closed");
    free(server);
    return harness_finish();
}

int main(int argc, char **argv)
{
    static const struct
    {
        const char *name;
        int (*run)(void);
    } cases[] = {
        { "refcount_race", case_refcount_race },
        { "cancel_blocked_io", case_cancel_blocked_io },
        { "disconnect_idle_client", case_disconnect_idle_client },
        { "create_pipe_failure", case_create_pipe_failure },
        { "create_inbound_pipe_failure", case_create_inbound_pipe_failure },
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
