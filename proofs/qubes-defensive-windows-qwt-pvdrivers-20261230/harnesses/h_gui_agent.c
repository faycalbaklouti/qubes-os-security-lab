/*
 * Source-bound test for SendWindowName() (send.c) and HandleMotion()
 * (vchan-handlers.c) of qubes-gui-agent-windows, cut out of the files at the
 * base commit and at the patched commit (SRC_INC), together with the
 * VCHAN_SEND_MSG macro of vchan.h.
 *
 * The model captures the bytes that the agent sends over vchan, and its lookup
 * of a watched window notes whether the caller holds g_csWatchedWindows. The
 * message structs mirror qubes-gui-protocol.h of qubes-gui-common.
 *
 * Run:  ./h_gui_agent CASE      (one case per process)
 */
#include "winshim.h"

#define MSG_WMNAME 211
#define INPUT_MOUSE 0
#define MOUSEEVENTF_MOVE 1
#define MOUSEEVENTF_ABSOLUTE 0x8000

struct msg_hdr
{
    uint32_t type;
    uint32_t window;
    uint32_t untrusted_len;
};
struct msg_wmname
{
    char data[128];
};
struct msg_motion
{
    int32_t x;
    int32_t y;
    uint32_t state;
    uint32_t is_hint;
};
typedef struct
{
    LONG X;
    LONG Y;
} WINDOW_DATA;
typedef struct
{
    LONG left, top, right, bottom;
} RECT;
typedef struct
{
    DWORD type;
    struct
    {
        LONG dx, dy;
        DWORD mouseData, dwFlags, time;
        ULONG_PTR dwExtraInfo;
    } mi;
} INPUT;

static BOOL g_VchanClientConnected = TRUE;
static CRITICAL_SECTION g_VchanCriticalSection;
static CRITICAL_SECTION g_csWatchedWindows;
static char g_DomainName[] = "win10";
static void *g_Vchan;
static ULONG g_ScreenWidth = 1920, g_ScreenHeight = 1080;

static unsigned char g_sent[256];
static int g_sent_size;
static struct msg_motion g_motion;
static WINDOW_DATA g_window_data = { 100, 200 };
static WINDOW_DATA *g_window_found = &g_window_data;
static int g_lookups, g_lookup_locked, g_inputs;
static INPUT g_input;

static HRESULT StringCchPrintfA(char *dest, size_t cch, const char *format, ...)
{
    va_list args;

    va_start(args, format);
    vsnprintf(dest, cch, format, args);
    va_end(args);
    return 0;
}

static int GetWindowTextA(HWND window, char *buffer, int size)
{
    (void)window; (void)size;
    strcpy(buffer, "title");
    return 5;
}

static BOOL VchanSendMessage(const struct msg_hdr *header, int headerSize, const void *data, int dataSize,
    const WCHAR *what)
{
    (void)header; (void)headerSize; (void)what;
    memcpy(g_sent, data, dataSize);
    g_sent_size = dataSize;
    return TRUE;
}

static BOOL VchanReceiveBuffer(void *vchan, void *buffer, size_t size, const WCHAR *what)
{
    (void)vchan; (void)what;
    memcpy(buffer, &g_motion, size);
    return TRUE;
}

static WINDOW_DATA *FindWindowByHandle(HWND window)
{
    (void)window;
    g_lookups++;
    g_lookup_locked = g_csWatchedWindows.depth > 0;
    return g_window_found;
}

static BOOL GetWindowRect(HWND window, RECT *rect)
{
    (void)window; (void)rect;
    SetLastError(ERROR_INVALID_HANDLE);
    return FALSE;
}

static UINT SendInput(UINT count, INPUT *inputs, int size)
{
    (void)size;
    g_input = inputs[0];
    g_inputs += count;
    return count;
}

#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wsign-compare"
#pragma GCC diagnostic ignored "-Wpointer-to-int-cast"
#pragma GCC diagnostic ignored "-Wint-to-pointer-cast"
#include SRC_INC
#pragma GCC diagnostic pop

static int case_window_name_cleared(void)
{
    int tail_is_zero = 1;

    dirty_stack();
    SendWindowName((HWND)0x1234, L"Title");

    CHECK(g_sent_size == 128, "the 128 byte name message is sent");
    CHECK(memcmp(g_sent, "Title", 6) == 0, "the message starts with the name and its NUL");
    for (int i = 6; i < 128; i++)
        tail_is_zero = tail_is_zero && g_sent[i] == 0;
    CHECK(tail_is_zero, "the bytes after the name are zero");
    return harness_finish();
}

static int case_motion_holds_the_window_lock(void)
{
    g_motion.x = 10;
    g_motion.y = 20;
    InitializeCriticalSection(&g_csWatchedWindows);
    HandleMotion((HWND)0x1234);

    CHECK(g_lookups == 1, "the watched window is looked up");
    CHECK(g_lookup_locked, "the lookup holds g_csWatchedWindows");
    CHECK(g_csWatchedWindows.depth == 0, "the lock is released afterwards");
    CHECK(g_inputs == 1 && g_input.mi.dx == (10 + 100) * 65535 / 1920 && g_input.mi.dy == (20 + 200) * 65535 / 1080,
        "the pointer moves to the window position plus the offset");
    return harness_finish();
}

static int case_motion_for_a_window_that_is_gone(void)
{
    g_motion.x = 10;
    g_motion.y = 20;
    g_window_found = NULL;
    InitializeCriticalSection(&g_csWatchedWindows);
    HandleMotion((HWND)0x1234);

    CHECK(g_csWatchedWindows.depth == 0, "the lock is not held after the call");
    CHECK(g_inputs == 0, "no pointer event is sent for a window that is gone");
    return harness_finish();
}

int main(int argc, char **argv)
{
    static const struct
    {
        const char *name;
        int (*run)(void);
    } cases[] = {
        { "window_name_cleared", case_window_name_cleared },
        { "motion_holds_the_window_lock", case_motion_holds_the_window_lock },
        { "motion_for_a_window_that_is_gone", case_motion_for_a_window_that_is_gone },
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
