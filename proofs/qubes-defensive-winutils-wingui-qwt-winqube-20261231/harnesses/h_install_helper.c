/*
 * Source-bound test for ApproveTestSign() of qubes-installer-qubes-os-windows-tools
 * (src/install-helper/install-helper.c), cut out of the file at the base commit and at the patched commit
 * (SRC_INC).
 *
 * The model has a "Windows Security" window that is already in the foreground and records the key events that
 * the function sends. Each case runs the function right after dirty_stack(), so that a field that it leaves
 * unset holds what was on the stack, as in a running process.
 *
 * Run:  ./h_install_helper CASE      (one case per process)
 */
#include "winshim.h"

#define INPUT_KEYBOARD 1
#define KEYEVENTF_KEYUP 2
#define SW_SHOW 5
#define VK_NUMPAD9 0x69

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

static INPUT g_sent[2];
static UINT g_sent_count;

static HWND FindWindow(const WCHAR *class_name, const WCHAR *title)
{
    (void)class_name; (void)title;
    return (HWND)0x10;
}
static HWND GetForegroundWindow(void) { return (HWND)0x10; }
static DWORD GetWindowThreadProcessId(HWND window, DWORD *pid) { (void)window; (void)pid; return 1; }
static DWORD GetCurrentThreadId(void) { return 2; }
static BOOL AttachThreadInput(DWORD from, DWORD to, BOOL attach) { (void)from; (void)to; (void)attach; return TRUE; }
static BOOL BringWindowToTop(HWND window) { (void)window; return TRUE; }
static BOOL ShowWindow(HWND window, int command) { (void)window; (void)command; return TRUE; }
static void Sleep(DWORD milliseconds) { (void)milliseconds; }

static UINT SendInput(UINT count, INPUT *inputs, int size)
{
    (void)size;
    g_sent_count = count;
    for (UINT i = 0; i < count && i < 2; i++)
        g_sent[i] = inputs[i];
    return count;
}

#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wunused-parameter"
#include SRC_INC
#pragma GCC diagnostic pop

static void run(void)
{
    dirty_stack();
    ApproveTestSign(NULL);
}

static int case_inputs_are_zeroed(void)
{
    run();

    CHECK(g_sent_count == 2, "a key press and a key release are sent");
    CHECK(g_sent[0].ki.dwFlags == 0, "the key press has no flags");
    CHECK(g_sent[0].ki.wScan == 0 && g_sent[0].ki.time == 0 && g_sent[0].ki.dwExtraInfo == 0,
        "its scan code, time and extra information are zero");
    CHECK(g_sent[1].ki.wScan == 0 && g_sent[1].ki.time == 0 && g_sent[1].ki.dwExtraInfo == 0,
        "the same holds for the key release");
    return harness_finish();
}

static int case_key_is_the_i_key(void)
{
    run();

    CHECK(g_sent_count == 2, "a key press and a key release are sent");
    CHECK(g_sent[0].ki.wVk == 'I' && g_sent[1].ki.wVk == 'I', "the virtual key code is the one of the I key, 0x49");
    CHECK(g_sent[0].ki.wVk != VK_NUMPAD9, "it is not the code of the numpad 9 key");
    return harness_finish();
}

static int case_release_follows_the_press(void)
{
    run();

    CHECK(g_sent[0].type == INPUT_KEYBOARD && g_sent[1].type == INPUT_KEYBOARD, "both events are keyboard events");
    CHECK(g_sent[1].ki.dwFlags == KEYEVENTF_KEYUP, "the second one is a key release");
    return harness_finish();
}

static const struct harness_case cases[] = {
    { "inputs_are_zeroed", case_inputs_are_zeroed },
    { "key_is_the_i_key", case_key_is_the_i_key },
    { "release_follows_the_press", case_release_follows_the_press },
};

HARNESS_MAIN(cases)
