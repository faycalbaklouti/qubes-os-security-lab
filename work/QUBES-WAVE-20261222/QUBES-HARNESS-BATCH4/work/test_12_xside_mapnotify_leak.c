#define _GNU_SOURCE 1
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include "xside.h"

static Status harness_XGetWindowAttributes(Display *dpy, Window w,
                                           XWindowAttributes *attr) {
    (void)dpy;
    (void)w;
    memset(attr, 0, sizeof(*attr));
    attr->map_state = IsUnmapped;
    attr->override_redirect = 0;
    return 1;
}

static Bool harness_XTranslateCoordinates(Display *dpy, Window src_w,
                                          Window dest_w, int src_x, int src_y,
                                          int *dest_x_return,
                                          int *dest_y_return,
                                          Window *child_return) {
    (void)dpy;
    (void)src_w;
    (void)dest_w;
    *dest_x_return = src_x;
    *dest_y_return = src_y;
    *child_return = None;
    return True;
}

#define XGetWindowAttributes harness_XGetWindowAttributes
#define XTranslateCoordinates harness_XTranslateCoordinates

#define main xside_real_main
#ifdef XSIDE_R43
#include "<lanes>/qubeswave/trees/r43/qubes-gui-daemon/gui-daemon/xside.c"
#else
#include "<lanes>/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c"
#endif
#undef main

bool qubes_pure_code_point_safe_for_display(uint32_t cp) {
    (void)cp;
    return true;
}
bool qubes_pure_string_safe_for_display(const char *s, size_t n) {
    (void)s;
    (void)n;
    return true;
}
size_t qubes_pure_sanitize_string_safe_for_display(const char *s, char *r,
                                                   size_t n) {
    (void)s;
    if (n > 0)
        r[0] = '\0';
    return 0;
}
enum QubeNameValidationError qubes_pure_is_valid_qube_name(
    const struct QubesSlice s) {
    (void)s;
    return QUBE_NAME_OK;
}
int qubes_pure_parse_nonneg_ll(const char *s, long long *out) {
    (void)s;
    *out = 0;
    return 0;
}

libvchan_t *libvchan_server_init(int d, int p, size_t r, size_t w) {
    (void)d;
    (void)p;
    (void)r;
    (void)w;
    return NULL;
}
libvchan_t *libvchan_client_init(int d, int p) {
    (void)d;
    (void)p;
    return NULL;
}
int libvchan_is_open(libvchan_t *c) {
    return c ? c->is_open : 0;
}
void libvchan_close(libvchan_t *c) {
    if (c)
        c->is_open = 0;
}
int libvchan_read(libvchan_t *c, void *d, size_t s) {
    (void)c;
    (void)d;
    (void)s;
    return -1;
}
int libvchan_recv(libvchan_t *c, void *d, size_t s) {
    (void)c;
    (void)d;
    (void)s;
    return -1;
}
int libvchan_buffer_space(libvchan_t *c) {
    return c ? (int)(c->tx_cap - c->tx_len) : 0;
}
int libvchan_data_ready(libvchan_t *c) {
    (void)c;
    return 0;
}
int libvchan_fd_for_select(libvchan_t *c) {
    (void)c;
    return -1;
}
int libvchan_wait(libvchan_t *c) {
    (void)c;
    return 0;
}
int libvchan_send(libvchan_t *c, const void *d, size_t s) {
    return libvchan_write(c, d, s);
}

static volatile uint8_t g_wire_sink = 0;

int libvchan_write(libvchan_t *c, const void *d, size_t s) {
    const uint8_t *bytes = (const uint8_t *)d;
    for (size_t i = 0; i < s; i++) {
        if (bytes[i] != 0)
            g_wire_sink ^= bytes[i];
    }
    assert(c->tx_len + s <= c->tx_cap);
    memcpy(c->tx_buf + c->tx_len, d, s);
    c->tx_len += s;
    return (int)s;
}

#ifndef MSAN_MODE
__attribute__((noinline)) static void poison_stack_frame(void) {
    volatile uint32_t canary[128];
    for (size_t i = 0; i < 128; i++) {
        canary[i] = 0xDEADBEEFU;
    }
    (void)canary;
}
#endif

__attribute__((noinline)) static void invoke_mapnotify(Ghandles *g,
                                                       const XMapEvent *ev) {
    process_xevent_mapnotify(g, ev);
}

int main(void) {
    double_buffer_init();

    unsigned char tx_buf[512];
    memset(tx_buf, 0, sizeof(tx_buf));
    libvchan_t vc;
    memset(&vc, 0, sizeof(vc));
    vc.tx_buf = tx_buf;
    vc.tx_cap = sizeof(tx_buf);
    vc.is_open = 1;

    Ghandles g;
    memset(&g, 0, sizeof(g));
    strcpy(g.vmname, "untrusted");
    g.vchan = &vc;
    g.wid2windowdata = list_new();

    struct windowdata wd;
    memset(&wd, 0, sizeof(wd));
    wd.local_winid = 0x22222;
    wd.remote_winid = 0x777;
    wd.is_mapped = 0;
    wd.is_docked = 1;
    wd.x = 10;
    wd.y = 20;
    wd.width = 24;
    wd.height = 24;
    list_insert(g.wid2windowdata, (long)wd.local_winid, &wd);

    XMapEvent ev;
    memset(&ev, 0, sizeof(ev));
    ev.type = MapNotify;
    ev.serial = 1;
    ev.window = wd.local_winid;

#ifndef MSAN_MODE
    poison_stack_frame();
#endif
    invoke_mapnotify(&g, &ev);

    struct msg_hdr hdr;
    struct msg_map_info info;
    assert(vc.tx_len >= sizeof(hdr) + sizeof(info));
    memcpy(&hdr, tx_buf, sizeof(hdr));
    memcpy(&info, tx_buf + sizeof(hdr), sizeof(info));

    printf("[MAPNOTIFY_WIRE] total_tx_bytes=%zu hdr.type=%u(MSG_MAP=%u) hdr.window=0x%x "
           "hdr.untrusted_len=%u map_info.transient_for=0x%08x "
           "map_info.override_redirect=0x%08x\n",
           vc.tx_len, hdr.type, MSG_MAP, hdr.window, hdr.untrusted_len,
           info.transient_for, info.override_redirect);

    list_remove(list_lookup(g.wid2windowdata, (long)wd.local_winid));
    free(g.wid2windowdata);
    assert(hdr.type == MSG_MAP && hdr.untrusted_len == sizeof(info));
#ifdef EXPECT_STACK_POISON
    assert(info.transient_for != 0);
#endif
    return 0;
}
