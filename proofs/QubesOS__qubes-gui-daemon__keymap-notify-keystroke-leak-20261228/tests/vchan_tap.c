#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <qubes-gui-protocol.h>

static int (*real_recv)(void *, void *, size_t) = NULL;
static FILE *logf = NULL;
static int expect_keymap = 0;
static uint8_t km_buf[32];
static size_t km_pos = 0;

static void ensure_init(void) {
    if (!real_recv) real_recv = dlsym(RTLD_NEXT, "libvchan_read");
    if (!logf) {
        logf = fopen("/tmp/vchan_keymap.log", "a");
        if (logf) setvbuf(logf, NULL, _IOLBF, 0);
    }
}

int libvchan_read(void *ctrl, void *data, size_t size) {
    ensure_init();
    int r = real_recv(ctrl, data, size);
    if (r > 0 && logf) {
        if (expect_keymap) {
            size_t take = (size_t)r;
            if (km_pos + take > 32) take = 32 - km_pos;
            memcpy(km_buf + km_pos, data, take);
            km_pos += take;
            if (km_pos == 32) {
                fprintf(logf, "VCHAN_MSG_KEYMAP_NOTIFY keycodes=");
                int any = 0;
                for (int kc = 0; kc < 256; kc++) {
                    if (km_buf[kc / 8] & (1u << (kc % 8))) {
                        fprintf(logf, "%s%d", any ? "," : "", kc);
                        any = 1;
                    }
                }
                if (!any) fprintf(logf, "NONE");
                fprintf(logf, "\n");
                expect_keymap = 0;
                km_pos = 0;
            }
        } else if (r == (int)sizeof(struct msg_hdr)) {
            struct msg_hdr h;
            memcpy(&h, data, sizeof(h));
            if (h.type == MSG_KEYMAP_NOTIFY && h.untrusted_len == 32) {
                expect_keymap = 1;
                km_pos = 0;
            } else if (h.type == MSG_FOCUS) {
                fprintf(logf, "VCHAN_MSG_FOCUS win=0x%x\n", h.window);
            } else if (h.type == MSG_CROSSING) {
                fprintf(logf, "VCHAN_MSG_CROSSING win=0x%x\n", h.window);
            } else if (h.type == MSG_KEYPRESS) {
                fprintf(logf, "VCHAN_MSG_KEYPRESS win=0x%x\n", h.window);
            }
        }
    }
    return r;
}
