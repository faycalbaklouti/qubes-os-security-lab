/*
 * Checks for CaptureTeardown() in gui-agent/capture.c. The real capture.h is
 * used for the context type, with stand-in Direct3D and Xen headers from
 * win32-shim/. CaptureTeardown() is extracted from the real capture.c (see
 * extract_function.py), because the rest of the file needs the DXGI runtime.
 * The Xen grant revocation and the release of the framebuffer are replaced by
 * functions that record what happened.
 */
#include <assert.h>
#include <string.h>

#include "capture.h"

const char *__asan_default_options(void);
const char *__asan_default_options(void) { return "detect_leaks=0"; }

#define LogVerbose(...) ((void)0)

int g_shim_com_releases;

static DWORD g_revoke_status;
static int g_revoke_calls;
static void *g_freed_framebuffer;
static int g_virtual_free_calls;

static DWORD g_last_error;
DWORD GetLastError(void) { return g_last_error; }
void SetLastError(DWORD error) { g_last_error = error; }
BOOL CloseHandle(HANDLE handle) { (void)handle; return TRUE; }
BOOL DeleteCriticalSection(CRITICAL_SECTION *section) { (void)section; return TRUE; }
static DWORD win_perror2(DWORD status, const char *message) { (void)message; return status; }
void CaptureStop(CAPTURE_CONTEXT *ctx) { (void)ctx; }
static HRESULT ReleaseFrame(CAPTURE_CONTEXT *ctx) { (void)ctx; return 0; }
void XcClose(PXENCONTROL_CONTEXT xc) { (void)xc; }

DWORD XcGnttabRevokeForeignAccess(PXENCONTROL_CONTEXT xc, void *address)
{
    (void)xc; (void)address;
    g_revoke_calls++;
    return g_revoke_status;
}

BOOL VirtualFree(void *address, SIZE_T size, DWORD type)
{
    (void)size; (void)type;
    g_virtual_free_calls++;
    g_freed_framebuffer = address;
    return TRUE;
}

#include CAPTURE_TEARDOWN_FUNCTION

/* A context with a shared framebuffer, as CaptureInitialize() leaves it. */
static void teardown(DWORD revoke_status, void **framebuffer)
{
    static char pages[PAGE_SIZE];
    CAPTURE_CONTEXT *ctx = calloc(1, sizeof(*ctx));
    ctx->xc = (PXENCONTROL_CONTEXT)ctx;
    ctx->grant_refs = calloc(1, sizeof(ULONG));
    ctx->framebuffer = pages;
    *framebuffer = pages;
    g_revoke_status = revoke_status;
    g_revoke_calls = 0;
    g_virtual_free_calls = 0;
    g_freed_framebuffer = NULL;
    CaptureTeardown(ctx);
}

int main(void)
{
    int failed = 0;
    void *framebuffer;
    int pass;

    teardown(ERROR_SUCCESS, &framebuffer);
    pass = g_revoke_calls == 1 && g_virtual_free_calls == 1 && g_freed_framebuffer == framebuffer;
    printf("CASE keep-framebuffer-is-freed-after-its-grants-are-revoked %s\n", pass ? "PASS" : "FAIL");
    failed |= !pass;

    /* The grants are still valid, so the GUI domain can still map the pages. */
    teardown(ERROR_UNIDENTIFIED_ERROR, &framebuffer);
    pass = g_revoke_calls == 1 && g_virtual_free_calls == 0;
    printf("CASE fix-framebuffer-is-kept-if-revoking-its-grants-fails %s\n", pass ? "PASS" : "FAIL");
    failed |= !pass;
    return failed;
}
