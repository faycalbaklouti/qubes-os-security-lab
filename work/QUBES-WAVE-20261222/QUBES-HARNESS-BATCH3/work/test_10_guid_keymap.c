#define _GNU_SOURCE 1
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <X11/Xutil.h>
#include "xside.h"

static int g_xquerykeymap_calls = 0;
static char g_secret_keymap[32];
int harness_XQueryKeymap(Display *dpy, char keys_return[32]) {
    (void)dpy;
    g_xquerykeymap_calls++;
    memcpy(keys_return, g_secret_keymap, 32);
    return 1;
}
#define XQueryKeymap harness_XQueryKeymap

#define main xside_real_main
#include "<lanes>/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c"
#undef main

libvchan_t *libvchan_server_init(int d, int p, size_t r, size_t w) { (void)d;(void)p;(void)r;(void)w; return NULL; }
libvchan_t *libvchan_client_init(int d, int p) { (void)d;(void)p; return NULL; }
int libvchan_is_open(libvchan_t *c) { return c ? c->is_open : 0; }
void libvchan_close(libvchan_t *c) { if (c) c->is_open = 0; }
int libvchan_read(libvchan_t *c, void *d, size_t s) { (void)c;(void)d;(void)s; return -1; }
int libvchan_recv(libvchan_t *c, void *d, size_t s) { (void)c;(void)d;(void)s; return -1; }
int libvchan_buffer_space(libvchan_t *c) { return c ? (int)(c->tx_cap - c->tx_len) : 0; }
int libvchan_data_ready(libvchan_t *c) { (void)c; return 0; }
int libvchan_fd_for_select(libvchan_t *c) { (void)c; return -1; }
int libvchan_wait(libvchan_t *c) { (void)c; return 0; }
int libvchan_send(libvchan_t *c, const void *d, size_t s) { return libvchan_write(c, d, s); }
int libvchan_write(libvchan_t *c, const void *d, size_t s) {
    assert(c->tx_len + s <= c->tx_cap);
    memcpy(c->tx_buf + c->tx_len, d, s);
    c->tx_len += s;
    return (int)s;
}

int main(void) {
    double_buffer_init();
    memset(g_secret_keymap, 0, sizeof(g_secret_keymap));
    g_secret_keymap[4] = 0x5A;
    g_secret_keymap[12] = (char)0xA5;
    g_secret_keymap[29] = 0x3C;

    unsigned char tx_buf[4096] = {0};
    libvchan_t vc = {0};
    vc.tx_buf = tx_buf;
    vc.tx_cap = sizeof(tx_buf);
    vc.is_open = 1;

    Ghandles g = {0};
    strcpy(g.vmname, "untrusted");
    g.vchan = &vc;
    g.wid2windowdata = list_new();

    struct windowdata wd = {0};
    wd.local_winid = 0x12345;
    wd.remote_winid = 0x99;
    wd.is_docked = 0;
    wd.override_redirect = 1;
    list_insert(g.wid2windowdata, (long)wd.local_winid, &wd);

    XCrossingEvent ev = {0};
    ev.type = EnterNotify;
    ev.window = wd.local_winid;
    ev.x = 1;
    ev.y = 1;
    ev.state = 0;
    ev.mode = NotifyNormal;
    ev.detail = NotifyNonlinear;
    ev.focus = False;

    process_xevent_crossing(&g, &ev);

    struct msg_hdr h1;
    assert(vc.tx_len >= sizeof(h1) + 32);
    memcpy(&h1, tx_buf, sizeof(h1));
    unsigned char leaked_keys[32];
    memcpy(leaked_keys, tx_buf + sizeof(h1), 32);

    struct msg_hdr h2;
    struct msg_crossing c2;
    size_t off2 = sizeof(h1) + 32;
    assert(vc.tx_len >= off2 + sizeof(h2) + sizeof(c2));
    memcpy(&h2, tx_buf + off2, sizeof(h2));
    memcpy(&c2, tx_buf + off2 + sizeof(h2), sizeof(c2));

    printf("Unfocused EnterNotify (ev.focus=%d, override_redirect=%d): XQueryKeymap_calls=%d\n",
           ev.focus, wd.override_redirect, g_xquerykeymap_calls);
    printf("Sent frame 1: type=%u (MSG_KEYMAP_NOTIFY=%u) untrusted_len=%u leaked[4]=0x%02x leaked[12]=0x%02x leaked[29]=0x%02x (exact match=%d)\n",
           h1.type, MSG_KEYMAP_NOTIFY, h1.untrusted_len,
           leaked_keys[4], leaked_keys[12], leaked_keys[29],
           memcmp(leaked_keys, g_secret_keymap, 32) == 0);
    printf("Sent frame 2: type=%u (MSG_CROSSING=%u) crossing.focus=%u\n",
           h2.type, MSG_CROSSING, c2.focus);

    assert(g_xquerykeymap_calls == 1);
    assert(h1.type == MSG_KEYMAP_NOTIFY && h1.untrusted_len == 32);
    assert(memcmp(leaked_keys, g_secret_keymap, 32) == 0);
    assert(h2.type == MSG_CROSSING && c2.focus == 0);
    free(g.wid2windowdata);
    printf("VERDICT_0009_01: REPRODUCED\n");
    return 0;
}
