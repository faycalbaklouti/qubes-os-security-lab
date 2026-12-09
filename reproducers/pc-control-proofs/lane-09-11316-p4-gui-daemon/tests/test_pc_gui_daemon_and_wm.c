/*
 * Qubes OS 4.3.2 Cross-Boundary PC/RIP Control Proof Suite
 * Lane 09: qubes-gui-daemon (#11316 / QSB-128, P4-01, QSB-127, H03-02..04,
 *          P4-02 _NET_WORKAREA) and s4-dom0-wm-gui (xfwm4, i3, qubes_drv,
 *          qubes-guid screensavers, shmoverride).
 *
 * Strict non-weaponization: zero shellcode, zero ROP chains, zero payloads.
 * Uses ../../common/pc_guard.h to prove Class A1 (structurally absent PC/RIP
 * control in BOTH pre-fix and post-fix builds) and full security-invariant
 * satisfaction post-fix (-DFIX_APPLIED).
 */

#include "../../common/pc_guard.h"

#include <assert.h>
#include <inttypes.h>
#include <limits.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>

/* =========================================================================
 * Shared Constants & Types from qubes-gui-protocol.h / xside.h / xside.c
 * ========================================================================= */

#define MAX_WINDOW_WIDTH               16384
#define MAX_WINDOW_HEIGHT              16384
#define BORDER_WIDTH                   2
#define MAX_CLIPBOARD_SIZE             65000U
#define MAX_CLIPBOARD_BUFFER_SIZE      256000U
#define QUBES_GUID_MIN_CLIPBOARD_4X    0x00010008U
#define PROTOCOL_VERSION_1_8           0x00010008U
#define QUBES_NO_SHM_SEGMENT           ((uint32_t)-1)
#define MAX_OVERRIDE_REDIRECT_PCT      90ULL
#define MAX_SCREENSAVER_NAMES          10
#define MAX_MFN_COUNT                  0x100000U
#define XC_PAGE_SIZE                   4096UL
#define MAX_GRANT_REFS_COUNT           4096U

#define X_GetWindowAttributes          3
#define X_QueryTree                    15
#define X_GetProperty                  20
#define BadValue                       2
#define BadWindow                      3
#define Success                        0
#define None                           0UL
#define XA_CARDINAL                    6UL
#define IsUnmapped                     0
#define IsViewable                     2

#define MSG_MAP                        0x0000007cU
#define MSG_CONFIGURE                  0x0000007eU
#define MSG_CLIPBOARD_REQ              0x00000084U
#define MSG_CLIPBOARD_DATA             0x00000085U

#define PPosition                      (1L << 2)
#define PMinSize                       (1L << 4)
#define PMaxSize                       (1L << 5)
#define PResizeInc                     (1L << 6)
#define PBaseSize                      (1L << 8)
#define USPosition                     (1L << 0)

#define WINDOW_FLAG_FULLSCREEN         (1U << 0)
#define WINDOW_FLAG_DEMANDS_ATTENTION  (1U << 1)
#define WINDOW_FLAG_MINIMIZE           (1U << 2)

#define TRAY_BORDER                    0
#define RED_BORDER_COLOR               0xcc0000U

static inline int min_i(int a, int b) { return (a < b) ? a : b; }
static inline int max_i(int a, int b) { return (a > b) ? a : b; }

typedef unsigned long XID;
typedef unsigned long Window;
typedef unsigned long Atom;
typedef unsigned long Time;

struct msg_hdr {
    uint32_t type;
    uint32_t window;
    uint32_t untrusted_len;
};

struct msg_map_info {
    uint32_t transient_for;
    uint32_t override_redirect;
};

struct msg_configure {
    int32_t x;
    int32_t y;
    uint32_t width;
    uint32_t height;
    uint32_t override_redirect;
};

struct msg_window_hints {
    uint32_t flags;
    int32_t min_width;
    int32_t min_height;
    int32_t max_width;
    int32_t max_height;
    int32_t width_inc;
    int32_t height_inc;
    int32_t base_width;
    int32_t base_height;
};

struct msg_window_flags {
    uint32_t flags_set;
    uint32_t flags_unset;
};

typedef struct {
    long flags;
    int min_width, min_height;
    int max_width, max_height;
    int width_inc, height_inc;
    int base_width, base_height;
} MockXSizeHints;

typedef struct {
    int map_state;
    int override_redirect;
} MockXWindowAttributes;

typedef struct {
    int override_redirect;
} MockXSetWindowAttributes;

typedef struct {
    unsigned char error_code;
    unsigned char request_code;
    XID resourceid;
} MockXErrorEvent;

struct windowdata {
    XID remote_winid;
    Window local_winid;
    Window local_frame_winid;
    bool map_request_pending;
    unsigned long map_request_serial;
    int override_redirect;
    uint32_t shmseg;
    int image_width;
    int image_height;
    int x;
    int y;
    unsigned int width;
    unsigned int height;
    int is_mapped;
    int is_docked;
    int have_queued_configure;
    uint32_t flags_set;
    int fullscreen_maximize_requested;
};

typedef struct {
    int domid;
    char vmname[32];
    int log_level;
    Window root_win;
    int root_width;
    int root_height;
    int work_x;
    int work_y;
    int work_width;
    int work_height;
    Atom wm_workarea;
    Atom net_current_desktop;
    Atom frame_extents;
    int trayicon_mode;
    int invisible;
    int disable_override_redirect;
    int override_redirect_protection;
    int allow_fullscreen;
    uint32_t protocol_version;
    uint32_t clipboard_buffer_size;
    int clipboard_requested;
    Time clipboard_xevent_time;
    struct windowdata *screen_window;
    const char *screensaver_names[MAX_SCREENSAVER_NAMES];
} Ghandles;

/* =========================================================================
 * Mock X11 & Vchan State (Direct Calls Only - Zero Function Pointers)
 * ========================================================================= */

#define FB_MAX_W 256
#define FB_MAX_H 256

static struct {
    unsigned long next_serial;
    uint32_t fb[FB_MAX_H][FB_MAX_W];
    uint32_t shm_pixels[FB_MAX_H][FB_MAX_W];

    /* Root properties for _NET_CURRENT_DESKTOP and _NET_WORKAREA */
    bool has_current_desktop;
    unsigned long current_desktop_val;
    bool has_workarea;
    unsigned long workarea_vals[16];
    unsigned long workarea_nitems;

    /* Per-window X server state */
    Window server_parent;
    int server_map_state;
    int server_override_redirect;
    int server_x;
    int server_y;
    unsigned int server_w;
    unsigned int server_h;
    bool has_frame_extents;
    long frame_extents_vals[4];
    bool wm_withdrawn;

    /* Outbound vchan capture */
    struct msg_hdr last_out_hdr;
    struct msg_map_info last_out_map_info;
    uint8_t vchan_in_buf[4096];
    size_t vchan_in_len;

    /* Global clipboard state */
    int lock_held;
    Time global_clip_timestamp;
    char global_clip_data[256];
    size_t global_clip_len;
    int clip_clear_count;

    /* Heap tracking for clipboard leak check */
    size_t tracked_live_bytes;
    void *last_leaked_ptr;

    /* WM hints capture */
    MockXSizeHints last_size_hints;
} g_mock;

static void mock_reset(void) {
    memset(&g_mock, 0, sizeof(g_mock));
    g_mock.next_serial = 100UL;
}

__attribute__((noinline, used))
int x11_error_handler(const Ghandles *g, const MockXErrorEvent *ev) {
    if (ev->request_code == X_GetProperty && ev->error_code == BadWindow) {
        return 0;
    }
#ifdef FIX_APPLIED
    if ((ev->request_code == X_GetWindowAttributes ||
         ev->request_code == X_QueryTree) &&
        ev->error_code == BadWindow &&
        ev->resourceid != g->root_win) {
        return 0;
    }
#else
    if (ev->request_code == X_GetWindowAttributes &&
        ev->error_code == BadWindow &&
        ev->resourceid != g->root_win) {
        return 0;
    }
#endif
    /* MAKE_X11_ERRORS_FATAL is enabled in qubes-gui-daemon Makefile */
    exit(1);
}

#ifdef FIX_APPLIED
static unsigned long mock_XNextRequest(void) {
    return g_mock.next_serial++;
}
#endif

static void mock_XFree(void *p) {
    free(p);
}

__attribute__((noinline))
static int mock_XGetWindowProperty(const Ghandles *g, Window win, Atom prop,
                                   long long_offset, long long_length,
                                   Atom req_type, Atom *act_type, int *act_fmt,
                                   unsigned long *nitems, unsigned long *bytesleft,
                                   unsigned char **prop_return) {
    (void)req_type;
    g_mock.next_serial++;
    *prop_return = NULL;
    *nitems = 0;
    *bytesleft = 0;
    *act_type = None;
    *act_fmt = 0;

    if (win == g->root_win && prop == g->net_current_desktop) {
        if (!g_mock.has_current_desktop) {
            return Success;
        }
        unsigned long *buf = (unsigned long *)malloc(sizeof(unsigned long));
        if (!buf) exit(1);
        buf[0] = g_mock.current_desktop_val;
        *act_type = XA_CARDINAL;
        *act_fmt = 32;
        *nitems = 1;
        *bytesleft = 0;
        *prop_return = (unsigned char *)buf;
        return Success;
    }

    if (win == g->root_win && prop == g->wm_workarea) {
        if (!g_mock.has_workarea) {
            return Success;
        }
        if (long_offset < 0 || (unsigned long)long_offset > g_mock.workarea_nitems) {
            /* X11 GetProperty protocol spec: long_offset past end -> BadValue */
            MockXErrorEvent err = {
                .error_code = BadValue,
                .request_code = X_GetProperty,
                .resourceid = win,
            };
            x11_error_handler(g, &err);
            return BadValue;
        }
        unsigned long avail = g_mock.workarea_nitems - (unsigned long)long_offset;
        unsigned long take = avail;
        if ((unsigned long)long_length < take) {
            take = (unsigned long)long_length;
        }
        /* Exact-sized allocation so ASan catches even a 1-element OOB read */
        size_t alloc_sz = (take > 0 ? take : 1UL) * sizeof(unsigned long);
        unsigned long *buf = (unsigned long *)malloc(alloc_sz);
        if (!buf) exit(1);
        pc_poison_with_canary_fn(buf, alloc_sz);
        for (unsigned long i = 0; i < take; i++) {
            buf[i] = g_mock.workarea_vals[(unsigned long)long_offset + i];
        }
        *act_type = XA_CARDINAL;
        *act_fmt = 32;
        *nitems = take;
        *bytesleft = (avail - take) * 4UL;
        *prop_return = (unsigned char *)buf;
        return Success;
    }

    if (prop == g->frame_extents) {
        if (!g_mock.has_frame_extents) {
            return Success;
        }
        long *buf = (long *)malloc(4 * sizeof(long));
        if (!buf) exit(1);
        memcpy(buf, g_mock.frame_extents_vals, 4 * sizeof(long));
        *act_type = XA_CARDINAL;
        *act_fmt = 32;
        *nitems = 4;
        *bytesleft = 0;
        *prop_return = (unsigned char *)buf;
        return Success;
    }

    return Success;
}

#ifdef FIX_APPLIED
static void mock_XDeleteProperty(Window win, Atom prop, const Ghandles *g) {
    (void)win;
    g_mock.next_serial++;
    if (prop == g->frame_extents) {
        g_mock.has_frame_extents = false;
    }
}
#endif

static void mock_put_shm_image(int src_x, int src_y, int w, int h,
                               int dst_x, int dst_y) {
    g_mock.next_serial++;
    for (int row = 0; row < h; row++) {
        int dy = dst_y + row;
        int sy = src_y + row;
        if (dy < 0 || dy >= FB_MAX_H || sy < 0 || sy >= FB_MAX_H) continue;
        for (int col = 0; col < w; col++) {
            int dx = dst_x + col;
            int sx = src_x + col;
            if (dx < 0 || dx >= FB_MAX_W || sx < 0 || sx >= FB_MAX_W) continue;
            g_mock.fb[dy][dx] = g_mock.shm_pixels[sy][sx];
        }
    }
}

static void mock_XDrawRectangle(int x, int y, unsigned int w, unsigned int h,
                                uint32_t color) {
    g_mock.next_serial++;
    /* X11 XDrawRectangle draws outline from (x, y) to (x + w, y + h) inclusive */
    int x1 = x + (int)w;
    int y1 = y + (int)h;
    for (int cx = x; cx <= x1; cx++) {
        if (cx >= 0 && cx < FB_MAX_W) {
            if (y >= 0 && y < FB_MAX_H) g_mock.fb[y][cx] = color;
            if (y1 >= 0 && y1 < FB_MAX_H) g_mock.fb[y1][cx] = color;
        }
    }
    for (int cy = y; cy <= y1; cy++) {
        if (cy >= 0 && cy < FB_MAX_H) {
            if (x >= 0 && x < FB_MAX_W) g_mock.fb[cy][x] = color;
            if (x1 >= 0 && x1 < FB_MAX_W) g_mock.fb[cy][x1] = color;
        }
    }
}

/* =========================================================================
 * 1. Real Source Extracts from qubes-gui-daemon/gui-daemon/xside.c
 * ========================================================================= */

static const unsigned long max_display_width = 1048576UL;
static const size_t desktop_coordinates_size = 4;
static const int override_redirect_padding = 0;

/* P4-02 (47-MEDIUM): update_work_area() (also exposed as get_net_workarea) */
__attribute__((noinline, used))
void update_work_area(Ghandles *g) {
    Atom act_type = None;
    int ret, act_fmt = 0;
    unsigned long nitems = 0, bytesleft = 0;
    unsigned char *raw_prop = NULL;
    unsigned long *scratch = NULL;

    ret = mock_XGetWindowProperty(g, g->root_win, g->net_current_desktop,
                                  0, 1, XA_CARDINAL, &act_type, &act_fmt,
                                  &nitems, &bytesleft, &raw_prop);
    scratch = (unsigned long *)raw_prop;
    if (ret != Success || nitems != 1 || act_fmt != 32 ||
        act_type != XA_CARDINAL || bytesleft) {
        if (ret == Success && act_fmt == 0 && !bytesleft) {
            g->work_x = 0;
            g->work_y = 0;
            g->work_width = g->root_width;
            g->work_height = g->root_height;
            goto check_width_height;
        }
        if (scratch) mock_XFree(scratch);
        exit(1);
    }
    if (*scratch > max_display_width) {
        mock_XFree(scratch);
        exit(1);
    }
    uint32_t current_desktop = (uint32_t)*scratch;
    mock_XFree(scratch);
    scratch = NULL;

    bool bad_work_area = false;
#ifdef FIX_APPLIED
    const unsigned long work_area_items =
        (current_desktop + 1UL) * desktop_coordinates_size;
    const unsigned long *work_area;
    raw_prop = NULL;
    ret = mock_XGetWindowProperty(g, g->root_win, g->wm_workarea,
                                  0, (long)work_area_items, XA_CARDINAL,
                                  &act_type, &act_fmt, &nitems, &bytesleft,
                                  &raw_prop);
    scratch = (unsigned long *)raw_prop;
    if (ret != Success) {
        exit(1);
    }
    if (act_fmt == 0) {
        scratch = NULL;
        g->work_x = 0;
        g->work_y = 0;
        g->work_width = g->root_width;
        g->work_height = g->root_height;
        goto check_width_height;
    }
    if (nitems != work_area_items || act_fmt != 32 || act_type != XA_CARDINAL) {
        mock_XFree(scratch);
        scratch = NULL;
        goto check_width_height;
    }
    work_area = scratch + current_desktop * desktop_coordinates_size;
    for (unsigned long s = 0; s < desktop_coordinates_size; ++s) {
        if (work_area[s] > max_display_width) {
            bad_work_area = true;
            break;
        }
    }
    if (!bad_work_area) {
        g->work_x = (int)work_area[0];
        g->work_y = (int)work_area[1];
        g->work_width = (int)work_area[2];
        g->work_height = (int)work_area[3];
    }
    if (scratch != NULL) {
        mock_XFree(scratch);
    }
#else
    raw_prop = NULL;
    ret = mock_XGetWindowProperty(g, g->root_win, g->wm_workarea,
                                  (long)(current_desktop * desktop_coordinates_size),
                                  (long)desktop_coordinates_size, XA_CARDINAL,
                                  &act_type, &act_fmt, &nitems, &bytesleft,
                                  &raw_prop);
    scratch = (unsigned long *)raw_prop;
    if (ret != Success) {
        exit(1);
    }
    if (act_fmt == 0) {
        scratch = NULL;
        g->work_x = 0;
        g->work_y = 0;
        g->work_width = g->root_width;
        g->work_height = g->root_height;
        goto check_width_height;
    }
    if (nitems != desktop_coordinates_size || act_fmt != 32 ||
        act_type != XA_CARDINAL) {
        mock_XFree(scratch);
        scratch = NULL;
        goto check_width_height;
    }
    for (unsigned long s = 0; s < desktop_coordinates_size; ++s) {
        if (scratch[s] > max_display_width) {
            bad_work_area = true;
            break;
        }
    }
    if (!bad_work_area) {
        g->work_x = (int)scratch[0];
        g->work_y = (int)scratch[1];
        g->work_width = (int)scratch[2];
        g->work_height = (int)scratch[3];
    }
    if (scratch != NULL) {
        mock_XFree(scratch);
    }
#endif

check_width_height:
    if (g->work_width <= 2 * override_redirect_padding ||
        g->work_height <= 2 * override_redirect_padding) {
        exit(1);
    }
}

__attribute__((noinline, used))
void get_net_workarea(Ghandles *g) {
    update_work_area(g);
}

/* #11316 (02-HIGH): do_shm_update() */
__attribute__((noinline, used))
void do_shm_update(Ghandles *g, struct windowdata *vm_window,
                   int untrusted_x, int untrusted_y,
                   int untrusted_w, int untrusted_h) {
    int border_width = BORDER_WIDTH;
    int x = 0, y = 0, w = 0, h = 0;

    /* Sanitize untrusted coordinates */
    if (untrusted_x < 0 || untrusted_y < 0 ||
        untrusted_w < 0 || untrusted_h < 0) {
        if (untrusted_x < -MAX_WINDOW_WIDTH) untrusted_x = -MAX_WINDOW_WIDTH;
        if (untrusted_y < -MAX_WINDOW_HEIGHT) untrusted_y = -MAX_WINDOW_HEIGHT;
    }

    if (vm_window->shmseg != QUBES_NO_SHM_SEGMENT) {
        x = max_i(untrusted_x, 0);
        y = max_i(untrusted_y, 0);
        w = min_i(max_i(untrusted_w, 0), max_i(0, vm_window->image_width - x));
        h = min_i(max_i(untrusted_h, 0), max_i(0, vm_window->image_height - y));
    } else if (g->screen_window) {
        if (vm_window->x >= g->screen_window->image_width ||
            vm_window->y >= g->screen_window->image_height) {
#ifdef FIX_APPLIED
            x = 0;
            y = 0;
            w = 0;
            h = 0;
#else
            return;
#endif
        } else {
            if (vm_window->x < 0 && vm_window->x + untrusted_x < 0)
                untrusted_x = -vm_window->x;
            if (vm_window->y < 0 && vm_window->y + untrusted_y < 0)
                untrusted_y = -vm_window->y;
            x = min_i(max_i(untrusted_x, 0), g->screen_window->image_width - vm_window->x);
            y = min_i(max_i(untrusted_y, 0), g->screen_window->image_height - vm_window->y);
            w = min_i(max_i(untrusted_w, 0), max_i(0, g->screen_window->image_width - vm_window->x - x));
            h = min_i(max_i(untrusted_h, 0), max_i(0, g->screen_window->image_height - vm_window->y - y));
        }
    } else {
        x = min_i(max_i(untrusted_x, 0), (int)vm_window->width);
        y = min_i(max_i(untrusted_y, 0), (int)vm_window->height);
        w = min_i(max_i(untrusted_w, 0), (int)vm_window->width - x);
        h = min_i(max_i(untrusted_h, 0), (int)vm_window->height - y);
    }

    if (!vm_window->override_redirect) {
        border_width = 0;
    }

#ifdef FIX_APPLIED
    bool do_border = border_width > 0;
#else
    bool do_border = false;
#endif

    if ((int)vm_window->width <= border_width * 2 ||
        (int)vm_window->height <= border_width * 2) {
        w = 0;
        h = 0;
        do_border = border_width > 0;
    }

    const int right = x + w;
    const int bottom = y + h;

    /* Force 2px frame to be visible on all 4 sides */
    if (border_width > x) {
        if (w <= border_width - x) {
#ifdef FIX_APPLIED
            w = 0;
#else
            return;
#endif
        } else {
            w -= border_width - x;
            x = border_width;
        }
        do_border = true;
    }
    const int right_allowed = (int)vm_window->width - border_width;
    if (right > right_allowed) {
        if (right_allowed <= x) {
#ifdef FIX_APPLIED
            w = 0;
#else
            return;
#endif
        } else {
            w = right_allowed - x;
        }
        do_border = true;
    }
    if (border_width > y) {
        if (h <= border_width - y) {
#ifdef FIX_APPLIED
            h = 0;
#else
            return;
#endif
        } else {
            h -= (border_width - y);
            y = border_width;
        }
        do_border = true;
    }
    const int bottom_allowed = (int)vm_window->height - border_width;
    if (bottom > bottom_allowed) {
        if (bottom_allowed <= y) {
#ifdef FIX_APPLIED
            h = 0;
#else
            return;
#endif
        } else {
            h = bottom_allowed - y;
        }
        do_border = true;
    }

#ifdef FIX_APPLIED
    if (w > 0 && h > 0) {
        if (vm_window->shmseg != QUBES_NO_SHM_SEGMENT) {
            mock_put_shm_image(x, y, w, h, x, y);
        } else if (g->screen_window &&
                   g->screen_window->shmseg != QUBES_NO_SHM_SEGMENT) {
            mock_put_shm_image(vm_window->x + x, vm_window->y + y, w, h, x, y);
        }
    }
#else
    if (w <= 0 || h <= 0)
        return;
    if (vm_window->shmseg != QUBES_NO_SHM_SEGMENT) {
        mock_put_shm_image(x, y, w, h, x, y);
    } else if (g->screen_window &&
               g->screen_window->shmseg != QUBES_NO_SHM_SEGMENT) {
        mock_put_shm_image(vm_window->x + x, vm_window->y + y, w, h, x, y);
    }
#endif

    if (!do_border)
        return;

    for (int i = 0; i < border_width; i++) {
        mock_XDrawRectangle(i, i,
                            vm_window->width - 1 - 2 * (unsigned int)i,
                            vm_window->height - 1 - 2 * (unsigned int)i,
                            RED_BORDER_COLOR);
    }
}

static int force_on_screen(Ghandles *g, struct windowdata *vm_window,
                           int border_width) {
    int do_move = 0;
    if (g->work_width < 2 * border_width || g->work_height < 2 * border_width)
        abort();
    if (vm_window->width > MAX_WINDOW_WIDTH || vm_window->height > MAX_WINDOW_HEIGHT)
        abort();

    int x = vm_window->x, y = vm_window->y;
    int w = (int)vm_window->width, h = (int)vm_window->height;
    if (x >= g->root_width || y >= g->root_height ||
        (x < 0 && x + w <= 0) || (y < 0 && w + h <= 0)) {
        return 0;
    }
    const int border_x = border_width + g->work_x;
    const int border_y = border_width + g->work_y;
    const int max_width = g->work_width - 2 * border_width;
    const int max_height = g->work_height - 2 * border_width;

    if (w > max_width) { vm_window->width = (unsigned int)max_width; do_move = 1; }
    if (h > max_height) { vm_window->height = (unsigned int)max_height; do_move = 1; }
    if (x < border_x) { vm_window->x = border_x; do_move = 1; }
    if (y < border_y) { vm_window->y = border_y; do_move = 1; }
    if (vm_window->x > border_x + (max_width - (int)vm_window->width)) {
        vm_window->x = border_x + (max_width - (int)vm_window->width);
        do_move = 1;
    }
    if (vm_window->y > border_y + (max_height - (int)vm_window->height)) {
        vm_window->y = border_y + (max_height - (int)vm_window->height);
        do_move = 1;
    }
    return do_move;
}

static int validate_override_redirect(Ghandles *g, struct windowdata *vm_window,
                                      int req_override_redirect) {
    req_override_redirect = !!req_override_redirect;
    if (g->disable_override_redirect) return 0;
    if (vm_window->is_docked) return 0;
    if (vm_window->is_mapped) req_override_redirect = vm_window->override_redirect;

    uint64_t avail = (uint64_t)g->work_width * (uint64_t)g->work_height;
    uint64_t desired = (uint64_t)vm_window->width * (uint64_t)vm_window->height;
    if (g->override_redirect_protection && req_override_redirect &&
        desired > ((avail * MAX_OVERRIDE_REDIRECT_PCT) / 100ULL)) {
        req_override_redirect = 0;
    }
    return req_override_redirect;
}

static void map_vm_window(struct windowdata *vm_window) {
#ifdef FIX_APPLIED
    if (!vm_window->override_redirect) {
        vm_window->map_request_pending = true;
        vm_window->map_request_serial = mock_XNextRequest();
    }
#endif
    g_mock.next_serial++;
    if (vm_window->override_redirect) {
        g_mock.server_map_state = IsViewable;
    }
}

/* H03-02 (23-MEDIUM) & P4-01 (08-MEDIUM): moveresize_vm_window() */
__attribute__((noinline, used))
void moveresize_vm_window(Ghandles *g, struct windowdata *vm_window,
                          bool apply_override_redirect) {
    int x = 0, y = 0;
    Atom act_type = None;
    unsigned char *raw_extents = NULL;
    long *frame_extents = NULL;
    unsigned long nitems = 0, bytesleft = 0;
    int ret, act_fmt = 0;

    assert(!(vm_window->is_docked && apply_override_redirect));

    if (!vm_window->is_docked) {
#ifdef FIX_APPLIED
        x = vm_window->x;
        y = vm_window->y;
        if (!vm_window->override_redirect && vm_window->local_frame_winid != 0) {
            ret = mock_XGetWindowProperty(g, vm_window->local_winid,
                                          g->frame_extents, 0, 4, XA_CARDINAL,
                                          &act_type, &act_fmt, &nitems, &bytesleft,
                                          &raw_extents);
            frame_extents = (long *)raw_extents;
            if (ret == Success) {
                if (act_type == XA_CARDINAL && act_fmt == 32 && nitems == 4) {
                    x = vm_window->x - (int)frame_extents[0];
                    y = vm_window->y - (int)frame_extents[2];
                }
                mock_XFree(frame_extents);
            }
        } else if (vm_window->override_redirect) {
            mock_XDeleteProperty(vm_window->local_winid, g->frame_extents, g);
        }
#else
        ret = mock_XGetWindowProperty(g, vm_window->local_winid,
                                      g->frame_extents, 0, 4, XA_CARDINAL,
                                      &act_type, &act_fmt, &nitems, &bytesleft,
                                      &raw_extents);
        frame_extents = (long *)raw_extents;
        if (ret == Success && nitems == 4) {
            x = vm_window->x - (int)frame_extents[0];
            y = vm_window->y - (int)frame_extents[2];
            mock_XFree(frame_extents);
        } else {
            if (frame_extents) mock_XFree(frame_extents);
            x = vm_window->x;
            y = vm_window->y;
        }
#endif
    }

    if (apply_override_redirect) {
        g_mock.server_override_redirect = vm_window->override_redirect;
    }
    g_mock.server_x = x;
    g_mock.server_y = y;
    g_mock.server_w = vm_window->width;
    g_mock.server_h = vm_window->height;
    if (vm_window->is_mapped && apply_override_redirect) {
        map_vm_window(vm_window);
    }
}

/* P4-01 (08-MEDIUM): handle_configure_from_vm() */
__attribute__((noinline, used))
void handle_configure_from_vm(Ghandles *g, struct windowdata *vm_window,
                              const struct msg_configure *in_conf) {
    struct msg_configure untrusted_conf = *in_conf;
    int x, y;
    unsigned int width, height;
    int conf_changed, override_redirect;

    if (untrusted_conf.width > MAX_WINDOW_WIDTH)
        untrusted_conf.width = MAX_WINDOW_WIDTH;
    if (untrusted_conf.height > MAX_WINDOW_HEIGHT)
        untrusted_conf.height = MAX_WINDOW_HEIGHT;
    width = untrusted_conf.width;
    height = untrusted_conf.height;
    if (width == 0 || height == 0)
        exit(1);
    x = max_i(-MAX_WINDOW_WIDTH, min_i((int)untrusted_conf.x, MAX_WINDOW_WIDTH));
    y = max_i(-MAX_WINDOW_HEIGHT, min_i((int)untrusted_conf.y, MAX_WINDOW_HEIGHT));
    untrusted_conf.override_redirect = (uint32_t)vm_window->override_redirect;

    if (vm_window->width != width || vm_window->height != height ||
        vm_window->x != x || vm_window->y != y)
        conf_changed = 1;
    else
        conf_changed = 0;

    if (vm_window->is_docked) {
        vm_window->have_queued_configure = 0;
        return;
    }
    if (vm_window->have_queued_configure) {
        if (conf_changed) return;
        vm_window->have_queued_configure = 0;
    }
    if (!conf_changed) return;

    vm_window->width = width;
    vm_window->height = height;
    vm_window->x = x;
    vm_window->y = y;

    override_redirect = validate_override_redirect(g, vm_window,
                                                   vm_window->override_redirect);
    if (override_redirect) {
        force_on_screen(g, vm_window, override_redirect_padding);
    }
    if (vm_window->override_redirect != override_redirect) {
        vm_window->override_redirect = override_redirect;
        moveresize_vm_window(g, vm_window, true);
    } else {
        moveresize_vm_window(g, vm_window, false);
    }
}

/* P4-01 (08-MEDIUM): handle_unmap(), process_xevent_reparent(), handle_map() */
static void handle_unmap(Ghandles *g, struct windowdata *vm_window) {
#ifdef FIX_APPLIED
    int was_mapped = vm_window->is_mapped;
    vm_window->is_mapped = 0;
    if (was_mapped && !vm_window->map_request_pending &&
        vm_window->local_frame_winid != None &&
        g_mock.server_map_state == IsUnmapped) {
        /* XWithdrawWindow transitions IconicState framed window to root */
        g_mock.wm_withdrawn = true;
        g_mock.server_parent = g->root_win;
        vm_window->local_frame_winid = 0;
    } else {
        if (g_mock.server_map_state == IsViewable) {
            g_mock.server_map_state = IsUnmapped;
            g_mock.server_parent = g->root_win;
            vm_window->local_frame_winid = 0;
        }
    }
#else
    (void)g;
    vm_window->is_mapped = 0;
    /* Stock XUnmapWindow() on an already-unmapped IconicState window is a no-op! */
    if (g_mock.server_map_state == IsViewable) {
        g_mock.server_map_state = IsUnmapped;
    }
#endif
}

static void process_xevent_reparent(Ghandles *g, struct windowdata *vm_window,
                                    Window new_parent) {
    if (new_parent == g->root_win) {
        vm_window->local_frame_winid = 0;
    } else {
        vm_window->local_frame_winid = new_parent;
#ifdef FIX_APPLIED
        if (vm_window->override_redirect) {
            vm_window->override_redirect = 0;
            g_mock.server_override_redirect = 0;
            if (vm_window->is_mapped) {
                map_vm_window(vm_window);
            }
        }
#endif
    }
}

__attribute__((noinline, used))
void handle_map(Ghandles *g, struct windowdata *vm_window,
                const struct msg_map_info *in_map) {
    struct msg_map_info untrusted_txt = *in_map;

    if (g->invisible) return;
    if (vm_window->is_mapped) return;
    if (vm_window->is_docked) return;

#ifdef FIX_APPLIED
    unsigned long attr_serial = mock_XNextRequest();
    if (g_mock.server_map_state != IsUnmapped) {
        vm_window->is_mapped = 1;
        return;
    }
    if (vm_window->map_request_pending || vm_window->local_frame_winid != None) {
        vm_window->is_mapped = 1;
        map_vm_window(vm_window);
        if (vm_window->map_request_pending)
            vm_window->map_request_serial = attr_serial;
        return;
    }
    int req_override_redirect = !!(untrusted_txt.override_redirect);
    if (req_override_redirect && g_mock.server_parent != g->root_win) {
        req_override_redirect = 0;
    }
    vm_window->override_redirect =
        validate_override_redirect(g, vm_window, req_override_redirect);
    g_mock.server_override_redirect = vm_window->override_redirect;
    if (vm_window->override_redirect &&
        force_on_screen(g, vm_window, override_redirect_padding)) {
        moveresize_vm_window(g, vm_window, false);
    }
    vm_window->is_mapped = 1;
    map_vm_window(vm_window);
    if (vm_window->map_request_pending)
        vm_window->map_request_serial = attr_serial;
    if (vm_window->override_redirect) {
        do_shm_update(g, vm_window, 0, 0,
                      (int)vm_window->width, (int)vm_window->height);
    }
#else
    vm_window->override_redirect =
        validate_override_redirect(g, vm_window, !!(untrusted_txt.override_redirect));
    g_mock.server_override_redirect = vm_window->override_redirect;
    if (vm_window->override_redirect &&
        force_on_screen(g, vm_window, override_redirect_padding)) {
        moveresize_vm_window(g, vm_window, false);
    }
    if (vm_window->override_redirect) {
        do_shm_update(g, vm_window, 0, 0,
                      (int)vm_window->width, (int)vm_window->height);
    }
    vm_window->is_mapped = 1;
    map_vm_window(vm_window);
#endif
}

__attribute__((noinline))
static void mock_real_write_message(const void *hdr, size_t hdr_len,
                                    const void *body, size_t body_len) {
    if (hdr_len == sizeof(g_mock.last_out_hdr)) {
        memcpy(&g_mock.last_out_hdr, hdr, sizeof(g_mock.last_out_hdr));
    }
    if (body_len == sizeof(g_mock.last_out_map_info)) {
        memcpy(&g_mock.last_out_map_info, body, sizeof(g_mock.last_out_map_info));
    }
}

/* H03-03 (23-MEDIUM): process_xevent_mapnotify() */
__attribute__((noinline, used))
void process_xevent_mapnotify(Ghandles *g, struct windowdata *vm_window,
                              unsigned long ev_serial) {
    (void)g;
#ifdef FIX_APPLIED
    if (vm_window->map_request_pending &&
        (long)(ev_serial - vm_window->map_request_serial) >= 0) {
        vm_window->map_request_pending = false;
    }
#else
    (void)ev_serial;
#endif
    if (vm_window->is_mapped)
        return;

    if (g_mock.server_map_state != IsViewable && !vm_window->is_docked) {
        return;
    } else {
#ifdef FIX_APPLIED
        struct msg_hdr hdr = { 0 };
        struct msg_map_info map_info = {
            .transient_for = None,
            .override_redirect = (uint32_t)g_mock.server_override_redirect,
        };
#else
        struct msg_hdr hdr;
        struct msg_map_info map_info;
        map_info.override_redirect = (uint32_t)g_mock.server_override_redirect;
#endif
        hdr.type = MSG_MAP;
        hdr.window = (uint32_t)vm_window->remote_winid;
        mock_real_write_message(&hdr, sizeof(hdr), &map_info, sizeof(map_info));
    }
}

/* QSB-127 (04-MEDIUM): handle_clipboard_req() & handle_clipboard_data() */
static void *tracked_malloc(size_t sz) {
    size_t real_sz = (sz > 0) ? sz : 1U;
    size_t *raw = (size_t *)malloc(sizeof(size_t) + real_sz);
    if (!raw) return NULL;
    *raw = sz;
    g_mock.tracked_live_bytes += sz;
    g_mock.last_leaked_ptr = raw;
    return (void *)(raw + 1);
}

static void tracked_free(void *p) {
    if (!p) return;
    size_t *raw = ((size_t *)p) - 1;
    g_mock.tracked_live_bytes -= *raw;
    if (g_mock.last_leaked_ptr == (void *)raw) {
        g_mock.last_leaked_ptr = NULL;
    }
    free(raw);
}

__attribute__((noinline, used))
void handle_clipboard_req(Ghandles *g, Time ev_time, XID remote_winid) {
    struct msg_hdr hdr = { 0 };
    g->clipboard_xevent_time = ev_time;
    g->clipboard_requested = 1;
    hdr.type = MSG_CLIPBOARD_REQ;
    hdr.window = (uint32_t)remote_winid;
    hdr.untrusted_len = 0;
    g_mock.last_out_hdr = hdr;
}

__attribute__((noinline, used))
void handle_clipboard_data(Ghandles *g, unsigned int untrusted_len) {
    char *untrusted_data;
    size_t untrusted_data_sz;
    Time clipboard_file_xevent_time;
    bool malformed_request = false;
    bool oversized_request = false;

    if ((g->protocol_version < QUBES_GUID_MIN_CLIPBOARD_4X) &&
        (untrusted_len > MAX_CLIPBOARD_SIZE)) {
        malformed_request = true;
    } else if (untrusted_len > MAX_CLIPBOARD_BUFFER_SIZE + 1U) {
        malformed_request = true;
    } else if (untrusted_len > g->clipboard_buffer_size) {
        oversized_request = true;
    }

    if (malformed_request) {
        exit(1);
    }

    untrusted_data_sz = untrusted_len;
    untrusted_data = (char *)tracked_malloc(untrusted_data_sz);
    if (!untrusted_data) {
        exit(1);
    }
    if (untrusted_data_sz > 0) {
        size_t copy_n = untrusted_data_sz;
        if (copy_n > sizeof(g_mock.vchan_in_buf))
            copy_n = sizeof(g_mock.vchan_in_buf);
        memcpy(untrusted_data, g_mock.vchan_in_buf, copy_n);
    }

    if (!g->clipboard_requested) {
        tracked_free(untrusted_data);
        return;
    }

#ifndef FIX_APPLIED
    if (oversized_request) {
        tracked_free(untrusted_data);
        g_mock.global_clip_data[0] = 0;
        g_mock.global_clip_len = 0;
        g_mock.clip_clear_count++;
        return;
    }
    if (untrusted_len == 0) {
        tracked_free(untrusted_data);
        g_mock.global_clip_data[0] = 0;
        g_mock.global_clip_len = 0;
        g_mock.clip_clear_count++;
        return;
    }
#endif

    g_mock.lock_held = 1;
    clipboard_file_xevent_time = g_mock.global_clip_timestamp;
    if ((uint32_t)(clipboard_file_xevent_time - g->clipboard_xevent_time) <
        (1U << 31)) {
        g_mock.lock_held = 0;
#ifdef FIX_APPLIED
        g->clipboard_requested = 0;
        tracked_free(untrusted_data);
#endif
        return;
    }

#ifdef FIX_APPLIED
    if (oversized_request) {
        g_mock.global_clip_data[0] = 0;
        g_mock.global_clip_len = 0;
        g_mock.clip_clear_count++;
        goto error;
    }
    if (untrusted_len == 0) {
        g_mock.global_clip_data[0] = 0;
        g_mock.global_clip_len = 0;
        g_mock.clip_clear_count++;
        goto error;
    }
#endif

    {
        size_t store_n = untrusted_data_sz;
        if (store_n >= sizeof(g_mock.global_clip_data))
            store_n = sizeof(g_mock.global_clip_data) - 1U;
        memcpy(g_mock.global_clip_data, untrusted_data, store_n);
        g_mock.global_clip_data[store_n] = 0;
        g_mock.global_clip_len = store_n;
        g_mock.global_clip_timestamp = g->clipboard_xevent_time;
    }

#ifdef FIX_APPLIED
error:
#endif
    g_mock.lock_held = 0;
    g->clipboard_requested = 0;
    tracked_free(untrusted_data);
}

/* handle_wmhints / handle_normal_hints & handle_wmflags */
__attribute__((noinline, used))
void handle_wmhints(Ghandles *g, struct windowdata *vm_window,
                    const struct msg_window_hints *untrusted_msg) {
    (void)g;
    (void)vm_window;
    MockXSizeHints size_hints;
    memset(&size_hints, 0, sizeof(size_hints));

    if (untrusted_msg->flags & PMinSize) {
        if (untrusted_msg->min_width >= 0 &&
            untrusted_msg->min_width <= MAX_WINDOW_WIDTH &&
            untrusted_msg->min_height >= 0 &&
            untrusted_msg->min_height <= MAX_WINDOW_HEIGHT) {
            size_hints.flags |= PMinSize;
            size_hints.min_width = untrusted_msg->min_width;
            size_hints.min_height = untrusted_msg->min_height;
        }
    }
    if (untrusted_msg->flags & PMaxSize) {
        if (untrusted_msg->max_width > 0 &&
            untrusted_msg->max_width <= MAX_WINDOW_WIDTH &&
            untrusted_msg->max_height > 0 &&
            untrusted_msg->max_height <= MAX_WINDOW_HEIGHT) {
            size_hints.flags |= PMaxSize;
            size_hints.max_width = untrusted_msg->max_width;
            size_hints.max_height = untrusted_msg->max_height;
        }
    }
    if (untrusted_msg->flags & PResizeInc) {
        if (untrusted_msg->width_inc >= 0 &&
            untrusted_msg->width_inc < MAX_WINDOW_WIDTH &&
            untrusted_msg->height_inc >= 0 &&
            untrusted_msg->height_inc < MAX_WINDOW_HEIGHT) {
            size_hints.flags |= PResizeInc;
            size_hints.width_inc = untrusted_msg->width_inc;
            size_hints.height_inc = untrusted_msg->height_inc;
        }
    }
    if (untrusted_msg->flags & PBaseSize) {
        if (untrusted_msg->base_width >= 0 &&
            untrusted_msg->base_width <= MAX_WINDOW_WIDTH &&
            untrusted_msg->base_height >= 0 &&
            untrusted_msg->base_height <= MAX_WINDOW_HEIGHT) {
            size_hints.flags |= PBaseSize;
            size_hints.base_width = untrusted_msg->base_width;
            size_hints.base_height = untrusted_msg->base_height;
        }
    }
    if (untrusted_msg->flags & PPosition) size_hints.flags |= PPosition;
    if (untrusted_msg->flags & USPosition) size_hints.flags |= USPosition;
    g_mock.last_size_hints = size_hints;
}

__attribute__((noinline, used))
void handle_normal_hints(Ghandles *g, struct windowdata *vm_window,
                         const struct msg_window_hints *untrusted_msg) {
    handle_wmhints(g, vm_window, untrusted_msg);
}

/* =========================================================================
 * 2. Real Source Extracts from s4-dom0-wm-gui (43-LOW):
 *    qubes_drv, xfwm4, i3, qubes-guid screensavers, shmoverride
 * ========================================================================= */

struct xdriver_cmd {
    int32_t type;
    int32_t arg1;
    int32_t arg2;
};

__attribute__((noinline, used))
int dump_window_grant_refs(uint32_t width, uint32_t height, size_t pages,
                           int *grant_fifo_count) {
    uint32_t wd_msg_len = 0;
#ifndef FIX_APPLIED
    (*grant_fifo_count)++;
#endif
    if (width > MAX_WINDOW_WIDTH || height > MAX_WINDOW_HEIGHT ||
        pages > MAX_GRANT_REFS_COUNT) {
        goto send_response;
    }
#ifdef FIX_APPLIED
    (*grant_fifo_count)++;
#endif
    wd_msg_len = 16U + (uint32_t)(pages * 4U);

send_response:
    return (wd_msg_len == 0) ? -1 : (int)wd_msg_len;
}

__attribute__((noinline, used))
int process_request(int fd, struct xdriver_cmd *out_cmd) {
    struct xdriver_cmd cmd;
    pc_poison_with_canary_fn(&cmd, sizeof(cmd));

#ifdef FIX_APPLIED
    size_t got = 0;
    while (got < sizeof(cmd)) {
        ssize_t ret = read(fd, (char *)&cmd + got, sizeof(cmd) - got);
        if (ret == 0) return -1;
        if (ret == -1) {
            if (errno == EINTR) continue;
            if (got == 0 && errno == EAGAIN) return 0;
            return -1;
        }
        got += (size_t)ret;
    }
#else
    ssize_t ret = read(fd, &cmd, sizeof(cmd));
    if (ret <= 0) return -1;
#endif
    *out_cmd = cmd;
    return 1;
}

#define QUBES_LABEL_DOM0  0xFFFFFFFFU
#define QUBES_LABEL_RED   0xCC0000U
#define MAX_QUBES_LABELS  9

static const uint32_t qubes_label_colors[MAX_QUBES_LABELS] = {
    QUBES_LABEL_DOM0,
    QUBES_LABEL_RED,
    0xF57900U, 0xEDD400U, 0x73D216U,
    0x555753U, 0x3465A4U, 0x75507BU, 0x000000U
};

__attribute__((noinline, used))
uint32_t getQubesLabel(bool has_color_prop, unsigned long color_prop,
                       bool has_label_prop, int label_prop) {
    if (has_color_prop) {
#ifdef FIX_APPLIED
        if (color_prop <= 0xFFFFFFUL) {
            return (uint32_t)color_prop;
        }
        return QUBES_LABEL_RED;
#else
        return (uint32_t)color_prop;
#endif
    }
    if (!has_label_prop) {
        return QUBES_LABEL_DOM0;
    }
#ifdef FIX_APPLIED
    if (label_prop > 0 && label_prop < MAX_QUBES_LABELS) {
        return qubes_label_colors[label_prop];
    }
    return QUBES_LABEL_RED;
#else
    if (label_prop >= 0 && label_prop < MAX_QUBES_LABELS) {
        return qubes_label_colors[label_prop];
    }
    return QUBES_LABEL_RED;
#endif
}

__attribute__((noinline, used))
const char *readQubesVmNameProp(uint32_t qubes_label_color,
                                bool prop_present, const char *prop_str,
                                size_t nitems) {
    (void)qubes_label_color;
    if (!prop_present) {
#ifdef FIX_APPLIED
        if (qubes_label_color != QUBES_LABEL_DOM0) {
            return "[ERROR Reading VM name?!] ";
        }
#endif
        return "[dom0] ";
    }
#ifdef FIX_APPLIED
    if (!prop_str || nitems == 0 || prop_str[0] == 0 ||
        strlen(prop_str) != nitems) {
        return "[ERROR Reading VM name?!] ";
    }
#else
    (void)nitems;
    if (!prop_str) return "[dom0] ";
#endif
    return "[guest] ";
}

/* i3 _QUBES_LABEL parsing on libxcb >=36-byte padded reply packet */
struct mock_xcb_prop_reply {
    uint8_t header[32];
    uint8_t format;
    uint32_t value_len;
    uint8_t value_padded[8];
};

__attribute__((noinline, used))
int window_update_qubes_label(const struct mock_xcb_prop_reply *prop) {
    if (!prop) {
#ifdef FIX_APPLIED
        return 1; /* QUBE_RED */
#else
        return 0; /* QUBE_DOM0 */
#endif
    }
    if (prop->value_len == 0) {
        return 0; /* QUBE_DOM0 */
    }
#ifdef FIX_APPLIED
    if (prop->format == 8 && prop->value_len == 1) {
        uint8_t val = prop->value_padded[0];
        return (val > 0 && val < MAX_QUBES_LABELS) ? (int)val : 1;
    }
    return 1;
#else
    int raw_label = 0;
    memcpy(&raw_label, prop->value_padded, sizeof(raw_label));
    /* x_draw_decoration() in stock i3 falls back to QUBE_DOM0 (0) if >= 9 */
    return (raw_label >= 0 && raw_label < MAX_QUBES_LABELS) ? raw_label : 0;
#endif
}

struct shm_args_hdr {
    uint32_t domid;
    uint32_t type;
};

struct shm_args_mfns {
    uint32_t count;
    uint32_t off;
};

__attribute__((noinline, used))
size_t shm_segsz_mfns(const uint8_t *shm_buf) {
    const struct shm_args_mfns *shm_args_mfns =
        (const struct shm_args_mfns *)(shm_buf + sizeof(struct shm_args_hdr));
#ifdef FIX_APPLIED
    if (shm_args_mfns->count == 0 ||
        shm_args_mfns->count > MAX_MFN_COUNT ||
        shm_args_mfns->off >= XC_PAGE_SIZE) {
        return 0;
    }
    return (size_t)shm_args_mfns->count * XC_PAGE_SIZE - shm_args_mfns->off;
#else
    if (shm_args_mfns->count > MAX_MFN_COUNT)
        return 0;
    return (size_t)(shm_args_mfns->count * XC_PAGE_SIZE - shm_args_mfns->off);
#endif
}

static void init_default_screensavers(Ghandles *g) {
    memset(g->screensaver_names, 0, sizeof(g->screensaver_names));
    g->screensaver_names[0] = "xscreensaver";
#ifdef FIX_APPLIED
    g->screensaver_names[1] = "xfce4-screensaver";
    g->screensaver_names[2] = "i3lock";
    g->screensaver_names[3] = "kscreenlocker_greet";
#endif
}

/* =========================================================================
 * Shared Cross-Fork Observation Telemetry
 * ========================================================================= */

typedef struct {
    int t1_red_pixels_1x1_interior;
    int t1_red_pixels_screen_win;
    int t2_withdrawn_on_unmap;
    int t2_framed_ovr_bad_state;
    int t2_client_x;
    int t2_client_y;
    int t3_stale_wipe_occurred;
    int t3_sticky_requested;
    size_t t3_leaked_bytes;
    int t4_popup_x;
    int t4_popup_y;
    uint32_t t4_leaked_transient_for;
    int t4_hints_clamped_ok;
    int t5_work_x;
    int t5_work_y;
    int t5_work_w;
    int t5_work_h;
    int t5_survived_short_list;
    int t6_grant_fifo_oversized;
    int t6_short_read_arg2_ok;
    uint32_t t6_xfwm4_sentinel_color;
    int t6_xfwm4_vmname_failclosed;
    int t6_i3_custom_label;
    size_t t6_shm_underflow_sz;
    int t6_screensaver_count;
} lane09_obs_t;

static int count_2px_perimeter_red(int w, int h) {
    int count = 0;
    for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
            bool on_border = (x < 2 || x >= w - 2 || y < 2 || y >= h - 2);
            if (on_border && g_mock.fb[y][x] == RED_BORDER_COLOR) {
                count++;
            }
        }
    }
    return count;
}

/* Test 1 (#11316 / QSB-128 / 02-HIGH): override_redirect 2px border bypass */
static void run_test1_11316_border(void *ctx) {
    lane09_obs_t *obs = (lane09_obs_t *)ctx;
    mock_reset();
    pc_poison_with_canary_fn(g_mock.shm_pixels, sizeof(g_mock.shm_pixels));

    Ghandles g;
    memset(&g, 0, sizeof(g));
    g.root_win = 0x100UL;
    g.root_width = 1920;
    g.root_height = 1080;
    g.work_x = 0;
    g.work_y = 0;
    g.work_width = 1920;
    g.work_height = 1080;
    g.override_redirect_protection = 1;

    struct windowdata win;
    memset(&win, 0, sizeof(win));
    win.remote_winid = 0x4001UL;
    win.local_winid = 0x8001UL;
    win.x = 100;
    win.y = 100;
    win.width = 200;
    win.height = 120;
    /* Step 1: 1x1 MSG_WINDOW_DUMP attached before MSG_MAP(override_redirect=1) */
    win.shmseg = 1U;
    win.image_width = 1;
    win.image_height = 1;
    g_mock.server_parent = g.root_win;
    g_mock.server_map_state = IsUnmapped;

    struct msg_map_info map_req = { .transient_for = 0, .override_redirect = 1 };
    handle_map(&g, &win, &map_req);

    /* Step 2: Full 200x120 dump + interior-only MSG_SHMIMAGE(2, 2, 196, 116) */
    win.image_width = 200;
    win.image_height = 120;
    do_shm_update(&g, &win, 2, 2, 196, 116);
    obs->t1_red_pixels_1x1_interior = count_2px_perimeter_red(200, 120);

    /* Step 3: screen_window off-screen clamp edge case */
    memset(g_mock.fb, 0, sizeof(g_mock.fb));
    struct windowdata screen_win;
    memset(&screen_win, 0, sizeof(screen_win));
    screen_win.shmseg = 2U;
    screen_win.image_width = 100;
    screen_win.image_height = 100;
    g.screen_window = &screen_win;

    win.shmseg = QUBES_NO_SHM_SEGMENT;
    win.x = 150;
    win.y = 150;
    win.override_redirect = 1;
    do_shm_update(&g, &win, 0, 0, 200, 120);
    obs->t1_red_pixels_screen_win = count_2px_perimeter_red(200, 120);
}

/* Test 2 (P4-01 / 08-MEDIUM): ICCCM minimize/unmap & framed override_redirect */
static void run_test2_p401_icccm(void *ctx) {
    lane09_obs_t *obs = (lane09_obs_t *)ctx;
    mock_reset();

    Ghandles g;
    memset(&g, 0, sizeof(g));
    g.root_win = 0x100UL;
    g.root_width = 1280;
    g.root_height = 800;
    g.work_x = 0;
    g.work_y = 31;
    g.work_width = 1280;
    g.work_height = 769;
    g.frame_extents = 42UL;
    g.override_redirect_protection = 1;

    struct windowdata win;
    memset(&win, 0, sizeof(win));
    win.remote_winid = 0x5001UL;
    win.local_winid = 0x9001UL;
    win.x = 440;
    win.y = 275;
    win.width = 400;
    win.height = 300;
    win.shmseg = QUBES_NO_SHM_SEGMENT;

    /* Framed & minimized by Xfwm4 (IconicState: IsUnmapped inside frame 0x2001) */
    win.is_mapped = 1;
    win.local_frame_winid = 0x2001UL;
    g_mock.server_parent = 0x2001UL;
    g_mock.server_map_state = IsUnmapped;
    g_mock.has_frame_extents = true;
    g_mock.frame_extents_vals[0] = 4;
    g_mock.frame_extents_vals[1] = 4;
    g_mock.frame_extents_vals[2] = 24;
    g_mock.frame_extents_vals[3] = 4;

    /* Guest sends MSG_UNMAP on minimized window */
    handle_unmap(&g, &win);
    obs->t2_withdrawn_on_unmap = g_mock.wm_withdrawn ? 1 : 0;

    /* Guest sends MSG_MAP(ovr=0), MSG_UNMAP, MSG_MAP(ovr=1) in one burst */
    struct msg_map_info m_norm = { .transient_for = 0, .override_redirect = 0 };
    handle_map(&g, &win, &m_norm);
    handle_unmap(&g, &win);

    /* Window manager processes earlier MapRequest before ovr=1 request:
     * reparented into frame 0x2001 while unmap leaves it unmapped in frame */
    g_mock.server_parent = 0x2001UL;
    process_xevent_reparent(&g, &win, 0x2001UL);

    struct msg_map_info m_ovr = { .transient_for = 0, .override_redirect = 1 };
    handle_map(&g, &win, &m_ovr);

    /* Guest asks for (0, 0) with 600x450 (Trace 42 state C) */
    struct msg_configure conf = {
        .x = 0, .y = 0, .width = 600, .height = 450, .override_redirect = 1
    };
    handle_configure_from_vm(&g, &win, &conf);

    obs->t2_framed_ovr_bad_state =
        (win.override_redirect == 1 && win.local_frame_winid != 0) ? 1 : 0;
    obs->t2_client_x = g_mock.server_x;
    obs->t2_client_y = g_mock.server_y;
}

/* Test 3a (QSB-127 / 04-MEDIUM): stale clipboard wipe/injection & heap leak */
static void run_test3a_clipboard_state(void *ctx) {
    lane09_obs_t *obs = (lane09_obs_t *)ctx;
    mock_reset();
    pc_poison_with_canary_fn(g_mock.vchan_in_buf, sizeof(g_mock.vchan_in_buf));

    Ghandles g;
    memset(&g, 0, sizeof(g));
    snprintf(g.vmname, sizeof(g.vmname), "untrusted");
    g.protocol_version = PROTOCOL_VERSION_1_8;
    g.clipboard_buffer_size = 65536U;

    /* 1. User pressed Ctrl+Shift+C in untrusted VM at t=1000 */
    handle_clipboard_req(&g, 1000UL, 0x1001UL);

    /* 2. User copied "SECRET_FROM_VAULT" in vault VM at t=2000 */
    g_mock.global_clip_timestamp = 2000UL;
    snprintf(g_mock.global_clip_data, sizeof(g_mock.global_clip_data),
             "SECRET_FROM_VAULT");
    g_mock.global_clip_len = strlen(g_mock.global_clip_data);

    /* 3. Untrusted VM sends late empty reply (untrusted_len = 0) */
    handle_clipboard_data(&g, 0U);
    obs->t3_stale_wipe_occurred =
        (strcmp(g_mock.global_clip_data, "SECRET_FROM_VAULT") != 0) ? 1 : 0;

    /* 4. Re-arm at t=1000 and send 1024-byte stale reply poisoned with canary */
    handle_clipboard_req(&g, 1000UL, 0x1001UL);
    handle_clipboard_data(&g, 1024U);
    obs->t3_sticky_requested = g.clipboard_requested;
    obs->t3_leaked_bytes = g_mock.tracked_live_bytes;

    /* Clean up intentionally abandoned pre-fix allocation before child exit */
    if (g_mock.last_leaked_ptr) {
        free(g_mock.last_leaked_ptr);
        g_mock.last_leaked_ptr = NULL;
    }
}

/* Test 3b (QSB-127 / 04-MEDIUM): malformed >256KiB clipboard length exits cleanly */
static void run_test3b_clipboard_malformed_exit(void *ctx) {
    (void)ctx;
    mock_reset();
    Ghandles g;
    memset(&g, 0, sizeof(g));
    g.protocol_version = PROTOCOL_VERSION_1_8;
    g.clipboard_buffer_size = 65536U;
    handle_clipboard_req(&g, 1000UL, 0x1001UL);
    handle_clipboard_data(&g, MAX_CLIPBOARD_BUFFER_SIZE + 2U);
}

/* Stack-poisoning helper to exercise H03-03 uninitialized stack slot safely */
__attribute__((noinline))
static void poison_stack_slot(void) {
    volatile uint8_t scratch[256];
    pc_poison_with_canary_fn((void *)scratch, sizeof(scratch));
    mock_real_write_message((const void *)scratch, 0, (const void *)scratch, 0);
}

/* Test 4 (H03-02..03 & handle_wmhints / 23-MEDIUM) */
static void run_test4_h03_and_hints(void *ctx) {
    lane09_obs_t *obs = (lane09_obs_t *)ctx;
    mock_reset();

    Ghandles g;
    memset(&g, 0, sizeof(g));
    g.root_win = 0x100UL;
    g.root_width = 1920;
    g.root_height = 1080;
    g.work_x = 0;
    g.work_y = 28;
    g.work_width = 1920;
    g.work_height = 1052;
    g.frame_extents = 42UL;

    /* H03-02: Unmapped framed window leaves stale _NET_FRAME_EXTENTS=[2,2,28,2],
     * then remaps as override_redirect=1 at (0, 28) */
    struct windowdata win;
    memset(&win, 0, sizeof(win));
    win.remote_winid = 0x6001UL;
    win.local_winid = 0xa001UL;
    win.local_frame_winid = 0;
    win.override_redirect = 1;
    win.x = 0;
    win.y = 28;
    win.width = 200;
    win.height = 100;
    g_mock.has_frame_extents = true;
    g_mock.frame_extents_vals[0] = 2;
    g_mock.frame_extents_vals[1] = 2;
    g_mock.frame_extents_vals[2] = 28;
    g_mock.frame_extents_vals[3] = 2;

    moveresize_vm_window(&g, &win, false);
    obs->t4_popup_x = g_mock.server_x;
    obs->t4_popup_y = g_mock.server_y;

    /* H03-03: Docked tray window MapNotify uninitialized transient_for */
    struct windowdata tray;
    memset(&tray, 0, sizeof(tray));
    tray.remote_winid = 0x6002UL;
    tray.local_winid = 0xa002UL;
    tray.is_docked = 1;
    tray.is_mapped = 0;
    g_mock.server_map_state = IsViewable;
    g_mock.server_override_redirect = 0;

    poison_stack_slot();
    process_xevent_mapnotify(&g, &tray, 105UL);
    obs->t4_leaked_transient_for = g_mock.last_out_map_info.transient_for;

    /* handle_wmhints / handle_normal_hints extreme untrusted inputs */
    struct msg_window_hints hints;
    pc_poison_with_sentinel(&hints, sizeof(hints));
    hints.flags = ~0U;
    hints.min_width = MAX_WINDOW_WIDTH + 500;
    hints.min_height = -50;
    hints.max_width = 0;
    hints.max_height = MAX_WINDOW_HEIGHT + 1;
    hints.width_inc = MAX_WINDOW_WIDTH;
    hints.height_inc = 10;
    hints.base_width = 800;
    hints.base_height = 600;
    handle_normal_hints(&g, &win, &hints);

    obs->t4_hints_clamped_ok =
        ((g_mock.last_size_hints.flags & (PMinSize | PMaxSize | PResizeInc)) == 0 &&
         (g_mock.last_size_hints.flags & PBaseSize) != 0 &&
         g_mock.last_size_hints.base_width == 800 &&
         g_mock.last_size_hints.base_height == 600) ? 1 : 0;
}

/* Test 5 (P4-02 / 47-MEDIUM): _NET_WORKAREA list shorter than current_desktop */
static void run_test5_p402_workarea(void *ctx) {
    lane09_obs_t *obs = (lane09_obs_t *)ctx;
    mock_reset();

    Ghandles g;
    memset(&g, 0, sizeof(g));
    g.root_win = 0x100UL;
    g.root_width = 1280;
    g.root_height = 800;
    g.work_x = 0;
    g.work_y = 31;
    g.work_width = 1280;
    g.work_height = 769;
    g.net_current_desktop = 50UL;
    g.wm_workarea = 51UL;

    /* First test current_desktop=1 on 1-desktop _NET_WORKAREA (long_offset==len -> nitems=0) */
    g_mock.has_current_desktop = true;
    g_mock.current_desktop_val = 1UL;
    g_mock.has_workarea = true;
    g_mock.workarea_nitems = 4UL;
    g_mock.workarea_vals[0] = 0;
    g_mock.workarea_vals[1] = 31;
    g_mock.workarea_vals[2] = 1280;
    g_mock.workarea_vals[3] = 769;
    get_net_workarea(&g);

    /* Now test current_desktop=2 on 1-desktop _NET_WORKAREA (long_offset=8 > 4 -> BadValue pre-fix) */
    g_mock.current_desktop_val = 2UL;
    get_net_workarea(&g);

    obs->t5_survived_short_list = 1;
    obs->t5_work_x = g.work_x;
    obs->t5_work_y = g.work_y;
    obs->t5_work_w = g.work_width;
    obs->t5_work_h = g.work_height;
}

/* Test 6 (s4-dom0-wm-gui / 43-LOW): qubes_drv, xfwm4, i3, screensavers, shmoverride */
static void run_test6_s4_wm_gui(void *ctx) {
    lane09_obs_t *obs = (lane09_obs_t *)ctx;
    mock_reset();

    /* 6a. qubes_drv oversized window grant FIFO & fragmented socket read */
    int fifo_cnt = 0;
    (void)dump_window_grant_refs(MAX_WINDOW_WIDTH + 1U, 100U, 10U, &fifo_cnt);
    obs->t6_grant_fifo_oversized = fifo_cnt;

    int pfd[2];
    if (pipe(pfd) != 0) exit(2);
    struct xdriver_cmd sent_cmd = { .type = 0x42, .arg1 = 1, .arg2 = 0x12345678 };
    /* Write first 4 bytes in parent/before read, fork helper writes rest */
    if (write(pfd[1], &sent_cmd, 4) != 4) exit(2);
    pid_t writer = fork();
    if (writer == 0) {
        close(pfd[0]);
        usleep(5000);
        ssize_t w = write(pfd[1], ((const char *)&sent_cmd) + 4,
                          sizeof(sent_cmd) - 4);
        (void)w;
        close(pfd[1]);
        _exit(0);
    }
    close(pfd[1]);
    struct xdriver_cmd recv_cmd;
    memset(&recv_cmd, 0, sizeof(recv_cmd));
    int pr = process_request(pfd[0], &recv_cmd);
    close(pfd[0]);
    (void)waitpid(writer, NULL, 0);
    obs->t6_short_read_arg2_ok =
        (pr == 1 && recv_cmd.type == 0x42 && recv_cmd.arg2 == 0x12345678) ? 1 : 0;

    /* 6b. xfwm4 QUBES_LABEL_DOM0 0xFFFFFFFF sentinel & missing _QUBES_VMNAME */
    obs->t6_xfwm4_sentinel_color = getQubesLabel(true, 0xFFFFFFFFUL, false, 0);
    const char *prefix = readQubesVmNameProp(QUBES_LABEL_RED, false, NULL, 0);
    obs->t6_xfwm4_vmname_failclosed =
        (strcmp(prefix, "[ERROR Reading VM name?!] ") == 0) ? 1 : 0;

    /* 6c. i3 1-byte format=8 _QUBES_LABEL=9 (custom label) with padded XCB reply */
    struct mock_xcb_prop_reply reply;
    memset(&reply, 0, sizeof(reply));
    pc_poison_with_sentinel(reply.value_padded, sizeof(reply.value_padded));
    reply.format = 8;
    reply.value_len = 1;
    reply.value_padded[0] = 9; /* Custom Qubes label index >= 9 */
    obs->t6_i3_custom_label = window_update_qubes_label(&reply);

    /* 6d. shmoverride count=0, off=64 underflow & qubes-guid screensaver_names */
    uint8_t shm_raw[sizeof(struct shm_args_hdr) + sizeof(struct shm_args_mfns)];
    memset(shm_raw, 0, sizeof(shm_raw));
    struct shm_args_mfns *mfns =
        (struct shm_args_mfns *)(shm_raw + sizeof(struct shm_args_hdr));
    mfns->count = 0;
    mfns->off = 64;
    obs->t6_shm_underflow_sz = shm_segsz_mfns(shm_raw);

    Ghandles g;
    memset(&g, 0, sizeof(g));
    init_default_screensavers(&g);
    int ss_cnt = 0;
    for (int i = 0; i < MAX_SCREENSAVER_NAMES && g.screensaver_names[i]; i++) {
        ss_cnt++;
    }
    obs->t6_screensaver_count = ss_cnt;
}

static int verify_pc_clean(const char *name, const pc_guard_report_t *r) {
    pc_guard_print_report(name, r);
    if (r->pc_controlled != 0 || r->canary_hits != 0 ||
        r->pc_in_rx_text != 1 || r->indirect_branch_fault != 0) {
        fprintf(stderr, "FATAL: PC invariance violated in %s!\n", name);
        return -1;
    }
    return 0;
}

int main(int argc, char **argv) {
    bool pc_only = false;
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--pc-only") == 0) {
            pc_only = true;
        }
    }

    lane09_obs_t *obs = (lane09_obs_t *)mmap(
        NULL, sizeof(lane09_obs_t), PROT_READ | PROT_WRITE,
        MAP_SHARED | MAP_ANONYMOUS, -1, 0);
    if (obs == MAP_FAILED) {
        perror("mmap");
        return 2;
    }
    memset(obs, 0, sizeof(*obs));

#ifdef FIX_APPLIED
    const char *mode = "POST-FIX";
#else
    const char *mode = "PRE-FIX";
#endif
    printf("=== Lane 09 (%s): qubes-gui-daemon & dom0 WM PC/RIP Control Suite ===\n",
           mode);

    pc_guard_report_t r1, r2, r3a, r3b, r4, r5, r6;
    if (pc_guard_run_forked(run_test1_11316_border, obs, &r1) != 0 ||
        verify_pc_clean("T1-#11316-QSB128-border", &r1) != 0)
        return 2;

    if (pc_guard_run_forked(run_test2_p401_icccm, obs, &r2) != 0 ||
        verify_pc_clean("T2-P4-01-ICCCM-frame-ovr", &r2) != 0)
        return 2;

    if (pc_guard_run_forked(run_test3a_clipboard_state, obs, &r3a) != 0 ||
        verify_pc_clean("T3a-QSB127-clipboard-state", &r3a) != 0)
        return 2;

    if (pc_guard_run_forked(run_test3b_clipboard_malformed_exit, obs, &r3b) != 0 ||
        verify_pc_clean("T3b-QSB127-clipboard-malformed-len", &r3b) != 0)
        return 2;

    if (pc_guard_run_forked(run_test4_h03_and_hints, obs, &r4) != 0 ||
        verify_pc_clean("T4-H03-02-03-extents-mapnotify-hints", &r4) != 0)
        return 2;

    if (pc_guard_run_forked(run_test5_p402_workarea, obs, &r5) != 0 ||
        verify_pc_clean("T5-P4-02-NET_WORKAREA-short", &r5) != 0)
        return 2;

    if (pc_guard_run_forked(run_test6_s4_wm_gui, obs, &r6) != 0 ||
        verify_pc_clean("T6-S4-qubes_drv-xfwm4-i3-guid", &r6) != 0)
        return 2;

    printf("  [Obs T1 #11316] border_px_1x1_interior=%d/1264 border_px_screen_win=%d/1264\n",
           obs->t1_red_pixels_1x1_interior, obs->t1_red_pixels_screen_win);
    printf("  [Obs T2 P4-01 ] withdrawn_on_unmap=%d framed_ovr_bad=%d client_pos=(%d,%d)\n",
           obs->t2_withdrawn_on_unmap, obs->t2_framed_ovr_bad_state,
           obs->t2_client_x, obs->t2_client_y);
    printf("  [Obs T3 QSB127] stale_wipe=%d sticky_req=%d leaked_bytes=%zu malformed_exit=%d\n",
           obs->t3_stale_wipe_occurred, obs->t3_sticky_requested,
           obs->t3_leaked_bytes, r3b.exit_status);
    printf("  [Obs T4 H03   ] popup_pos=(%d,%d) mapnotify_transient_for=0x%08x hints_clamped=%d\n",
           obs->t4_popup_x, obs->t4_popup_y,
           obs->t4_leaked_transient_for, obs->t4_hints_clamped_ok);
    printf("  [Obs T5 P4-02 ] child_exit=%d survived_short_list=%d workarea=(%d,%d,%d,%d)\n",
           r5.exit_status, obs->t5_survived_short_list,
           obs->t5_work_x, obs->t5_work_y, obs->t5_work_w, obs->t5_work_h);
    printf("  [Obs T6 S4-WM ] grant_fifo_oversized=%d short_read_ok=%d xfwm4_color=0x%x "
           "vmname_failclosed=%d i3_label=%d shm_sz=%zu screensavers=%d\n",
           obs->t6_grant_fifo_oversized, obs->t6_short_read_arg2_ok,
           obs->t6_xfwm4_sentinel_color, obs->t6_xfwm4_vmname_failclosed,
           obs->t6_i3_custom_label, obs->t6_shm_underflow_sz,
           obs->t6_screensaver_count);

    int sec_failures = 0;
    if (obs->t1_red_pixels_1x1_interior != 1264 ||
        obs->t1_red_pixels_screen_win != 1264 || r1.exit_status != 0)
        sec_failures++;
    if (obs->t2_withdrawn_on_unmap != 1 ||
        obs->t2_framed_ovr_bad_state != 0 || r2.exit_status != 0)
        sec_failures++;
    if (obs->t3_stale_wipe_occurred != 0 ||
        obs->t3_sticky_requested != 0 ||
        obs->t3_leaked_bytes != 0 ||
        r3a.exit_status != 0 || r3b.exit_status != 1)
        sec_failures++;
    if (obs->t4_popup_x != 0 || obs->t4_popup_y != 28 ||
        obs->t4_leaked_transient_for != 0 ||
        obs->t4_hints_clamped_ok != 1 || r4.exit_status != 0)
        sec_failures++;
    if (r5.exit_status != 0 || obs->t5_survived_short_list != 1 ||
        obs->t5_work_y != 31 || obs->t5_work_w != 1280 || obs->t5_work_h != 769)
        sec_failures++;
    if (obs->t6_grant_fifo_oversized != 0 ||
        obs->t6_short_read_arg2_ok != 1 ||
        obs->t6_xfwm4_sentinel_color != QUBES_LABEL_RED ||
        obs->t6_xfwm4_vmname_failclosed != 1 ||
        obs->t6_i3_custom_label != 1 ||
        obs->t6_shm_underflow_sz != 0 ||
        obs->t6_screensaver_count != 4 || r6.exit_status != 0)
        sec_failures++;

    printf("[%s SUMMARY] ALL_PC_CONTROLLED=0 ALL_CANARY_HITS=0 security_invariant_failures=%d/6\n",
           mode, sec_failures);

    munmap(obs, sizeof(*obs));
    if (pc_only) {
        return 0;
    }
    return (sec_failures == 0) ? 0 : 1;
}
