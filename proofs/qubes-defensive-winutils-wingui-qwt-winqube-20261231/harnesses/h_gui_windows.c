/*
 * Source-bound test for GetWindowData(), RemoveWindow() and AddWindowsProc() of qubes-gui-agent-windows
 * (gui-agent/main.c) and the WINDOW_DATA struct of main.h, cut out of the files at the base commit and at the
 * patched commit (SRC_INC, HDR_INC).
 *
 * The model replaces the window APIs, the messages to the GUI daemon and the window filter. malloc() and free()
 * are counted: g_live is the number of WINDOW_DATA structs that were allocated and not freed. A struct that is in
 * the list of watched windows belongs to the list, so a case frees it with free_list().
 *
 * Run:  ./h_gui_windows CASE      (one case per process)
 */
#include "winshim.h"
#include "winlist.h"

#define GWL_STYLE (-16)
#define GWL_EXSTYLE (-20)
#define GW_OWNER 4
#define WS_DISABLED 0x08000000
#define DWMWA_CLOAKED 14
#define ERROR_INVALID_WINDOW_HANDLE 1400
#define CALLBACK_SHIM

typedef intptr_t LPARAM;
typedef struct { LONG left, top, right, bottom; } RECT;

static int g_live;
static void *harness_malloc(size_t size)
{
    g_live++;
    return (malloc)(size);
}
static void harness_free(void *p)
{
    if (p)
        g_live--;
    (free)(p);
}
#define malloc(n) harness_malloc(n)
#define free(p) harness_free(p)

#include HDR_INC

static LIST_ENTRY g_WatchedWindowsList;
static HWND g_StartWindow;
static BOOL g_StartVisible, g_ShowTaskbar, g_VchanClientConnected;
static ULONG g_rect_status, g_unmap_status, g_destroy_status, g_add_status;
static BOOL g_accept;

static ULONG GetRealWindowRect(HWND window, RECT *rect)
{
    (void)window;
    if (g_rect_status == ERROR_SUCCESS)
    {
        rect->left = 10;
        rect->top = 20;
        rect->right = 110;
        rect->bottom = 220;
    }
    return g_rect_status;
}

static LONG GetWindowLong(HWND window, int index) { (void)window; (void)index; return 0; }
static BOOL IsIconic(HWND window) { (void)window; return FALSE; }
static BOOL IsWindowVisible(HWND window) { (void)window; return TRUE; }
static int GetWindowText(HWND window, WCHAR *text, int size) { (void)window; (void)size; wcscpy(text, L"title"); return 5; }
static int GetClassName(HWND window, WCHAR *text, int size) { (void)window; (void)size; wcscpy(text, L"class"); return 5; }
static HRESULT DwmGetWindowAttribute(HWND window, DWORD attribute, void *value, DWORD size)
{
    (void)window; (void)attribute; (void)size;
    *(DWORD *)value = 0;
    return 0;
}
static HWND GetWindow(HWND window, int command) { (void)window; (void)command; return NULL; }
static BOOL IsPopup(const WINDOW_DATA *entry) { (void)entry; return FALSE; }
static WINDOW_DATA *FindWindowByHandle(HWND window) { (void)window; return NULL; }
static BOOL ShouldAcceptWindow(const WINDOW_DATA *data) { (void)data; return g_accept; }
static ULONG SendWindowUnmap(HWND window) { (void)window; return g_unmap_status; }
static ULONG SendWindowDestroy(HWND window) { (void)window; return g_destroy_status; }

static ULONG AddWindow(WINDOW_DATA *entry)
{
    InsertTailList(&g_WatchedWindowsList, &entry->ListEntry);
    return g_add_status;
}

#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wsign-compare"
#include SRC_INC
#pragma GCC diagnostic pop

static void free_list(void)
{
    while (g_WatchedWindowsList.Flink != &g_WatchedWindowsList)
    {
        WINDOW_DATA *entry = CONTAINING_RECORD(g_WatchedWindowsList.Flink, WINDOW_DATA, ListEntry);

        RemoveEntryList(&entry->ListEntry);
        free(entry);
    }
}

static WINDOW_DATA *listed_window(void)
{
    WINDOW_DATA *entry = malloc(sizeof(*entry));

    memset(entry, 0, sizeof(*entry));
    entry->Handle = (HWND)0x100;
    InsertTailList(&g_WatchedWindowsList, &entry->ListEntry);
    return entry;
}

static int case_rejected_window_is_freed(void)
{
    g_accept = FALSE;
    InitializeListHead(&g_WatchedWindowsList);

    CHECK(AddWindowsProc((HWND)0x100, 0) == TRUE, "the enumeration goes on");
    CHECK(g_WatchedWindowsList.Flink == &g_WatchedWindowsList, "a window that is rejected is not added to the list");
    CHECK(g_live == 0, "the data of the rejected window is freed");
    return harness_finish();
}

static int case_accepted_window_is_kept(void)
{
    g_accept = TRUE;
    InitializeListHead(&g_WatchedWindowsList);

    CHECK(AddWindowsProc((HWND)0x100, 0) == TRUE, "the enumeration goes on");
    CHECK(g_WatchedWindowsList.Flink != &g_WatchedWindowsList, "a window that is accepted is added to the list");
    CHECK(g_live == 1, "and its data belongs to the list");
    free_list();
    CHECK(g_live == 0, "the list frees it");
    return harness_finish();
}

static int check_removed(ULONG expected)
{
    WINDOW_DATA *entry;

    InitializeListHead(&g_WatchedWindowsList);
    entry = listed_window();
    g_VchanClientConnected = TRUE;

    CHECK(RemoveWindow(entry) == expected, "RemoveWindow() returns the status that it should");
    CHECK(g_WatchedWindowsList.Flink == &g_WatchedWindowsList, "the entry is out of the list");
    CHECK(g_live == 0, "the entry is freed");
    return harness_finish();
}

static int case_remove_unmap_fails(void)
{
    g_unmap_status = ERROR_BROKEN_PIPE;
    return check_removed(ERROR_BROKEN_PIPE);
}

static int case_remove_destroy_fails(void)
{
    g_destroy_status = ERROR_BROKEN_PIPE;
    return check_removed(ERROR_BROKEN_PIPE);
}

static int case_remove_succeeds(void)
{
    return check_removed(ERROR_SUCCESS);
}

static int case_window_data_win32_error(void)
{
    WINDOW_DATA *data = NULL;
    ULONG status;

    g_rect_status = ERROR_INVALID_WINDOW_HANDLE;
    status = GetWindowData((HWND)0x100, &data);

    CHECK(status == ERROR_INVALID_WINDOW_HANDLE, "a Win32 error code from GetRealWindowRect() is an error");
    CHECK(data == NULL, "no window data is returned");
    CHECK(g_live == 0, "nothing is allocated");
    return harness_finish();
}

static int case_window_data_hresult_error(void)
{
    WINDOW_DATA *data = NULL;
    ULONG status;

    g_rect_status = 0x80070578;
    status = GetWindowData((HWND)0x100, &data);

    CHECK(status == 0x80070578, "an HRESULT from GetRealWindowRect() is an error");
    CHECK(data == NULL && g_live == 0, "no window data is returned");
    return harness_finish();
}

static int case_window_data_ok(void)
{
    WINDOW_DATA *data = NULL;
    ULONG status = GetWindowData((HWND)0x100, &data);

    CHECK(status == ERROR_SUCCESS && data != NULL, "the window data is returned");
    CHECK(data && data->X == 10 && data->Y == 20 && data->Width == 100 && data->Height == 200,
        "with the rectangle that GetRealWindowRect() gave");
    free(data);
    CHECK(g_live == 0, "the caller owns it");
    return harness_finish();
}

static const struct harness_case cases[] = {
    { "rejected_window_is_freed", case_rejected_window_is_freed },
    { "accepted_window_is_kept", case_accepted_window_is_kept },
    { "remove_unmap_fails", case_remove_unmap_fails },
    { "remove_destroy_fails", case_remove_destroy_fails },
    { "remove_succeeds", case_remove_succeeds },
    { "window_data_win32_error", case_window_data_win32_error },
    { "window_data_hresult_error", case_window_data_hresult_error },
    { "window_data_ok", case_window_data_ok },
};

HARNESS_MAIN(cases)
