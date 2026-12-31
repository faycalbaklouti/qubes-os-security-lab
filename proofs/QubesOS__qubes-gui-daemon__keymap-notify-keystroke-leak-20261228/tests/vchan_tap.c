#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

struct msg_hdr {
    uint32_t type;
    uint32_t window;
    uint32_t untrusted_len;
};

enum {
    MSG_MIN = 123,
    MSG_KEYPRESS,
    MSG_BUTTON,
    MSG_MOTION,
    MSG_CROSSING,
    MSG_FOCUS,
    MSG_RESIZE,
    MSG_CREATE,
    /** Destroy a window.  In version 1.4 and below, it is only sent by
     * the agent.  In version 1.5 and above, it is sent by the daemon to
     * acknowledge window destruction.  No body. */
    MSG_DESTROY,
    MSG_MAP,
    MSG_UNMAP, // 133
    MSG_CONFIGURE,
    MSG_MFNDUMP,
    MSG_SHMIMAGE,
    MSG_CLOSE,
    MSG_EXECUTE,
    MSG_CLIPBOARD_REQ,
    MSG_CLIPBOARD_DATA,
    MSG_WMNAME,
    MSG_KEYMAP_NOTIFY,
    MSG_DOCK, // 143
    MSG_WINDOW_HINTS,
    MSG_WINDOW_FLAGS,
    MSG_WMCLASS,
    MSG_WINDOW_DUMP,
    MSG_CURSOR,
    MSG_WINDOW_DUMP_ACK,
    MSG_CLIPBOARD_DATA_IMAGE,
    MSG_MAX,
};
enum {
    WINDOW_DUMP_TYPE_GRANT_REFS
};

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
            } else if (h.type == MSG_BUTTON) {
                fprintf(logf, "VCHAN_MSG_BUTTON win=0x%x\n", h.window);
            }
        }
    }
    return r;
}
