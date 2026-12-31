/*
 * Source-bound test for pipe-server.c of qubes-windows-utils. verify.sh cuts the structs and the functions under test
 * out of the file at the base commit and at the patched commit (SRC_INC).
 *
 * This harness is built with -fshort-wchar, so WCHAR is 2 bytes as on Windows. QpsConnect() depends on that: it
 * puts the terminator at the index "bytes / 2". The wide character functions of the C library don't work with
 * a 2 byte wchar_t, so the harness has its own few helpers.
 *
 * The model has no threads. It replaces what the pipe server uses:
 *  - a critical section that can run a hook the moment a lock is released, which stands for another thread that
 *    runs in that gap;
 *  - the pipes, as fake handles that count how often they are closed. A client that disconnects at a given step is
 *    a call of GetNamedPipeClientProcessId() or WriteFile() that fails;
 *  - the byte stream that a pipe server sends to QpsConnect();
 *  - CreateThread(), which only notes the thread, and Sleep(), which stops a loop that waits for ever.
 * The log macros check each message that the code logs against its arguments (logcheck.h).
 *
 * Run:  ./h_pipe_server CASE      (one case per process)
 */
#define HARNESS_CUSTOM_CS
#include "winshim.h"
#include "logcheck.h"
#include "winlist.h"

#define ERROR_PIPE_BUSY 231
#define ERROR_PIPE_NOT_CONNECTED 233
#define ERROR_NO_DATA_2 232
#define ERROR_SHUTDOWN_IN_PROGRESS 1115
#define ERROR_NO_SYSTEM_RESOURCES 1450
#define GENERIC_READ 0x80000000
#define GENERIC_WRITE 0x40000000
#define OPEN_EXISTING 3
#define NMPWAIT_WAIT_FOREVER 0xFFFFFFFF
#define WAIT_OBJECT_0 0
#define WAIT_TIMEOUT 258
#define PIPE_ACCESS_INBOUND 1
#define PIPE_ACCESS_OUTBOUND 2
#define PIPE_TYPE_BYTE 0
#define PIPE_WAIT 0
#define PIPE_UNLIMITED_INSTANCES 255

/* wide character functions for a 2 byte wchar_t */
static size_t h_wcslen(const WCHAR *s)
{
    size_t n = 0;

    while (s[n])
        n++;
    return n;
}
static void h_wcscpy(WCHAR *d, const char *ascii)
{
    do
        *d++ = (WCHAR)(unsigned char)*ascii;
    while (*ascii++);
}
#define wcslen h_wcslen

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

typedef struct _CMQ_BUFFER CMQ_BUFFER;
typedef void *PSECURITY_ATTRIBUTES;
typedef struct _PIPE_SERVER *PIPE_SERVER;
typedef void (*QPS_CLIENT_CONNECTED)(IN PIPE_SERVER Server, IN LONGLONG ClientId, IN PVOID Context);
typedef void (*QPS_CLIENT_DISCONNECTED)(IN PIPE_SERVER Server, IN LONGLONG ClientId, IN PVOID Context);
typedef void (*QPS_DATA_RECEIVED)(IN PIPE_SERVER Server, IN LONGLONG ClientId, IN PVOID Data, IN DWORD DataSize,
    IN PVOID Context);

static CMQ_BUFFER *CmqCreate(DWORD size)
{
    return (CMQ_BUFFER *)calloc(1, size ? size : 1);
}

static void CmqDestroy(CMQ_BUFFER *buffer)
{
    free(buffer);
}

static LONG InterlockedIncrement(volatile LONG *value) { return __sync_add_and_fetch(value, 1); }
static LONG InterlockedDecrement(volatile LONG *value) { return __sync_sub_and_fetch(value, 1); }
static LONGLONG InterlockedIncrement64(volatile LONGLONG *value) { return __sync_add_and_fetch(value, 1); }
static LONGLONG InterlockedDecrement64(volatile LONGLONG *value) { return __sync_sub_and_fetch(value, 1); }

struct fake_handle { int closed; };
static struct fake_handle g_pipes[16], g_read_pipe, g_write_pipe, g_thread_handles[4];
static int g_pipes_used, g_threads_created;
static void *g_thread_params[4];
static int g_sleeps;
static jmp_buf g_spin_jmp;

static BOOL CloseHandle(HANDLE handle)
{
    ((struct fake_handle *)handle)->closed++;
    return TRUE;
}

static VARIANT_SHIM DWORD WaitForSingleObject(HANDLE handle, DWORD milliseconds)
{
    (void)handle; (void)milliseconds;
    return WAIT_OBJECT_0;
}

static VARIANT_SHIM BOOL CancelIo(HANDLE handle) { (void)handle; return TRUE; }
static VARIANT_SHIM BOOL TerminateThread(HANDLE thread, DWORD exitCode) { (void)thread; (void)exitCode; return TRUE; }

static void Sleep(DWORD milliseconds)
{
    (void)milliseconds;
    if (++g_sleeps > 100)
        longjmp(g_spin_jmp, 1);
}

static HANDLE CreateThread(void *attributes, size_t stack, DWORD (*start)(PVOID), PVOID param, DWORD flags, DWORD *id)
{
    (void)attributes; (void)stack; (void)start; (void)flags; (void)id;
    g_thread_params[g_threads_created] = param;
    return &g_thread_handles[g_threads_created++];
}

/* ---- the pipe server as QpsMainLoop() sees it ---- */
static int g_pid_calls, g_pid_fail_at, g_writes, g_write_fail_at;

static HANDLE CreateNamedPipe(const WCHAR *name, DWORD openMode, DWORD pipeMode, DWORD maxInstances, DWORD outSize,
    DWORD inSize, DWORD timeout, PSECURITY_ATTRIBUTES security)
{
    (void)name; (void)openMode; (void)pipeMode; (void)maxInstances; (void)outSize; (void)inSize; (void)timeout;
    (void)security;
    return &g_pipes[g_pipes_used++];
}

static BOOL ConnectNamedPipe(HANDLE pipe, void *overlapped)
{
    (void)pipe; (void)overlapped;
    return TRUE;
}

static BOOL GetNamedPipeClientProcessId(HANDLE pipe, ULONG *pid)
{
    (void)pipe;
    if (++g_pid_calls == g_pid_fail_at)
    {
        SetLastError(ERROR_PIPE_NOT_CONNECTED);
        return FALSE;
    }
    *pid = 42;
    return TRUE;
}

static BOOL WriteFile(HANDLE file, const void *buffer, DWORD size, DWORD *written, void *overlapped)
{
    (void)file; (void)buffer; (void)overlapped;
    if (++g_writes == g_write_fail_at)
    {
        SetLastError(ERROR_NO_DATA);
        return FALSE;
    }
    *written = size;
    return TRUE;
}

/* "<PipeName>-<pid>-<id>", the arguments of the call in QpsMainLoop() */
static HRESULT StringCbPrintf(WCHAR *buffer, size_t size, const WCHAR *format, ...)
{
    va_list args;
    const WCHAR *base;
    ULONG pid;
    LONGLONG id;
    char tail[64];

    (void)size; (void)format;
    va_start(args, format);
    base = va_arg(args, const WCHAR *);
    pid = va_arg(args, ULONG);
    id = va_arg(args, LONGLONG);
    va_end(args);
    snprintf(tail, sizeof(tail), "-%u-%lld", pid, id);
    for (; *base; base++)
        *buffer++ = *base;
    h_wcscpy(buffer, tail);
    return 0;
}

/* ---- the pipes as QpsConnect() sees them ---- */
static unsigned char g_stream[1024];
static size_t g_stream_len, g_stream_pos;
static DWORD g_read_open_status, g_write_open_status, g_wait_status;
static int g_write_opens, g_write_name_terminated;
static char g_write_name[300];

static HANDLE CreateFile(const WCHAR *name, DWORD access, DWORD share, void *security, DWORD disposition, DWORD flags,
    void *templateFile)
{
    (void)share; (void)security; (void)disposition; (void)flags; (void)templateFile;
    if (access == GENERIC_READ)
    {
        if (g_read_open_status)
        {
            SetLastError(g_read_open_status);
            return INVALID_HANDLE_VALUE;
        }
        return &g_read_pipe;
    }

    /* the name of the write pipe is a string only if it has a terminator inside the 256 characters of its buffer */
    g_write_opens++;
    g_write_name_terminated = 0;
    for (size_t i = 0; i < 256; i++)
    {
        g_write_name[i] = (char)name[i];
        if (!name[i])
        {
            g_write_name_terminated = 1;
            break;
        }
    }
    if (g_write_open_status)
    {
        SetLastError(g_write_open_status);
        return INVALID_HANDLE_VALUE;
    }
    return &g_write_pipe;
}

static BOOL WaitNamedPipe(const WCHAR *name, DWORD timeout)
{
    (void)name; (void)timeout;
    SetLastError(g_wait_status);
    return FALSE;
}

static BOOL ReadFile(HANDLE file, void *buffer, DWORD size, DWORD *read, void *overlapped)
{
    size_t n = g_stream_len - g_stream_pos;

    (void)file; (void)overlapped;
    if (n > size)
        n = size;
    memcpy(buffer, g_stream + g_stream_pos, n);
    g_stream_pos += n;
    *read = (DWORD)n;
    return TRUE;
}

static VARIANT_SHIM DWORD QpsConnectClient(IN PIPE_SERVER Server, IN LONGLONG ClientId, IN HANDLE WritePipe,
    IN HANDLE ReadPipe);
static void QpsDisconnectClientInternal(IN PIPE_SERVER Server, IN LONGLONG ClientId, IN BOOL WriterExiting,
    IN BOOL ReaderExiting);

static DWORD WINAPI QpsReaderThread(PVOID Param) { (void)Param; return 0; }
static DWORD WINAPI QpsWriterThread(PVOID Param) { (void)Param; return 0; }

/* QpsDestroy() clears sizeof(PIPE_SERVER) bytes, which is the size of a pointer. This bundle leaves it as it is. */
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wsign-compare"
#pragma GCC diagnostic ignored "-Wsizeof-pointer-memaccess"
#include SRC_INC
#pragma GCC diagnostic pop

static PIPE_SERVER new_server(void)
{
    PIPE_SERVER server = calloc(1, sizeof(*server));

    InitializeListHead(&server->Clients);
    InitializeCriticalSection(&server->Lock);
    server->PipeBufferSize = 4096;
    server->InternalBufferSize = 64;
    server->WriteTimeout = 1000;
    h_wcscpy(server->PipeName, "\\\\.\\pipe\\test");
    return server;
}

/* ---- QpsDestroy() and QpsConnect(): log messages ---- */
static int case_log_format_destroy(void)
{
    PIPE_SERVER server = new_server();

    QpsDestroy(server);

    CHECK(g_log_format_errors == 0, "QpsDestroy() logs a valid message");
    if (g_log_format_errors)
        printf("    %s\n", g_log_format_error);
    return harness_finish();
}

static int case_log_format_wait_named_pipe(void)
{
    WCHAR name[] = { 'p', 0 };
    HANDLE read, write;
    DWORD status;

    g_read_open_status = ERROR_PIPE_BUSY;
    g_wait_status = ERROR_ACCESS_DENIED;
    status = QpsConnect(name, &read, &write);

    CHECK(status == ERROR_ACCESS_DENIED, "QpsConnect() returns the error of WaitNamedPipe()");
    CHECK(g_log_format_errors == 0, "QpsConnect() logs valid messages");
    if (g_log_format_errors)
        printf("    %s\n", g_log_format_error);
    return harness_finish();
}

/* ---- QpsConnect() ---- */
/* the stream that the server sends: the size in bytes, then the name; with_nul adds the terminator */
static void server_sends(const char *ascii, int with_nul, DWORD size_override)
{
    size_t len = strlen(ascii) + (with_nul ? 1 : 0);
    DWORD cb = size_override ? size_override : (DWORD)(len * sizeof(WCHAR));

    memcpy(g_stream, &cb, sizeof(cb));
    for (size_t i = 0; i < len; i++)
    {
        WCHAR c = (WCHAR)(unsigned char)ascii[i];

        memcpy(g_stream + sizeof(cb) + i * sizeof(WCHAR), &c, sizeof(c));
    }
    g_stream_len = sizeof(cb) + len * sizeof(WCHAR);
    g_stream_pos = 0;
}

static DWORD connect_to_server(void)
{
    WCHAR name[] = { 'p', 0 };
    HANDLE read = INVALID_HANDLE_VALUE, write = INVALID_HANDLE_VALUE;

    dirty_stack();
    return QpsConnect(name, &read, &write);
}

static int case_connect_name_with_terminator(void)
{
    DWORD status;

    server_sends("pipe-7", 1, 0);
    status = connect_to_server();

    CHECK(status == ERROR_SUCCESS, "QpsConnect() succeeds");
    CHECK(g_write_name_terminated && strcmp(g_write_name, "pipe-7") == 0, "the write pipe is opened by its name");
    return harness_finish();
}

static int case_connect_name_without_terminator(void)
{
    DWORD status;

    server_sends("pipe-7", 0, 0);
    status = connect_to_server();

    CHECK(status == ERROR_SUCCESS, "QpsConnect() succeeds");
    CHECK(g_write_name_terminated && strcmp(g_write_name, "pipe-7") == 0, "the write pipe is opened by the name that the server sent");
    return harness_finish();
}

static int case_connect_bad_size(void)
{
    DWORD status;

    server_sends("pipe-7", 1, 1000);
    status = connect_to_server();

    CHECK(status == ERROR_INTERNAL_ERROR, "a size that is too large is refused");
    CHECK(g_read_pipe.closed == 1, "the read pipe is closed");
    return harness_finish();
}

static int case_connect_write_pipe_fails(void)
{
    DWORD status;

    server_sends("pipe-7", 1, 0);
    g_write_open_status = ERROR_ACCESS_DENIED;
    status = connect_to_server();

    CHECK(status == ERROR_ACCESS_DENIED, "the error of CreateFile() is returned");
    CHECK(g_read_pipe.closed == 1, "the read pipe is closed");
    return harness_finish();
}

/* ---- QpsConnectClient() ---- */
static PIPE_SERVER g_server;
static int g_callbacks;

static void worker_threads_run_and_exit(void)
{
    /* the reader and the writer thread each get a reference, and both exit because the client is gone */
    PPIPE_CLIENT reader = QpsGetClient(g_server, 1);
    PPIPE_CLIENT writer = QpsGetClient(g_server, 1);

    QpsReleaseClient(g_server, reader);
    QpsReleaseClient(g_server, writer);
}

static void connect_callback(PIPE_SERVER server, LONGLONG id, PVOID context)
{
    (void)server; (void)id; (void)context;
    g_callbacks++;
}

static int case_connect_client_reference(void)
{
    PIPE_SERVER server = new_server();
    PPIPE_CLIENT client;
    DWORD status;

    server->AcceptConnections = TRUE;
    server->ConnectCallback = connect_callback;
    g_server = server;
    g_hook_cs = &server->Lock;
    g_leave_hook = worker_threads_run_and_exit;
    status = QpsConnectClient(server, 1, &g_write_pipe, &g_read_pipe);

    CHECK(status == ERROR_SUCCESS, "the client is connected");
    CHECK(g_callbacks == 1, "the connect callback is called once");
    client = QpsGetClientRaw(server, 1, FALSE);
    CHECK(client != NULL, "the client survived the threads that exited at once");
    CHECK(client && client->RefCount == 1, "the reference of the host is the only one left");
    if (client)
        QpsReleaseClient(server, client);
    CHECK(server->NumberClients == 0, "the last release frees the client");
    for (int i = 0; i < g_threads_created; i++)
        free(g_thread_params[i]);
    free(server);
    return harness_finish();
}

/* ---- QpsMainLoop() ---- */
static void run_main_loop(void)
{
    PIPE_SERVER server = new_server();
    volatile DWORD status = ERROR_SUCCESS;
    volatile int spun = 0;

    /* the client that connects after the failed one ends the loop: QpsConnectClient() refuses it */
    server->AcceptConnections = FALSE;
    if (setjmp(g_spin_jmp) == 0)
        status = QpsMainLoop(server);
    else
        spun = 1;

    CHECK(!spun, "QpsMainLoop() does not wait for ever");
    CHECK(status == ERROR_SHUTDOWN_IN_PROGRESS, "the loop went on to the next client, which it then refused");
    free(server);
}

static int case_main_loop_pid_fails(void)
{
    g_pid_fail_at = 1;
    run_main_loop();
    CHECK(g_pipes[0].closed == 1, "the pipe of the failed client is closed");
    return harness_finish();
}

static int case_main_loop_size_write_fails(void)
{
    g_write_fail_at = 1;
    run_main_loop();
    CHECK(g_pipes[0].closed == 1 && g_pipes[1].closed == 1, "both pipes of the failed client are closed");
    return harness_finish();
}

static int case_main_loop_name_write_fails(void)
{
    g_write_fail_at = 2;
    run_main_loop();
    CHECK(g_pipes[0].closed == 1 && g_pipes[1].closed == 1, "both pipes of the failed client are closed");
    return harness_finish();
}

static int case_main_loop_client_ok(void)
{
    run_main_loop();
    CHECK(g_pipes[0].closed == 0 && g_pipes[1].closed == 0, "the pipes of a client that connects are not closed");
    return harness_finish();
}

static const struct harness_case cases[] = {
    { "log_format_destroy", case_log_format_destroy },
    { "log_format_wait_named_pipe", case_log_format_wait_named_pipe },
    { "connect_name_with_terminator", case_connect_name_with_terminator },
    { "connect_name_without_terminator", case_connect_name_without_terminator },
    { "connect_bad_size", case_connect_bad_size },
    { "connect_write_pipe_fails", case_connect_write_pipe_fails },
    { "connect_client_reference", case_connect_client_reference },
    { "main_loop_pid_fails", case_main_loop_pid_fails },
    { "main_loop_size_write_fails", case_main_loop_size_write_fails },
    { "main_loop_name_write_fails", case_main_loop_name_write_fails },
    { "main_loop_client_ok", case_main_loop_client_ok },
};

HARNESS_MAIN(cases)
