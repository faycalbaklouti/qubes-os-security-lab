/*
 * Win64 test driver for MSG_KEYPRESS handling in the Windows GUI agent.
 *
 * Compiles the real IsKeyDown(), SynthesizeKeycode() and HandleKeypress()
 * from gui-agent/vchan-handlers.c (f5-extract.inc, copied verbatim) and links
 * the real keymap tables from gui-agent/xorg-keymap.c. Only the vchan is
 * replaced: VchanReceiveBuffer() delivers one msg_keypress with the keycode
 * given on the command line. SendInput() calls are logged, then passed to
 * the real user32 SendInput().
 *
 * usage: f5-keypress.exe <keycode>
 */
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>

#include "common.h"
#include "main.h"
#include "vchan.h"
#include "xorg-keymap.h"
#include <log.h>

struct libvchan *g_Vchan = (struct libvchan *)1;
static UINT g_TestKeycode;

BOOL VchanReceiveBuffer(libvchan_t *vchan, void *data, size_t size, const WCHAR *what)
{
    (void)vchan; (void)what;
    struct msg_keypress *k = data;
    memset(data, 0, size);
    k->type = KeyPress;
    k->keycode = g_TestKeycode;
    k->state = (GetKeyState(VK_CAPITAL) & 1) ? (1 << LockMapIndex) : 0; // no CapsLock toggle
    return TRUE;
}

static void SignalSASEvent(void)
{
}

static UINT HarnessSendInput(UINT count, LPINPUT inputs, int size)
{
    for (UINT i = 0; i < count; i++)
        wprintf(L"[agent] SendInput: vk 0x%x scancode 0x%x flags 0x%lx\n",
                inputs[i].ki.wVk, inputs[i].ki.wScan, inputs[i].ki.dwFlags);
    fflush(stdout);
    return SendInput(count, inputs, size);
}
#define SendInput HarnessSendInput

#include "f5-extract.inc"

#undef SendInput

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
    if (argc < 2)
        return 2;
    g_TestKeycode = (UINT)wcstoul(argv[1], NULL, 0);
    wprintf(L"[gui daemon] MSG_KEYPRESS keycode 0x%x (keymap table has %u entries)\n",
            g_TestKeycode, (unsigned)ARRAYSIZE(g_KeycodeToScancode));
    fflush(stdout);
    DWORD status = HandleKeypress(NULL);
    wprintf(L"[agent] HandleKeypress returned %lu\n", status);
    return 0;
}
