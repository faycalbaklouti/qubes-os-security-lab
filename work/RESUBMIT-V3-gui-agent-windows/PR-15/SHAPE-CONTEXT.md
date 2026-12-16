# Shape round context: QubesOS/qubes-gui-agent-windows#15

Tree under review: 8c30669529b5ca649e7c070cfc5ed9d5d230a2e7 (git rev-parse HEAD^{tree}), commit 8189d44b on master e32cf3a0. The tree is byte-identical to the PR head 582914b6 that omeg approved on 2026-12-10 18:48 after asking (review 6284104768, inline r4875759309, r4875851119) for: NUM_PAGES from qubes-gui-protocol.h instead of the local macros; the capture context dimensions in SendWindowCreate(NULL); and 'capture path should own active dimensions, resize thread handle mode changing and registry'. Only the commit message is new.

Owner: the capture context (GetDuplication() sets width/height, ShareFramebuffer() sizes grant_refs). StartFrameProcessing() is the one path that hands a new capture to the GUI daemon.
Counts base -> head: writers of g_ScreenWidth/g_ScreenHeight 1 (SetVideoMode) -> 1 (StartFrameProcessing); page count from w*h: 2 calls of FRAMEBUFFER_PAGE_COUNT -> 2 calls of NUM_PAGES((size_t)w*h*4) in the same two functions (CAPTURE_CONTEXT has no page-count field); C4200 include wrapper 1 (vchan.h) -> 2 (vchan.h, capture.c, which does not include vchan.h). 35 changed non-test lines: about 6 fix the grants call, the rest are the three requested changes. The repository has no unit tests.

## Base excerpts (master e32cf3a0)
```c
// all uses of the globals and macros on base:
// gui-agent/main.c:59:DWORD g_ScreenHeight;
// gui-agent/main.c:60:DWORD g_ScreenWidth;
// gui-agent/main.c:732:        if (g_ScreenWidth != g_HostScreenWidth || g_ScreenHeight != g_HostScreenHeight)
// gui-agent/main.c:1027:            SendWindowDamageEvent(NULL, 0, 0, g_ScreenWidth, g_ScreenHeight);
// gui-agent/main.c:1153:    status = SendScreenGrants(FRAMEBUFFER_PAGE_COUNT(g_ScreenWidth, g_ScreenHeight), (*capture)->grant_refs);
// gui-agent/main.c:1155:        return win_perror2(status, "SendScreenGrants");
// gui-agent/util.c:325:    ULONG stride = g_ScreenWidth * 4;
// gui-agent/util.c:336:        rect->right = g_ScreenWidth - 1;
// gui-agent/send.h:51:ULONG SendScreenGrants(IN size_t numGrants, IN const ULONG* refs);
// gui-agent/resolution.c:165:    if (width == g_ScreenWidth && height == g_ScreenHeight)
// gui-agent/resolution.c:176:        LogDebug("SetVideoModeInternal failed: 0x%x, keeping original resolution %lux%lu", status, g_ScreenWidth, g_ScreenHeight);
// gui-agent/resolution.c:180:        g_ScreenWidth = width;
// gui-agent/resolution.c:181:        g_ScreenHeight = height;
// gui-agent/resolution.c:183:        CfgWriteDword(NULL, REG_CONFIG_FULLSCREEN_WIDTH_VALUE, g_ScreenWidth, NULL);
// gui-agent/resolution.c:184:        CfgWriteDword(NULL, REG_CONFIG_FULLSCREEN_HEIGHT_VALUE, g_ScreenHeight, NULL);
// gui-agent/capture.c:354:    size_t page_count = FRAMEBUFFER_PAGE_COUNT(ctx->width, ctx->height);
// gui-agent/vchan-handlers.c:274:    inputEvent.mi.dx = (buttonMsg.x + rect.left) * 65535 / g_ScreenWidth;
// gui-agent/vchan-handlers.c:275:    inputEvent.mi.dy = (buttonMsg.y + rect.top) * 65535 / g_ScreenHeight;
// gui-agent/vchan-handlers.c:359:    inputEvent.mi.dx = x * 65535 / g_ScreenWidth;
// gui-agent/vchan-handlers.c:360:    inputEvent.mi.dy = y * 65535 / g_ScreenHeight;
// gui-agent/vchan-handlers.c:471:        if (g_ScreenWidth == configureMsg.width && g_ScreenHeight == configureMsg.height)
// gui-agent/capture.h:31:#define ALIGN(x, a)	(((x) + (a) - 1) & ~((a) - 1))
// gui-agent/capture.h:32:#define	FRAMEBUFFER_PAGE_COUNT(width, height)	(ALIGN(((width)*(height)*4), PAGE_SIZE) / PAGE_SIZE)
// gui-agent/main.h:31:extern DWORD g_ScreenHeight;
// gui-agent/main.h:32:extern DWORD g_ScreenWidth;
// gui-agent/send.c:40:ULONG SendScreenGrants(IN size_t numGrants, IN const ULONG* refs)
// gui-agent/send.c:76:    dumpHdr.width = g_ScreenWidth;
// gui-agent/send.c:77:    dumpHdr.height = g_ScreenHeight;
// gui-agent/send.c:325:    if (!windowData || (windowData->Width == g_ScreenWidth && windowData->Height == g_ScreenHeight))
// gui-agent/send.c:335:        if (g_ScreenWidth == g_HostScreenWidth && g_ScreenHeight == g_HostScreenHeight)
{
    LogVerbose("start");
    AttachToInputDesktop();
    // Initialize capture interfaces, this also initializes framebuffer PFNs
    *capture = CaptureInitialize(newFrameEvent, captureErrorEvent);
    if (!(*capture))
        return win_perror("CaptureInitialize");

    ULONG status;
    // send whole screen window, needed even in seamless mode
    status = SendWindowCreate(NULL);
    if (ERROR_SUCCESS != status)
        return win_perror2(status, "SendWindowCreate(NULL)");

    g_LocalScreenDestroyed = FALSE;

    // send the whole screen framebuffer map
    status = SendScreenGrants(FRAMEBUFFER_PAGE_COUNT(g_ScreenWidth, g_ScreenHeight), (*capture)->grant_refs);
    if (ERROR_SUCCESS != status)
        return win_perror2(status, "SendScreenGrants");

    // this (re)initializes watched windows list
    status = SetSeamlessMode(g_SeamlessMode, TRUE);
    if (ERROR_SUCCESS != status)
        return win_perror2(status, "SetSeamlessMode");

    status = CaptureStart(*capture);
    if (ERROR_SUCCESS != status)
        return win_perror2(status, "CaptureStart");

    LogVerbose("end");
    return ERROR_SUCCESS;
}

// CaptureTeardown() must be called separately after gui daemon confirms screen destruction

ULONG SetVideoMode(IN ULONG width, IN ULONG height)
{
    LogVerbose("%lu x %lu", width, height);

    DWORD mode = SelectSupportedMode(width, height);

    width = g_SupportedModes.Dimensions[mode].x;
    height = g_SupportedModes.Dimensions[mode].y;

    if (width == g_ScreenWidth && height == g_ScreenHeight)
    {
        LogDebug("No change");
        return ERROR_SUCCESS;
    }

    ULONG status = SetVideoModeInternal(width, height);
    if (ERROR_SUCCESS != status)
    {
        g_SeamlessMode = FALSE;

        LogDebug("SetVideoModeInternal failed: 0x%x, keeping original resolution %lux%lu", status, g_ScreenWidth, g_ScreenHeight);
    }
    else
    {
        g_ScreenWidth = width;
        g_ScreenHeight = height;
        // save last-set resolution to use on next startup
        CfgWriteDword(NULL, REG_CONFIG_FULLSCREEN_WIDTH_VALUE, g_ScreenWidth, NULL);
        CfgWriteDword(NULL, REG_CONFIG_FULLSCREEN_HEIGHT_VALUE, g_ScreenHeight, NULL);
    }

    return status;
}
static_assert(sizeof(ULONG) == sizeof(uint32_t), "ULONG has a different size than uint32_t");

ULONG SendScreenGrants(IN size_t numGrants, IN const ULONG* refs)
{
    ULONG status = ERROR_INVALID_PARAMETER;
    struct msg_hdr header;
    struct msg_window_dump_hdr dumpHdr;

    LogVerbose("start");

    if (refs == NULL)
    {
        LogError("grant refs are NULL");
        goto end;
    }

    if (numGrants == 0 || numGrants > MAX_GRANT_REFS_COUNT)
    {
        LogError("invalid grant count: %lu", numGrants);
        goto end;
    }

    header.type = MSG_WINDOW_DUMP;
    header.window = 0; // screen
    size_t untrusted_len = sizeof(dumpHdr) + numGrants * sizeof(ULONG);
    assert(untrusted_len < UINT32_MAX);
    header.untrusted_len = (uint32_t)untrusted_len;

    EnterCriticalSection(&g_VchanCriticalSection);
    if (!VCHAN_SEND(header, L"MSG_WINDOW_DUMP"))
    {
        LeaveCriticalSection(&g_VchanCriticalSection);
        status = win_perror2(ERROR_UNIDENTIFIED_ERROR, "VCHAN_SEND(header)");
        goto end;
    }

    dumpHdr.type = WINDOW_DUMP_TYPE_GRANT_REFS;
    dumpHdr.bpp = 32;
    dumpHdr.width = g_ScreenWidth;
    dumpHdr.height = g_ScreenHeight;

    if (!VCHAN_SEND(dumpHdr, L"dumpHdr"))
    {
        LeaveCriticalSection(&g_VchanCriticalSection);
        status = win_perror2(ERROR_UNIDENTIFIED_ERROR, "VCHAN_SEND(dumpHdr)");
        goto end;
    }

    status = ERROR_SUCCESS;
    if (!VchanSendBuffer(g_Vchan, refs, numGrants * sizeof(ULONG), L"refs"))
    {
        status = win_perror2(ERROR_UNIDENTIFIED_ERROR, "VchanSendBuffer(grants)");
    }
    LeaveCriticalSection(&g_VchanCriticalSection);

end:
    LogVerbose("end (%x)", status);

    return status;
}

ULONG SendWindowCreate(IN const WINDOW_DATA *windowData)
{
    WINDOWINFO wi;
    struct msg_hdr header;
    struct msg_create createMsg;
    ULONG status;

    if (!g_VchanClientConnected)
        return ERROR_SUCCESS;

    wi.cbSize = sizeof(wi);
    // special case for full screen
    if (windowData == NULL)
    {
        LogDebug("fullscreen");
        // TODO: multiple screens?
        wi.rcWindow.left = 0;
        wi.rcWindow.top = 0;

        wi.rcWindow.right = GetSystemMetrics(SM_CXSCREEN);
        wi.rcWindow.bottom = GetSystemMetrics(SM_CYSCREEN);

        header.window = 0;
    }
    else
    {
        LogDebug("0x%x, (%d,%d) %dx%d, override=%d", windowData->Handle,
static DWORD ShareFramebuffer(IN OUT CAPTURE_CONTEXT* ctx)
{
    size_t page_count = FRAMEBUFFER_PAGE_COUNT(ctx->width, ctx->height);
    assert(page_count < ULONG_MAX);

    ctx->framebuffer = VirtualAlloc(NULL, page_count * PAGE_SIZE, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    if (!ctx->framebuffer)
        return win_perror("allocating framebuffer");

    ctx->grant_refs = malloc(page_count * sizeof(ULONG));
    if (!ctx->grant_refs)
        exit(ERROR_OUTOFMEMORY);

    void* shared = NULL;
```
