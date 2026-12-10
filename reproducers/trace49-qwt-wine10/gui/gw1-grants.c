/*
 * Win64 test driver for the screen grant list sent by the Windows GUI agent.
 *
 * Compiles the real SendScreenGrants() (gui-agent/send.c) and
 * StartFrameProcessing() (gui-agent/main.c), copied verbatim into
 * gw1-extract.inc. CaptureInitialize() is replaced: like the real one it
 * returns a capture context for the current desktop size with a grant_refs
 * array of FRAMEBUFFER_PAGE_COUNT(width, height) entries, but the array ends
 * right before an inaccessible page, so reading past it faults. The vchan is
 * replaced by VchanSendBuffer(), which copies (reads) the data like the real
 * one and prints what the GUI daemon would receive.
 *
 * usage: gw1-grants.exe <old width> <old height> <new width> <new height>
 */
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>

#include "common.h"
#include "main.h"
#include "vchan.h"
#include "send.h"
#include "capture.h"
#include "util.h"
#include <log.h>

DWORD g_ScreenWidth, g_ScreenHeight;
BOOL g_SeamlessMode = TRUE;
BOOL g_VchanClientConnected = TRUE;
BOOL g_LocalScreenDestroyed = TRUE;
CRITICAL_SECTION g_VchanCriticalSection;
struct libvchan *g_Vchan = (struct libvchan *)1;
static UINT g_NewWidth, g_NewHeight;

BOOL VchanSendBuffer(libvchan_t *vchan, const void *data, size_t size, const WCHAR *what)
{
    static BYTE copy[1 << 20];
    (void)vchan;
    wprintf(L"[vchan] sending %s, %zu bytes\n", what, size);
    fflush(stdout);
    memcpy(copy, data, size < sizeof(copy) ? size : sizeof(copy));
    if (wcscmp(what, L"dumpHdr") == 0)
    {
        const struct msg_window_dump_hdr *h = data;
        wprintf(L"[gui daemon] MSG_WINDOW_DUMP announces %ux%u\n", h->width, h->height);
    }
    return TRUE;
}

CAPTURE_CONTEXT *CaptureInitialize(HANDLE frame_event, HANDLE error_event)
{
    (void)frame_event;
    (void)error_event;
    CAPTURE_CONTEXT *ctx = calloc(1, sizeof(*ctx));
    ctx->width = g_NewWidth;
    ctx->height = g_NewHeight;
    size_t count = FRAMEBUFFER_PAGE_COUNT(ctx->width, ctx->height);
    size_t bytes = count * sizeof(ULONG);
    size_t span = (bytes + 0xfff) & ~(size_t)0xfff;
    BYTE *region = VirtualAlloc(NULL, span + 0x1000, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE);
    DWORD old;
    VirtualProtect(region + span, 0x1000, PAGE_NOACCESS, &old);
    ctx->grant_refs = (ULONG *)(region + span - bytes);
    for (size_t i = 0; i < count; i++)
        ctx->grant_refs[i] = (ULONG)(0x100 + i);
    wprintf(L"[capture] desktop is now %ux%u: grant_refs has %zu entries (%zu bytes)\n",
            ctx->width, ctx->height, count, bytes);
    return ctx;
}

ULONG AttachToInputDesktop(void) { return ERROR_SUCCESS; }
ULONG SendWindowCreate(IN const WINDOW_DATA *windowData) { (void)windowData; return ERROR_SUCCESS; }
ULONG SetSeamlessMode(IN BOOL seamlessMode, IN BOOL forceUpdate) { (void)seamlessMode; (void)forceUpdate; return ERROR_SUCCESS; }
HRESULT CaptureStart(IN OUT CAPTURE_CONTEXT *ctx) { (void)ctx; return S_OK; }

#include "gw1-extract.inc"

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
    if (argc < 5)
        return 2;
    InitializeCriticalSection(&g_VchanCriticalSection);
    g_ScreenWidth = wcstoul(argv[1], NULL, 0);
    g_ScreenHeight = wcstoul(argv[2], NULL, 0);
    g_NewWidth = wcstoul(argv[3], NULL, 0);
    g_NewHeight = wcstoul(argv[4], NULL, 0);
    wprintf(L"[agent] g_ScreenWidth x g_ScreenHeight = %lux%lu (last mode set by the agent)\n", g_ScreenWidth, g_ScreenHeight);
    fflush(stdout);
    CAPTURE_CONTEXT *capture = NULL;
    ULONG status = StartFrameProcessing(NULL, NULL, &capture);
    wprintf(L"[agent] StartFrameProcessing returned %lu, g_ScreenWidth x g_ScreenHeight now %lux%lu\n",
            status, g_ScreenWidth, g_ScreenHeight);
    return 0;
}
