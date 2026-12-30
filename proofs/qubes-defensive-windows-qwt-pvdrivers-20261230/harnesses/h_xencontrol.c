/*
 * Source-bound test for xencontrol.c (xeniface): XcOpen(), XcClose() and the
 * grant and map functions, cut out of the file at the base commit and at the
 * patched commit (SRC_INC), with the IOCTL structs of xeniface_ioctls.h and
 * the context of xencontrol_private.h (HDR_INC).
 *
 * The model plays the xeniface driver for the four grant and map IOCTLs. A
 * grant or map request stays pending until it is revoked or unmapped, or
 * until CancelIoEx() cancels it. CloseHandle() does not cancel it: xeniface
 * cleans up its watches and events when the handle closes and leaves the
 * requests of its IRP queue alone. A request completes in two steps, as
 * IopCompleteRequest() does it. The first writes Internal, which is what
 * HasOverlappedIoCompleted() reads, and the second writes InternalHigh and
 * sets the event of the OVERLAPPED. The second step is a kernel APC that
 * runs later, when the caller waits for the event or lets the model run
 * (run_pending_apcs()). The model notes a write into a stack frame that has
 * returned (an address below the frame of the test case) instead of doing
 * it, and a write into an OVERLAPPED that was freed trips AddressSanitizer.
 * Log() mirrors xencontrol_private.h, with the form of the variable
 * arguments that gcc accepts.
 *
 * Run:  ./h_xencontrol CASE      (one case per process)
 */
#include "winshim.h"

#define ANYSIZE_ARRAY 1
#define STATUS_PENDING 0x103
#define WAIT_OBJECT_0 0
#define WAIT_FAILED 0xFFFFFFFFu
#define INFINITE 0xFFFFFFFFu
#define STATUS_CANCELLED 0xC0000120u
#define FILE_GENERIC_READ 1
#define FILE_GENERIC_WRITE 2
#define FILE_SHARE_READ 1
#define FILE_SHARE_WRITE 2
#define OPEN_EXISTING 3
#define FILE_ATTRIBUTE_NORMAL 0x80
#define FILE_FLAG_OVERLAPPED 0x40000000
#define DIGCF_PRESENT 2
#define DIGCF_DEVICEINTERFACE 0x10
#define IOCTL_XENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_V2 0x824
#define IOCTL_XENIFACE_GNTTAB_REVOKE_FOREIGN_ACCESS_V2 0x825
#define IOCTL_XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_V2 0x826
#define IOCTL_XENIFACE_GNTTAB_UNMAP_FOREIGN_PAGES_V2 0x827
#define HasOverlappedIoCompleted(ov) ((DWORD)(ov)->Internal != STATUS_PENDING)

typedef struct { int unused; } GUID;
typedef void *HDEVINFO;
typedef struct { DWORD cbSize; GUID InterfaceClassGuid; DWORD Flags; ULONG_PTR Reserved; } SP_DEVICE_INTERFACE_DATA;
typedef struct { DWORD cbSize; WCHAR DevicePath[1]; } SP_DEVICE_INTERFACE_DETAIL_DATA;
typedef struct _OVERLAPPED
{
    ULONG_PTR Internal;
    ULONG_PTR InternalHigh;
    DWORD Offset;
    DWORD OffsetHigh;
    HANDLE hEvent;
} OVERLAPPED;

typedef enum { XLL_ERROR = 1, XLL_WARNING, XLL_INFO, XLL_DEBUG, XLL_TRACE } XENCONTROL_LOG_LEVEL;
typedef void XENCONTROL_LOGGER(IN XENCONTROL_LOG_LEVEL LogLevel, IN const CHAR *Function, IN const WCHAR *Message,
    IN va_list Args);
#define Log(level, format, ...) _Log(Xc->Logger, level, Xc->LogLevel, __FUNCTION__, format, ##__VA_ARGS__)

#include HDR_INC

static const GUID GUID_INTERFACE_XENIFACE;
static int g_device_object, g_devinfo_object;
static int g_device_open, g_devinfo_open, g_events;
static int g_dangling_writes, g_blocked_forever, g_next_address;
static int g_closed_with_uncancelled, g_cancel_calls;
static void *g_frame;

struct fake_event { int signaled; };
/* phase 0: pending, 1: Internal is written and the APC is queued, 2: complete */
struct pending { void *address; OVERLAPPED *ov; int phase; HANDLE event; };
static struct pending g_pending[8];
static int g_pending_count;

static int is_dead_stack(const void *p)
{
    return (const char *)p < (const char *)g_frame && (const char *)p > (const char *)g_frame - (1 << 20);
}

/* the driver completes the IRP: IopCompleteRequest() is queued as an APC of the issuing thread */
static void complete(struct pending *p, ULONG_PTR status)
{
    if (is_dead_stack(p->ov))
        g_dangling_writes++;
    else
        p->ov->Internal = status;
    p->phase = 1;
}

/* the APC: it writes the byte count and sets the event, and the OVERLAPPED must still exist */
static void run_apc(struct pending *p)
{
    if (p->phase != 1)
        return;

    if (is_dead_stack(p->ov))
    {
        g_dangling_writes++;
    }
    else
    {
        p->ov->InternalHigh = 0;
        if (p->ov->hEvent)
            ((struct fake_event *)p->ov->hEvent)->signaled = 1;
    }
    p->phase = 2;
}

static void run_pending_apcs(void)
{
    for (int i = 0; i < g_pending_count; i++)
        run_apc(&g_pending[i]);
}

static int active_requests(void)
{
    int count = 0;

    for (int i = 0; i < g_pending_count; i++)
        count += g_pending[i].phase != 2;
    return count;
}

static BOOL pend(void *address, OVERLAPPED *ov)
{
    g_pending[g_pending_count].address = address;
    g_pending[g_pending_count].ov = ov;
    g_pending[g_pending_count].event = ov->hEvent;
    g_pending[g_pending_count].phase = 0;
    g_pending_count++;
    ov->Internal = STATUS_PENDING;
    SetLastError(ERROR_IO_PENDING);
    return FALSE;
}

static VARIANT_SHIM HANDLE CreateEvent(void *attributes, BOOL manualReset, BOOL initialState, const WCHAR *name)
{
    (void)attributes; (void)manualReset; (void)initialState; (void)name;
    g_events++;
    return calloc(1, sizeof(struct fake_event));
}

static BOOL CloseHandle(HANDLE handle)
{
    if (handle == &g_device_object)
    {
        /* the cleanup of the file object leaves the requests of the IRP queue pending */
        for (int i = 0; i < g_pending_count; i++)
        {
            if (g_pending[i].phase == 0)
                g_closed_with_uncancelled++;
        }
        g_device_open--;
        return TRUE;
    }
    g_events--;
    free(handle);
    return TRUE;
}

/* a NULL OVERLAPPED cancels the requests of every thread on the handle */
static VARIANT_SHIM BOOL CancelIoEx(HANDLE file, OVERLAPPED *ov)
{
    int found = 0;

    g_cancel_calls++;
    if (file != &g_device_object)
    {
        SetLastError(ERROR_INVALID_HANDLE);
        return FALSE;
    }
    for (int i = 0; i < g_pending_count; i++)
    {
        if (g_pending[i].phase == 0 && (ov == NULL || g_pending[i].ov == ov))
        {
            complete(&g_pending[i], STATUS_CANCELLED);
            found = 1;
        }
    }
    if (!found)
        SetLastError(ERROR_NOT_FOUND);
    return found;
}

/* the wait lets the APC of the request run, as a wait on a thread does */
static VARIANT_SHIM DWORD WaitForSingleObject(HANDLE handle, DWORD milliseconds)
{
    (void)milliseconds;
    for (int i = 0; i < g_pending_count; i++)
    {
        if (g_pending[i].event == handle)
            run_apc(&g_pending[i]);
    }
    if (((struct fake_event *)handle)->signaled)
        return WAIT_OBJECT_0;
    g_blocked_forever++;
    return WAIT_FAILED;
}

static BOOL DeviceIoControl(HANDLE device, DWORD code, void *in, DWORD inSize, void *out, DWORD outSize,
    DWORD *returned, OVERLAPPED *ov)
{
    (void)device; (void)inSize; (void)outSize;
    *returned = 0;
    if (code == IOCTL_XENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_V2)
    {
        XENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_IN_V2 *request = in;
        XENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_OUT_V2 *result = out;

        result->Address = (PVOID)(uintptr_t)(0x10000000 + 0x10000 * g_next_address++);
        for (ULONG i = 0; i < request->NumberPages; i++)
            result->References[i] = 100 + i;
        return pend(result->Address, ov);
    }
    if (code == IOCTL_XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_V2)
    {
        XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT_V2 *result = out;

        result->Address = (PVOID)(uintptr_t)(0x20000000 + 0x10000 * g_next_address++);
        return pend(result->Address, ov);
    }
    if (code == IOCTL_XENIFACE_GNTTAB_REVOKE_FOREIGN_ACCESS_V2 || code == IOCTL_XENIFACE_GNTTAB_UNMAP_FOREIGN_PAGES_V2)
    {
        XENIFACE_GNTTAB_REVOKE_FOREIGN_ACCESS_IN_V2 *request = in;

        for (int i = 0; i < g_pending_count; i++)
        {
            if (g_pending[i].phase == 0 && g_pending[i].address == request->Address)
            {
                complete(&g_pending[i], 0);
                return TRUE;
            }
        }
        SetLastError(ERROR_NOT_FOUND);
        return FALSE;
    }
    SetLastError(ERROR_INVALID_PARAMETER);
    return FALSE;
}

static HDEVINFO SetupDiGetClassDevs(const GUID *guid, const WCHAR *enumerator, HWND parent, DWORD flags)
{
    (void)guid; (void)enumerator; (void)parent; (void)flags;
    g_devinfo_open++;
    return &g_devinfo_object;
}

static VARIANT_SHIM BOOL SetupDiDestroyDeviceInfoList(HDEVINFO list)
{
    (void)list;
    g_devinfo_open--;
    return TRUE;
}

static BOOL SetupDiEnumDeviceInterfaces(HDEVINFO list, void *info, const GUID *guid, DWORD index,
    SP_DEVICE_INTERFACE_DATA *data)
{
    (void)list; (void)info; (void)guid; (void)index; (void)data;
    return TRUE;
}

static BOOL SetupDiGetDeviceInterfaceDetail(HDEVINFO list, SP_DEVICE_INTERFACE_DATA *data,
    SP_DEVICE_INTERFACE_DETAIL_DATA *detail, DWORD size, DWORD *required, void *info)
{
    (void)list; (void)data; (void)size; (void)info;
    if (!detail)
    {
        *required = sizeof(DWORD) + 32 * sizeof(WCHAR);
        SetLastError(ERROR_INSUFFICIENT_BUFFER);
        return FALSE;
    }
    wcscpy(detail->DevicePath, L"\\\\?\\xeniface");
    return TRUE;
}

static HANDLE CreateFile(const WCHAR *path, DWORD access, DWORD share, void *security, DWORD disposition,
    DWORD attributes, HANDLE templ)
{
    (void)path; (void)access; (void)share; (void)security; (void)disposition; (void)attributes; (void)templ;
    g_device_open++;
    return &g_device_object;
}

#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wsign-compare"
#pragma GCC diagnostic ignored "-Wdiscarded-qualifiers"
#include SRC_INC
#pragma GCC diagnostic pop

static PXENCONTROL_CONTEXT open_context(void *caller_frame)
{
    PXENCONTROL_CONTEXT xc = NULL;

    g_frame = caller_frame;
    XcOpen(NULL, &xc);
    return xc;
}

static int case_grant_outlives_the_call(void)
{
    PXENCONTROL_CONTEXT xc = open_context(__builtin_frame_address(0));
    PVOID shared = NULL;
    ULONG references[2] = { 0, 0 };
    DWORD status;

    status = XcGnttabPermitForeignAccess2(xc, 1, NULL, 2, 0, 0, 0, &shared, references);
    CHECK(status == ERROR_SUCCESS && shared != NULL, "the grant is made");
    CHECK(references[0] == 100 && references[1] == 101, "the references reach the caller");

    dirty_stack();
    status = XcGnttabRevokeForeignAccess(xc, shared);
    CHECK(status == ERROR_SUCCESS, "the grant is revoked");
    CHECK(g_dangling_writes == 0, "the driver does not write into a stack frame that has returned");
    CHECK(g_blocked_forever == 0, "revoke does not wait for an event that is never set");

    XcClose(xc);
    CHECK(g_device_open == 0 && g_events == 0, "the device handle and the events are closed");
    return harness_finish();
}

static int case_map_outlives_the_call(void)
{
    PXENCONTROL_CONTEXT xc = open_context(__builtin_frame_address(0));
    PVOID mapped = NULL;
    ULONG references[2] = { 7, 8 };
    DWORD status;

    status = XcGnttabMapForeignPages(xc, 1, 2, references, 0, 0, 0, &mapped);
    CHECK(status == ERROR_SUCCESS && mapped != NULL, "the pages are mapped");

    dirty_stack();
    status = XcGnttabUnmapForeignPages(xc, mapped);
    CHECK(status == ERROR_SUCCESS, "the pages are unmapped");
    CHECK(g_dangling_writes == 0, "the driver does not write into a stack frame that has returned");
    CHECK(g_blocked_forever == 0, "unmap does not wait for an event that is never set");

    XcClose(xc);
    CHECK(g_device_open == 0 && g_events == 0, "the device handle and the events are closed");
    return harness_finish();
}

static int case_two_grants_revoked_out_of_order(void)
{
    PXENCONTROL_CONTEXT xc = open_context(__builtin_frame_address(0));
    PVOID first = NULL, second = NULL;
    ULONG references[1];

    XcGnttabPermitForeignAccess2(xc, 1, NULL, 1, 0, 0, 0, &first, references);
    XcGnttabPermitForeignAccess2(xc, 1, NULL, 1, 0, 0, 0, &second, references);
    dirty_stack();
    XcGnttabRevokeForeignAccess(xc, first);
    dirty_stack();
    XcGnttabRevokeForeignAccess(xc, second);

    CHECK(g_dangling_writes == 0, "no completion writes into a stack frame that has returned");
    CHECK(g_blocked_forever == 0, "each revoke finds the request of its own grant");
    XcClose(xc);
    return harness_finish();
}

static int case_close_with_a_request_pending(void)
{
    PXENCONTROL_CONTEXT xc = open_context(__builtin_frame_address(0));
    PVOID shared = NULL;
    ULONG references[1];

    XcGnttabPermitForeignAccess2(xc, 1, NULL, 1, 0, 0, 0, &shared, references);
    dirty_stack();
    XcClose(xc);

    CHECK(g_closed_with_uncancelled == 0, "CancelIoEx() cancels the request before the handle is closed");
    CHECK(g_cancel_calls > 0, "CancelIoEx() is called");
    CHECK(g_blocked_forever == 0, "the wait at close is for a request that was cancelled");
    CHECK(active_requests() == 0, "no request is left pending in the driver");
    CHECK(g_dangling_writes == 0, "cancelling the request does not write into a stack frame that has returned");
    CHECK(g_device_open == 0 && g_events == 0, "the device handle and the events are closed");
    return harness_finish();
}

/* A request that was cancelled finishes later, and the OVERLAPPED may not be freed before. */
static int case_close_waits_for_the_cancelled_request(void)
{
    PXENCONTROL_CONTEXT xc = open_context(__builtin_frame_address(0));
    PVOID shared = NULL, mapped = NULL;
    ULONG references[1] = { 5 };

    XcGnttabPermitForeignAccess2(xc, 1, NULL, 1, 0, 0, 0, &shared, references);
    XcGnttabMapForeignPages(xc, 1, 1, references, 0, 0, 0, &mapped);
    XcClose(xc);

    /* the APC of a request that XcClose() freed too early writes into freed memory, and ASan stops it here */
    run_pending_apcs();
    CHECK(active_requests() == 0, "every request completed before XcClose() returned");
    CHECK(g_events == 0, "the events of the requests are closed");
    return harness_finish();
}

/* The first step of a completion is visible before the second one has run. */
static int case_revoke_waits_for_the_completion(void)
{
    PXENCONTROL_CONTEXT xc = open_context(__builtin_frame_address(0));
    PVOID shared = NULL;
    ULONG references[1];

    XcGnttabPermitForeignAccess2(xc, 1, NULL, 1, 0, 0, 0, &shared, references);
    XcGnttabRevokeForeignAccess(xc, shared);

    /* the APC of the request that was revoked writes into freed memory if the revoke did not wait for it */
    run_pending_apcs();
    CHECK(g_dangling_writes == 0, "the completion does not write into a stack frame that has returned");
    CHECK(g_blocked_forever == 0, "revoke waits for the event of the request");
    CHECK(active_requests() == 0, "the request completed before revoke returned");
    XcClose(xc);
    CHECK(g_events == 0, "the events of the requests are closed");
    return harness_finish();
}

int main(int argc, char **argv)
{
    static const struct
    {
        const char *name;
        int (*run)(void);
    } cases[] = {
        { "grant_outlives_the_call", case_grant_outlives_the_call },
        { "map_outlives_the_call", case_map_outlives_the_call },
        { "two_grants_revoked_out_of_order", case_two_grants_revoked_out_of_order },
        { "close_with_a_request_pending", case_close_with_a_request_pending },
        { "close_waits_for_the_cancelled_request", case_close_waits_for_the_cancelled_request },
        { "revoke_waits_for_the_completion", case_revoke_waits_for_the_completion },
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
