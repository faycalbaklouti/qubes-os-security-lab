#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <X11/Xlib.h>
#include <X11/Xutil.h>

#define BORDER_WIDTH 2
#define MAX_WINDOW_WIDTH 16384
#define MAX_WINDOW_HEIGHT 6144
#define QUBES_NO_SHM_SEGMENT ((uint32_t)-1)

#define min(x,y) ({ __typeof__(x) _x = (x); __typeof__(y) _y = (y); _x > _y ? _y : _x; })

struct windowdata {
    unsigned width, height;
    int x, y;
    Window local_winid;
    unsigned long remote_winid;
    int override_redirect;
    int is_docked;
    uint32_t shmseg;
    int image_width, image_height;
};

typedef struct {
    Display *display;
    GC context;
    GC frame_gc;
    int log_level;
    int trayicon_border;
    struct windowdata *screen_window;
} Ghandles;

/* Simulates put_shm_image blitting client content pixel (0x00336699) into (dst_x, dst_y, w, h) */
static void mock_put_shm_image(Ghandles *g, Window drawable, struct windowdata *vm_window,
                               uint16_t src_x, uint16_t src_y, uint16_t w, uint16_t h,
                               int16_t dst_x, int16_t dst_y) {
    (void)vm_window; (void)src_x; (void)src_y;
    XSetForeground(g->display, g->context, 0x00336699UL);
    XFillRectangle(g->display, drawable, g->context, dst_x, dst_y, w, h);
}

/* Verbatim upstream logic from gui-daemon/xside.c:2489-2714 (with fixed_mode toggle for minimal fix) */
static void do_shm_update_impl(Ghandles *g, struct windowdata *vm_window,
                               int untrusted_x, int untrusted_y, int untrusted_w, int untrusted_h,
                               bool fixed_mode) {
    int border_width = BORDER_WIDTH;
    int border_padding = 0;
    int x = 0, y = 0, w = 0, h = 0;

    if (untrusted_x < 0 || untrusted_y < 0 || untrusted_w < 0 || untrusted_h < 0)
        return;

    if (vm_window->shmseg != QUBES_NO_SHM_SEGMENT) {
        x = min(untrusted_x, vm_window->image_width);
        y = min(untrusted_y, vm_window->image_height);
        w = min(untrusted_w, vm_window->image_width - x);
        h = min(untrusted_h, vm_window->image_height - y);
    } else {
        x = min(untrusted_x, (int)vm_window->width);
        y = min(untrusted_y, (int)vm_window->height);
        w = min(untrusted_w, (int)vm_window->width - x);
        h = min(untrusted_h, (int)vm_window->height - y);
    }

    if (!vm_window->override_redirect)
        border_width = 0;
    if (vm_window->is_docked) {
        if (g->trayicon_border) {
            border_width = 1;
            border_padding = g->trayicon_border - 1;
        } else {
            border_width = 0;
        }
    }

    bool do_border = fixed_mode ? (border_width > 0) : false;
    if ((int)vm_window->width <= border_width * 2 || (int)vm_window->height <= border_width * 2) {
        XFillRectangle(g->display, vm_window->local_winid, g->frame_gc, 0, 0,
                       vm_window->width, vm_window->height);
        return;
    }

    const int right = x + w, bottom = y + h;
    if (border_width > x) {
        if (w <= border_width - x) {
            if (!fixed_mode) return;
            w = 0;
        } else {
            w -= border_width - x;
            x = border_width;
            do_border = true;
        }
    }
    const int right_allowed = (int)vm_window->width - border_width;
    if (right > right_allowed) {
        if (right_allowed <= x) {
            if (!fixed_mode) return;
            w = 0;
        } else {
            w = right_allowed - x;
            do_border = true;
        }
    }
    if (border_width > y) {
        if (h <= border_width - y) {
            if (!fixed_mode) return;
            h = 0;
        } else {
            h -= (border_width - y);
            y = border_width;
            do_border = true;
        }
    }
    const int bottom_allowed = (int)vm_window->height - border_width;
    if (bottom > bottom_allowed) {
        if (bottom_allowed <= y) {
            if (!fixed_mode) return;
            h = 0;
        } else {
            h = bottom_allowed - y;
            do_border = true;
        }
    }

    if (w > 0 && h > 0) {
        if (vm_window->shmseg != QUBES_NO_SHM_SEGMENT)
            mock_put_shm_image(g, vm_window->local_winid, vm_window,
                               (uint16_t)x, (uint16_t)y, (uint16_t)w, (uint16_t)h,
                               (int16_t)x, (int16_t)y);
    } else if (!fixed_mode) {
        return;
    }

    if (!do_border)
        return;
    for (int i = border_padding; i < border_padding + border_width; i++)
        XDrawRectangle(g->display, vm_window->local_winid, g->frame_gc, i, i,
                       vm_window->width - 1 - 2 * i, vm_window->height - 1 - 2 * i);
}

static size_t count_red_border_pixels(Display *dpy, Window win, unsigned w, unsigned h, unsigned long red) {
    XImage *img = XGetImage(dpy, win, 0, 0, w, h, AllPlanes, ZPixmap);
    assert(img != NULL);
    size_t count = 0;
    for (unsigned y = 0; y < h; y++) {
        for (unsigned x = 0; x < w; x++) {
            bool on_border = (x < BORDER_WIDTH || x >= w - BORDER_WIDTH ||
                              y < BORDER_WIDTH || y >= h - BORDER_WIDTH);
            if (on_border && (XGetPixel(img, (int)x, (int)y) & 0xffffffUL) == red)
                count++;
        }
    }
    XDestroyImage(img);
    return count;
}

int main(void) {
    Display *dpy = XOpenDisplay(NULL);
    assert(dpy != NULL);
    int scr = DefaultScreen(dpy);
    Window root = RootWindow(dpy, scr);
    const unsigned long red = 0xff0000UL;
    const unsigned long white = 0xffffffUL;
    const unsigned W = 200, H = 120;
    const size_t expected_border_px = 2 * (W * BORDER_WIDTH) + 2 * ((H - 2 * BORDER_WIDTH) * BORDER_WIDTH);

    XGCValues gcv = { .foreground = red };
    Ghandles g = {
        .display = dpy,
        .context = XCreateGC(dpy, root, 0, NULL),
        .frame_gc = XCreateGC(dpy, root, GCForeground, &gcv),
    };

    for (int fixed = 0; fixed <= 1; fixed++) {
        XSetWindowAttributes attr = { .override_redirect = True, .background_pixel = white };
        Window win = XCreateWindow(dpy, root, 50, 50, W, H, 0, CopyFromParent, InputOutput,
                                   CopyFromParent, CWOverrideRedirect | CWBackPixel, &attr);
        XMapWindow(dpy, win);
        XClearWindow(dpy, win);
        XSync(dpy, False);

        struct windowdata vm_win = {
            .width = W, .height = H, .x = 50, .y = 50,
            .local_winid = win, .remote_winid = 0x100,
            .override_redirect = 1, .is_docked = 0,
            .shmseg = 1, .image_width = 1, .image_height = 1,
        };

        /* Step 1: handle_map + Expose(0,0,W,H) while 1x1 dump is attached */
        do_shm_update_impl(&g, &vm_win, 0, 0, (int)W, (int)H, fixed);
        /* Step 2: 200x120 dump attached, interior SHMIMAGE(2, 2, W-4, H-4) */
        vm_win.image_width = (int)W;
        vm_win.image_height = (int)H;
        do_shm_update_impl(&g, &vm_win, 2, 2, (int)W - 4, (int)H - 4, fixed);
        XSync(dpy, False);

        size_t red_px = count_red_border_pixels(dpy, win, W, H, red);
        printf("[%s] red_border_pixels = %zu / %zu\n",
               fixed ? "POST-FIX" : "PRE-FIX ", red_px, expected_border_px);
        if (!fixed)
            assert(red_px == 0 && "Expected 0 red border pixels pre-fix");
        else
            assert(red_px == expected_border_px && "Expected full 2px red border post-fix");
        XDestroyWindow(dpy, win);
    }
    XFreeGC(dpy, g.context);
    XFreeGC(dpy, g.frame_gc);
    XCloseDisplay(dpy);
    return 0;
}
