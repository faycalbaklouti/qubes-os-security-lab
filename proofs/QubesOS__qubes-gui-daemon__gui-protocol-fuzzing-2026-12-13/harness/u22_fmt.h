#ifndef U22_FMT_H
#define U22_FMT_H
#include <stdint.h>
#include <stddef.h>

#define U22_MAX_INPUT (1u << 20)
#define U22_MAX_RECS 1024

enum {
    R_VCHAN = 0, R_PUMP, R_MOTION, R_MOTION_WIN, R_BUTTON, R_KEY, R_COPY, R_PASTE,
    R_ENV_CONFIGURE, R_ENV_SYNTH_CONFIGURE, R_ENV_REPARENT, R_ENV_WM_STATE, R_ENV_CLOSE,
    R_ENV_MAPSTATE, R_ENV_FOCUS, R_ENV_WORKAREA, R_ENV_SCREENSAVER, R_TRAY, R_CLIP_SEED,
    R_TIME, R_AGENT, R_RELOAD, R_ENV_STACK, R_ENV_PING, R_NTYPES
};

struct u22_rec { uint8_t type; uint16_t len; const uint8_t *p; };

static inline int u22_parse(const uint8_t *d, size_t n, struct u22_rec *r, int max)
{
    int c = 0;
    size_t o = 0;
    while (o + 3 <= n && c < max) {
        size_t len = (size_t)d[o + 1] | ((size_t)d[o + 2] << 8);
        r[c].type = (uint8_t)(d[o] % R_NTYPES);
        o += 3;
        if (len > n - o)
            len = n - o;
        r[c].len = (uint16_t)len;
        r[c].p = d + o;
        o += len;
        c++;
    }
    return c;
}
#endif
