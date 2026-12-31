/*
 * Source-bound test for HandleKeymapNotify() of qubes-gui-agent-windows (gui-agent/vchan-handlers.c), cut out of
 * the file, with BitSet() and IsKeyDown(), at the base commit and at the patched commit (SRC_INC).
 *
 * The model gives the function the key map that the GUI daemon sends (an X11 key vector: bit N is set when the
 * key with the X11 keycode N is down) and the keys that Windows reports as down, and it records the key events
 * that the function injects. g_X11ToVk holds the nine modifier entries of the table in xorg-keymap.c (verify.sh
 * compares them with the file).
 *
 * Run:  ./h_gui_keymap CASE      (one case per process)
 */
#include "winshim.h"

#define INPUT_KEYBOARD 1
#define KEYEVENTF_KEYUP 2
#define VK_LSHIFT 0xA0
#define VK_RSHIFT 0xA1
#define VK_LCONTROL 0xA2
#define VK_RCONTROL 0xA3
#define VK_LMENU 0xA4
#define VK_RMENU 0xA5
#define VK_LWIN 0x5B
#define VK_RWIN 0x5C
#define VK_APPS 0x5D

typedef struct
{
    DWORD type;
    struct
    {
        WORD wVk;
        WORD wScan;
        DWORD dwFlags;
        DWORD time;
        ULONG_PTR dwExtraInfo;
    } ki;
} INPUT;

static void *g_Vchan;
static WORD g_X11ToVk[256];
static BYTE g_remote_keys[32];
static unsigned char g_local_down[256];
static struct
{
    WORD vk;
    DWORD flags;
} g_injected[16];
static int g_injected_count;

static BOOL VchanReceiveBuffer(void *vchan, void *buffer, size_t size, const WCHAR *what)
{
    (void)vchan; (void)what;
    memcpy(buffer, g_remote_keys, size);
    return TRUE;
}

static SHORT GetAsyncKeyState(int vk)
{
    return g_local_down[vk] ? (SHORT)0x8000 : 0;
}

static UINT SendInput(UINT count, INPUT *inputs, int size)
{
    (void)size;
    g_injected[g_injected_count].vk = inputs[0].ki.wVk;
    g_injected[g_injected_count].flags = inputs[0].ki.dwFlags;
    g_injected_count++;
    return count;
}

#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wsign-compare"
#include SRC_INC
#pragma GCC diagnostic pop

static void init_state(void)
{
    g_X11ToVk[50] = VK_LSHIFT;
    g_X11ToVk[37] = VK_LCONTROL;
    g_X11ToVk[64] = VK_LMENU;
    g_X11ToVk[62] = VK_RSHIFT;
    g_X11ToVk[105] = VK_RCONTROL;
    g_X11ToVk[108] = VK_RMENU;
    g_X11ToVk[133] = VK_LWIN;
    g_X11ToVk[134] = VK_RWIN;
    g_X11ToVk[135] = VK_APPS;
}

static void remote_down(int keycode)
{
    g_remote_keys[keycode / 8] |= (BYTE)(1 << (keycode % 8));
}

static int case_held_modifiers_stay(void)
{
    init_state();
    remote_down(50);
    remote_down(37);
    remote_down(64);
    g_local_down[VK_LSHIFT] = g_local_down[VK_LCONTROL] = g_local_down[VK_LMENU] = 1;

    CHECK(HandleKeymapNotify() == ERROR_SUCCESS, "the message is handled");
    CHECK(g_injected_count == 0, "modifiers that the GUI daemon reports as down stay down");
    return harness_finish();
}

static int case_stale_modifier_released(void)
{
    init_state();
    g_local_down[VK_LCONTROL] = 1;

    CHECK(HandleKeymapNotify() == ERROR_SUCCESS, "the message is handled");
    CHECK(g_injected_count == 1, "one key event is sent");
    CHECK(g_injected[0].vk == VK_LCONTROL && g_injected[0].flags == KEYEVENTF_KEYUP,
        "it releases the left Control key that the GUI daemon does not report as down");
    return harness_finish();
}

static int case_only_the_stale_one_is_released(void)
{
    init_state();
    remote_down(50);
    g_local_down[VK_LSHIFT] = g_local_down[VK_LCONTROL] = 1;

    CHECK(HandleKeymapNotify() == ERROR_SUCCESS, "the message is handled");
    CHECK(g_injected_count == 1, "only one key event is sent");
    CHECK(g_injected_count >= 1 && g_injected[0].vk == VK_LCONTROL && g_injected[0].flags == KEYEVENTF_KEYUP,
        "it is the release of Control, which is up on the GUI daemon side, and not of Shift");
    return harness_finish();
}

static int case_menu_key_stays(void)
{
    init_state();
    remote_down(135);
    g_local_down[VK_APPS] = 1;

    CHECK(HandleKeymapNotify() == ERROR_SUCCESS, "the message is handled");
    CHECK(g_injected_count == 0, "the last entry of the modifier list, keycode 135, is looked up by its keycode");
    return harness_finish();
}

static const struct harness_case cases[] = {
    { "held_modifiers_stay", case_held_modifiers_stay },
    { "stale_modifier_released", case_stale_modifier_released },
    { "only_the_stale_one_is_released", case_only_the_stale_one_is_released },
    { "menu_key_stays", case_menu_key_stays },
};

HARNESS_MAIN(cases)
