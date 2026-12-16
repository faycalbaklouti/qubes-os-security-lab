/* gui-fuzz: structure-aware mutator for the qubes-guid fuzz target.
 * It keeps the record framing and (most of the time) the msg_hdr.untrusted_len of each GUI
 * protocol message consistent, because since protocol 1.6 the daemon exits on any length
 * mismatch and plain byte mutations would rarely get past the first message.  One mutation
 * in sixteen is still a raw libFuzzer mutation, so broken framing is covered too. */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <stdint.h>
#include <stddef.h>
#include <string.h>
#include <qubes-gui-protocol.h>
#include "u22_fmt.h"

size_t LLVMFuzzerMutate(uint8_t *Data, size_t Size, size_t MaxSize);

enum { I_VER, I_MSG, I_RAW, I_OP };
struct item { uint8_t kind, op; const uint8_t *p; uint32_t len; };
#define MAXITEMS 2048
#define POOL (1u << 19)

static uint32_t rs;
static uint32_t rnd(void) { rs ^= rs << 13; rs ^= rs >> 17; rs ^= rs << 5; return rs; }
static uint32_t rn(uint32_t n) { return n ? rnd() % n : 0; }

static uint8_t pool[POOL];
static size_t pool_len;
static uint8_t *palloc(size_t n)
{
    if (pool_len + n > POOL)
        return NULL;
    uint8_t *p = pool + pool_len;
    pool_len += n;
    return p;
}

static const uint32_t ivals[] = {
    0, 1, 2, 3, 4, 5, 8, 16, 22, 24, 31, 32, 33, 48, 64, 100, 127, 128, 255, 256, 640, 1023,
    1024, 1080, 1919, 1920, 1921, 4095, 4096, 4097, 6143, 6144, 6145, 16383, 16384, 16385,
    32767, 32768, 65535, 65536, 0x7fffffff, 0x80000000, 0xffffffff, 0xfffffffe, 0xffffff00,
    (uint32_t)-16384, (uint32_t)-16385, (uint32_t)-6144, (uint32_t)-1920, (uint32_t)-100,
    (uint32_t)-2, 0x100, 0x101, 0x199, 0x19a, 0x10000, 0x3fffffff, 0x40000000,
};
static uint32_t ival(void) { return ivals[rn(sizeof ivals / sizeof ivals[0])]; }
static uint32_t rdim(void)
{
    uint32_t r = rn(20);
    if (r < 12) return 1 + rn(96);
    if (r < 16) return 1 + rn(700);
    if (r < 19) return ival();
    return rnd();
}
static uint32_t rpos(void)
{
    uint32_t r = rn(20);
    if (r < 12) return rn(1900);
    if (r < 15) return (uint32_t)-(int32_t)rn(300);
    if (r < 19) return ival();
    return rnd();
}
#ifdef U22_AGENT
extern uint32_t u22_mut_windows[8];
extern unsigned u22_mut_nwindows;
static uint32_t rwin(void)
{
    uint32_t r = rn(40);
    if (r < 34 && u22_mut_nwindows) return u22_mut_windows[rn(u22_mut_nwindows)];
    if (r < 36) return 0;
    return rnd();
}
#else
static uint32_t rwin(void)
{
    uint32_t r = rn(40);
    if (r < 34) return 1 + rn(6);
    if (r < 36) return 0;
    return rnd();
}
#endif
static void w32(uint8_t *p, uint32_t v) { memcpy(p, &v, 4); }
static uint32_t r32(const uint8_t *p) { uint32_t v; memcpy(&v, p, 4); return v; }

static const uint32_t versions[] = {
    0x10009, 0x10009, 0x10009, 0x10008, 0x10008, 0x10007, 0x10006, 0x10005, 0x10004, 0x10003,
    0x10002, 0x10001, 0x10000, 0x1000a, 0x1ffff, 0x20000, 0x0, 0xffffffff,
};

#ifdef U22_AGENT
/* stream start for the agent: the daemon's version and struct msg_xconf */
#define VER_LEN 20
uint32_t u22_mut_windows[8];
unsigned u22_mut_nwindows;
#else
#define VER_LEN 4
#endif

static void put_ver(uint8_t *p, uint32_t v)
{
    w32(p, v);
#ifdef U22_AGENT
    w32(p + 4, 1920); w32(p + 8, 1080); w32(p + 12, 24); w32(p + 16, 8101);
#endif
}

#ifdef U22_AGENT
static const uint8_t msg_types[] = {
    MSG_KEYPRESS, MSG_KEYPRESS, MSG_BUTTON, MSG_BUTTON, MSG_MOTION, MSG_MOTION, MSG_CROSSING,
    MSG_CROSSING, MSG_FOCUS, MSG_FOCUS, MSG_CONFIGURE, MSG_CONFIGURE, MSG_MAP, MSG_CLOSE,
    MSG_CLIPBOARD_REQ, MSG_CLIPBOARD_REQ, MSG_CLIPBOARD_DATA, MSG_CLIPBOARD_DATA, 150, 150,
    MSG_KEYMAP_NOTIFY, MSG_WINDOW_FLAGS, MSG_WINDOW_FLAGS, MSG_DESTROY, MSG_WINDOW_DUMP_ACK,
    MSG_EXECUTE, MSG_CREATE,
};
#else
static const uint8_t msg_types[] = {
    MSG_CREATE, MSG_CREATE, MSG_CREATE, MSG_DESTROY, MSG_MAP, MSG_MAP, MSG_UNMAP, MSG_CONFIGURE,
    MSG_CONFIGURE, MSG_MFNDUMP, MSG_SHMIMAGE, MSG_SHMIMAGE, MSG_SHMIMAGE, MSG_CLIPBOARD_DATA,
    MSG_WMNAME, MSG_DOCK, MSG_DOCK, MSG_WINDOW_HINTS, MSG_WINDOW_FLAGS, MSG_WMCLASS,
    MSG_WINDOW_DUMP, MSG_WINDOW_DUMP, MSG_WINDOW_DUMP, MSG_CURSOR, 150 /* CLIPBOARD_DATA_IMAGE */,
    MSG_KEYPRESS, MSG_CLOSE, MSG_EXECUTE, MSG_CLIPBOARD_REQ, MSG_WINDOW_DUMP_ACK, MSG_RESIZE,
};
#endif

static void rtext(uint8_t *p, size_t n)
{
    static const char *const frag[] = { "term", "Firefox", "\xE2\x80\xA6", "\xC3\xA9", "\xF0\x9F\x98\x80",
        "\xED\xA0\x80", "\xC0\xAF", "%s%n", "xscreensaver", "fuzzvm:", "\x1b[2J", "\xff", " ", "a" };
    size_t o = 0;
    uint32_t mode = rn(4);
    memset(p, 0, n);
    if (mode == 0)
        return;
    while (o < n) {
        const char *f = frag[rn(sizeof frag / sizeof frag[0])];
        size_t l = strlen(f);
        if (o + l > n || (mode == 1 && rn(6) == 0))
            break;
        memcpy(p + o, f, l);
        o += l;
    }
    if (mode == 3)
        for (size_t i = o; i < n; i++)
            p[i] = (uint8_t)(1 + rn(255));
}

/* a complete message (header and body) of the given type for window win */
static int gen_msg(uint32_t type, uint32_t win, struct item *it)
{
    uint8_t tmp[12 + 16 + 4 * 1024 + 64];
    size_t blen = 0;
    uint8_t *b = tmp + 12;

#ifdef U22_AGENT
    /* daemon to agent messages */
    switch (type) {
    case MSG_KEYPRESS:
        w32(b, 2 + rn(2)); w32(b + 4, rpos()); w32(b + 8, rpos()); w32(b + 12, rn(4) ? rn(256) : rnd());
        w32(b + 16, rn(8) ? 8 + rn(248) : ival());
        blen = 20;
        goto done;
    case MSG_BUTTON:
        w32(b, 4 + rn(2)); w32(b + 4, rpos()); w32(b + 8, rpos()); w32(b + 12, rn(0x2000));
        w32(b + 16, rn(8) ? 1 + rn(9) : ival());
        blen = 20;
        goto done;
    case MSG_MOTION:
        w32(b, rpos()); w32(b + 4, rpos()); w32(b + 8, rn(0x2000)); w32(b + 12, rn(2));
        blen = 16;
        goto done;
    case MSG_CROSSING:
        w32(b, 7 + rn(2)); w32(b + 4, rpos()); w32(b + 8, rpos()); w32(b + 12, rn(0x2000));
        w32(b + 16, rn(4) ? 0 : rn(4)); w32(b + 20, rn(8)); w32(b + 24, rn(2));
        blen = 28;
        goto done;
    case MSG_FOCUS:
        w32(b, 9 + rn(2)); w32(b + 4, rn(4) ? 0 : rn(4)); w32(b + 8, rn(8));
        blen = 12;
        goto done;
    case MSG_KEYMAP_NOTIFY:
        for (int i = 0; i < 32; i++)
            b[i] = (uint8_t)(rn(4) ? 0 : rnd());
        blen = 32;
        goto done;
    case MSG_CLOSE: case MSG_CLIPBOARD_REQ: case MSG_DESTROY: case MSG_WINDOW_DUMP_ACK:
        blen = 0;
        goto done;
    default:
        break;
    }
#endif
    switch (type) {
    case MSG_CREATE:
        w32(b, rpos()); w32(b + 4, rpos()); w32(b + 8, rdim()); w32(b + 12, rdim());
        w32(b + 16, rn(4) ? 0 : rwin()); w32(b + 20, rn(3) == 0);
        blen = 24;
        break;
    case MSG_MAP:
        w32(b, rn(3) ? 0 : rwin()); w32(b + 4, rn(3) == 0);
        blen = 8;
        break;
    case MSG_CONFIGURE:
        w32(b, rpos()); w32(b + 4, rpos()); w32(b + 8, rdim()); w32(b + 12, rdim()); w32(b + 16, rn(4) == 0);
        blen = 20;
        break;
    case MSG_SHMIMAGE:
        w32(b, rn(4) ? 0 : rpos()); w32(b + 4, rn(4) ? 0 : rpos()); w32(b + 8, rdim()); w32(b + 12, rdim());
        blen = 16;
        break;
    case MSG_WINDOW_DUMP: {
        uint32_t w = rn(10) ? 1 + rn(64) : rdim(), h = rn(10) ? 1 + rn(64) : rdim();
        uint64_t pages = ((uint64_t)w * h * 4 + 4095) >> 12;
        uint32_t n;
        if (rn(8) == 0) pages += rn(3);
        if (rn(12) == 0 && pages) pages -= 1;
        n = pages > 1024 ? 1024 : (uint32_t)pages;
        w32(b, rn(30) ? 0 : rn(3)); w32(b + 4, w); w32(b + 8, h); w32(b + 12, 24);
        for (uint32_t i = 0; i < n; i++)
            w32(b + 16 + 4 * i, rn(4) ? 8 + i : rnd());
        blen = 16 + 4 * (size_t)n;
        break;
    }
    case MSG_MFNDUMP: {
        uint32_t w = 1 + rn(64), h = 1 + rn(64), off = rn(4) ? 0 : rn(4200);
        uint64_t pages = ((uint64_t)w * h * 4 + off + 4095) >> 12;
        uint32_t n;
        if (rn(8) == 0) pages += rn(3);
        n = pages > 1024 ? 1024 : (uint32_t)pages;
        w32(b, rnd()); w32(b + 4, rn(10) ? w : rdim()); w32(b + 8, rn(10) ? h : rdim()); w32(b + 12, 24);
        w32(b + 16, off); w32(b + 20, n); w32(b + 24, 7);
        for (uint32_t i = 0; i < n; i++)
            w32(b + 28 + 4 * i, 0x1000 + i);
        blen = 28 + 4 * (size_t)n;
        break;
    }
    case MSG_WMNAME:
        rtext(b, 128); blen = 128;
        break;
    case MSG_WMCLASS:
        rtext(b, 64); rtext(b + 64, 64); blen = 128;
        break;
    case MSG_WINDOW_HINTS:
        w32(b, rn(4) ? rn(0x400) : rnd());
        for (int i = 1; i < 9; i++)
            w32(b + 4 * i, rdim());
        blen = 36;
        break;
    case MSG_WINDOW_FLAGS:
        w32(b, rn(6) ? rn(8) : rnd()); w32(b + 4, rn(6) ? rn(8) : rnd());
        blen = 8;
        break;
    case MSG_CURSOR:
        w32(b, rn(3) ? 0x100 + rn(0x9a) : (rn(2) ? 0 : ival()));
        blen = 4;
        break;
    case MSG_CLIPBOARD_DATA:
        blen = rn(4) ? rn(64) : rn(1500);
        for (size_t i = 0; i < blen; i++)
            b[i] = (uint8_t)('a' + rn(26));
        break;
    case 150: {
        uint32_t w = 1 + rn(8), h = 1 + rn(8);
        w32(b, rn(8) ? w : ival()); w32(b + 4, rn(8) ? h : ival());
        blen = 8 + (size_t)w * h * 4;
        for (size_t i = 8; i < blen; i++)
            b[i] = (uint8_t)rnd();
        break;
    }
    case MSG_DESTROY: case MSG_UNMAP: case MSG_DOCK:
        blen = 0;
        break;
    default:
        blen = rn(3) ? 0 : rn(32);
        for (size_t i = 0; i < blen; i++)
            b[i] = (uint8_t)rnd();
        break;
    }
#ifdef U22_AGENT
done:
#endif
    w32(tmp, type); w32(tmp + 4, win); w32(tmp + 8, (uint32_t)blen);
    uint8_t *p = palloc(12 + blen);
    if (!p)
        return 0;
    memcpy(p, tmp, 12 + blen);
    it->kind = I_MSG; it->op = 0; it->p = p; it->len = (uint32_t)(12 + blen);
    return 1;
}

static int gen_op(struct item *it)
{
#ifdef U22_AGENT
    /* agent target: record types 1..15 are in-VM application actions (agent_drv.c) */
    static const uint8_t ops[] = { 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 3, 4, 4, 5, 5, 6, 7, 7, 8, 8, 9, 9, 9, 9, 10, 10, 10, 11, 12, 13, 14 };
    uint8_t aop = ops[rn(sizeof ops)];
    uint32_t alen = aop == 1 ? 0 : 9;
    uint8_t *ap = palloc(alen ? alen : 1);
    if (!ap)
        return 0;
    for (uint32_t i = 0; i < alen; i++)
        ap[i] = (uint8_t)(rn(3) ? rn(8) : rnd());
    it->kind = I_OP; it->op = aop; it->p = ap; it->len = alen;
    return 1;
#else
    static const uint8_t ops[] = {
        R_PUMP, R_PUMP, R_PUMP, R_PUMP, R_PUMP, R_PUMP, R_PUMP, R_PUMP, R_PUMP, R_PUMP,
        R_MOTION, R_MOTION_WIN, R_MOTION_WIN, R_MOTION_WIN, R_BUTTON, R_BUTTON, R_KEY, R_COPY, R_COPY,
        R_PASTE, R_PASTE, R_ENV_CONFIGURE, R_ENV_CONFIGURE, R_ENV_SYNTH_CONFIGURE, R_ENV_REPARENT,
        R_ENV_WM_STATE, R_ENV_CLOSE, R_ENV_MAPSTATE, R_ENV_FOCUS, R_ENV_WORKAREA, R_ENV_SCREENSAVER,
        R_TRAY, R_TRAY, R_CLIP_SEED, R_CLIP_SEED, R_TIME, R_AGENT, R_RELOAD, R_ENV_STACK, R_ENV_PING,
    };
    uint8_t op = ops[rn(sizeof ops)];
    uint32_t len = op == R_PUMP || op == R_COPY || op == R_PASTE || op == R_RELOAD ? 0 : 9;
    uint8_t *p = palloc(len ? len : 1);
    if (!p)
        return 0;
    for (uint32_t i = 0; i < len; i++)
        p[i] = (uint8_t)(rn(3) ? rn(8) : rnd());
    it->kind = I_OP; it->op = op; it->p = p; it->len = len;
    return 1;
#endif
}

static int parse_items(const uint8_t *d, size_t n, struct item *it, int max)
{
    static struct u22_rec recs[U22_MAX_RECS];
    int nr = u22_parse(d, n, recs, U22_MAX_RECS), c = 0, seen_ver = 0;
    for (int i = 0; i < nr && c < max - 2; i++) {
        if (recs[i].type != R_VCHAN) {
            it[c].kind = I_OP; it[c].op = recs[i].type; it[c].p = recs[i].p; it[c].len = recs[i].len;
            c++;
            continue;
        }
        const uint8_t *p = recs[i].p;
        size_t left = recs[i].len;
        if (!seen_ver && left >= VER_LEN) {
            it[c].kind = I_VER; it[c].op = 0; it[c].p = p; it[c].len = VER_LEN; c++;
            p += VER_LEN; left -= VER_LEN; seen_ver = 1;
        }
        while (left && c < max - 2) {
            if (left >= 12 && (size_t)r32(p + 8) <= left - 12) {
                uint32_t l = 12 + r32(p + 8);
                it[c].kind = I_MSG; it[c].op = 0; it[c].p = p; it[c].len = l; c++;
                p += l; left -= l;
            } else {
                it[c].kind = I_RAW; it[c].op = 0; it[c].p = p; it[c].len = (uint32_t)left; c++;
                left = 0;
            }
        }
    }
    return c;
}

static size_t serialize(const struct item *it, int n, uint8_t *out, size_t max)
{
    size_t o = 0;
    int i = 0;
    while (i < n) {
        if (it[i].kind == I_OP) {
            if (o + 3 + it[i].len > max)
                break;
            out[o] = it[i].op; out[o + 1] = (uint8_t)it[i].len; out[o + 2] = (uint8_t)(it[i].len >> 8);
            memcpy(out + o + 3, it[i].p, it[i].len);
            o += 3 + it[i].len;
            i++;
            continue;
        }
        size_t hdr = o, plen = 0;
        if (o + 3 > max)
            break;
        o += 3;
        while (i < n && it[i].kind != I_OP && plen + it[i].len <= 60000) {
            if (o + it[i].len > max) { i = n; break; }
            memcpy(out + o, it[i].p, it[i].len);
            o += it[i].len; plen += it[i].len;
            i++;
        }
        out[hdr] = R_VCHAN; out[hdr + 1] = (uint8_t)plen; out[hdr + 2] = (uint8_t)(plen >> 8);
        if (!plen && i < n && it[i].kind != I_OP) {
            o = hdr;
            i++;
        }
    }
    return o;
}

static void ins(struct item *it, int *n, int at, const struct item *x)
{
    if (*n >= MAXITEMS - 1)
        return;
    memmove(it + at + 1, it + at, (size_t)(*n - at) * sizeof *it);
    it[at] = *x;
    (*n)++;
}
static void del(struct item *it, int *n, int at)
{
    memmove(it + at, it + at + 1, (size_t)(*n - at - 1) * sizeof *it);
    (*n)--;
}
static int pick_kind(const struct item *it, int n, int kind)
{
    int idx[MAXITEMS], c = 0;
    for (int i = 0; i < n; i++)
        if (it[i].kind == kind)
            idx[c++] = i;
    return c ? idx[rn((uint32_t)c)] : -1;
}
static int own(struct item *x)
{
    uint8_t *p = palloc(x->len ? x->len : 1);
    if (!p)
        return 0;
    memcpy(p, x->p, x->len);
    x->p = p;
    return 1;
}

static void mutate_once(struct item *it, int *n)
{
    uint32_t r = rn(100);
    struct item x;
    int i;

    if (*n == 0 || it[0].kind != I_VER) {
        uint8_t *p = palloc(VER_LEN);
        if (!p) return;
        put_ver(p, versions[rn(3)]);
        x.kind = I_VER; x.op = 0; x.p = p; x.len = VER_LEN;
        ins(it, n, 0, &x);
    }
    if (r < 28) {
        if ((i = pick_kind(it, *n, I_MSG)) < 0 || !own(&it[i])) goto insert;
        uint8_t *p = (uint8_t *)it[i].p;
        uint32_t blen = it[i].len - 12, s = rn(10);
        if (s < 5 && blen >= 4) {
            uint32_t off = 12 + 4 * rn(blen / 4), m = rn(6);
            uint32_t v = r32(p + off);
            if (m == 0) v = ival(); else if (m == 1) v += 1; else if (m == 2) v -= 1;
            else if (m == 3) v = rdim(); else if (m == 4) v = rpos(); else v ^= 1u << rn(32);
            w32(p + off, v);
        } else if (s < 7 && blen) {
            p[12 + rn(blen)] = (uint8_t)rnd();
        } else if (s < 9) {
            w32(p + 4, rwin());
        } else {
            uint32_t l = r32(p + 8), m = rn(4);
            w32(p + 8, m == 0 ? l + 1 : m == 1 ? l - 1 : m == 2 ? ival() : l + 4);
        }
    } else if (r < 55) {
insert:
        if (!gen_msg(msg_types[rn(sizeof msg_types)], rwin(), &x)) return;
        ins(it, n, 1 + (int)rn((uint32_t)*n), &x);
        if (rn(3) == 0 && gen_op(&x)) {
            x.op = R_PUMP; x.len = 0;
            ins(it, n, 1 + (int)rn((uint32_t)*n), &x);
        }
    } else if (r < 63) {
        if ((i = pick_kind(it, *n, I_MSG)) < 0) goto insert;
        uint32_t win = r32(it[i].p + 4);
        if (!gen_msg(msg_types[rn(sizeof msg_types)], win, &x)) return;
        it[i] = x;
    } else if (r < 70) {
        if (*n > 2) del(it, n, 1 + (int)rn((uint32_t)*n - 1));
    } else if (r < 76) {
        if (*n > 1) { i = 1 + (int)rn((uint32_t)*n - 1); x = it[i]; ins(it, n, 1 + (int)rn((uint32_t)*n), &x); }
    } else if (r < 81) {
        if (*n > 2) {
            int a = 1 + (int)rn((uint32_t)*n - 1), b = 1 + (int)rn((uint32_t)*n - 1);
            x = it[a]; it[a] = it[b]; it[b] = x;
        }
    } else if (r < 94) {
        if (!gen_op(&x)) return;
        ins(it, n, 1 + (int)rn((uint32_t)*n), &x);
    } else if (r < 97) {
        if ((i = pick_kind(it, *n, I_OP)) < 0 || !gen_op(&x)) return;
        x.op = rn(2) ? it[i].op : x.op;
#ifndef U22_AGENT
        if (x.op == R_PUMP || x.op == R_COPY || x.op == R_PASTE || x.op == R_RELOAD) x.len = 0;
#else
        if (x.op == 1) x.len = 0;
#endif
        it[i] = x;
    } else {
        uint8_t *p = palloc(VER_LEN);
        if (!p) return;
        put_ver(p, versions[rn(sizeof versions / sizeof versions[0])]);
        it[0].p = p;
    }
}

size_t LLVMFuzzerCustomMutator(uint8_t *Data, size_t Size, size_t MaxSize, unsigned int Seed)
{
    static uint8_t in[U22_MAX_INPUT];
    static struct item it[MAXITEMS];
    int n, k;

    rs = Seed ? Seed : 0x9e3779b9u;
    if (Size > sizeof in || rn(16) == 0)
        return LLVMFuzzerMutate(Data, Size, MaxSize);
    memcpy(in, Data, Size);
    pool_len = 0;
    n = parse_items(in, Size, it, MAXITEMS - 8);
    k = 1 + (rn(4) == 0) + (rn(10) == 0) * 2;
    while (k--)
        mutate_once(it, &n);
    size_t out = serialize(it, n, Data, MaxSize);
    return out ? out : LLVMFuzzerMutate(Data, Size, MaxSize);
}

size_t LLVMFuzzerCustomCrossOver(const uint8_t *Data1, size_t Size1, const uint8_t *Data2, size_t Size2,
                                 uint8_t *Out, size_t MaxOutSize, unsigned int Seed)
{
    static struct item a[MAXITEMS], b[MAXITEMS], c[MAXITEMS];
    int na, nb, nc = 0;

    rs = Seed ? Seed : 0x85ebca6bu;
    na = parse_items(Data1, Size1, a, MAXITEMS / 2 - 8);
    nb = parse_items(Data2, Size2, b, MAXITEMS / 2 - 8);
    int ca = na ? 1 + (int)rn((uint32_t)na) : 0;
    int sb = nb ? (int)rn((uint32_t)nb) : 0;
    for (int i = 0; i < ca; i++)
        c[nc++] = a[i];
    for (int i = sb; i < nb; i++)
        if (b[i].kind != I_VER)
            c[nc++] = b[i];
    return serialize(c, nc, Out, MaxOutSize);
}
