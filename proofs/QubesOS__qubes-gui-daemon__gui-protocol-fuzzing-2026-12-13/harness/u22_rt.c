/* gui-fuzz fuzz harness runtime, shared by the gui-daemon and gui-agent targets.
 * Compiled WITHOUT u22_redirect.h: everything here is the "outside world" of the code under
 * test (process exit, child processes, the vchan peer, the allocator bookkeeping). */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stdarg.h>
#include <unistd.h>
#include <errno.h>
#include <signal.h>
#include <time.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <sys/eventfd.h>
#include <sys/ioctl.h>
#include <X11/Xlib.h>
#include <glib-object.h>
#include <libvchan.h>
#include <qubes-gui-protocol.h>
#include "u22.h"
#include "u22_rt.h"

sigjmp_buf u22_top, u22_xerr;
int u22_in_target, u22_in_xerr, u22_x_fatal_pending, u22_faithful;
unsigned long u22_n_exit, u22_n_xfatal, u22_n_system, u22_n_fork, u22_n_notify,
       u22_n_leak_normal, u22_n_out_msgs, u22_n_out_bytes, u22_n_cut;
int u22_policy_allow = 1;
u22_out_hook_fn u22_out_hook;

static int child_exit_code = 1;
static int trace_out;
static const char *suppress_list;
static FILE *leak_log;

/* libFuzzer points fd 2 at /dev/null for the target (-close_fd_mask); keep the real one */
static int diag_fd = 2;

void u22_diag(const char *fmt, ...)
{
    va_list ap;
    va_start(ap, fmt);
    vdprintf(diag_fd, fmt, ap);
    va_end(ap);
}

static void say(const char *s)
{
    if (write(diag_fd, s, strlen(s)) < 0) { }
}


void u22_check_fatal(void)
{
    if (u22_x_fatal_pending && u22_in_target && !u22_in_xerr) {
        u22_n_xfatal++;
        siglongjmp(u22_top, 2);
    }
}

_Noreturn void u22_exit(int status);
_Noreturn void u22_exit(int status)
{
    if (u22_faithful)
        _exit(status);
    if (!u22_in_target) {
        fprintf(stderr, "u22: exit(%d) outside a fuzz input (initialisation failed?)\n", status);
        _exit(90);
    }
    if (u22_in_xerr)
        siglongjmp(u22_xerr, 1);
    u22_n_exit++;
    siglongjmp(u22_top, 1);
}

_Noreturn void u22__exit(int status);
_Noreturn void u22__exit(int status) { u22_exit(status); }

/* U22_SUPPRESS is a '|' separated list; an entry matches when it occurs in the text */
static int suppressed(const char *what)
{
    if (!suppress_list || !what)
        return 0;
    const char *s = suppress_list;
    while (*s) {
        const char *e = strchr(s, '|');
        size_t n = e ? (size_t)(e - s) : strlen(s);
        if (n && n < 200) {
            char tok[200];
            memcpy(tok, s, n);
            tok[n] = 0;
            if (strstr(what, tok))
                return 1;
        }
        if (!e)
            break;
        s = e + 1;
    }
    return 0;
}

_Noreturn void u22_abort(void);
_Noreturn void u22_abort(void)
{
    /* after a fatal X error the real process is already gone */
    if (!u22_faithful && u22_in_target && (u22_x_fatal_pending || suppressed("abort")))
        siglongjmp(u22_top, 3);
    say("U22-ABORT: abort() reached in code under test\n");
    abort();
}

_Noreturn void u22_assert_fail(const char *a, const char *f, unsigned l, const char *fn);
_Noreturn void u22_assert_fail(const char *a, const char *f, unsigned l, const char *fn)
{
    if (!u22_faithful && u22_in_target && (u22_x_fatal_pending || suppressed(a)))
        siglongjmp(u22_top, 3);
    u22_diag("U22-ASSERT: %s:%u: %s: Assertion `%s' failed.\n", f, l, fn, a);
    abort();
}

_Noreturn void u22_err(int status, const char *fmt, ...);
_Noreturn void u22_err(int status, const char *fmt, ...)
{
    int e = errno;
    va_list ap;
    va_start(ap, fmt);
    if (fmt) vfprintf(stderr, fmt, ap);
    va_end(ap);
    fprintf(stderr, ": %s\n", strerror(e));
    u22_exit(status);
}

_Noreturn void u22_errx(int status, const char *fmt, ...);
_Noreturn void u22_errx(int status, const char *fmt, ...)
{
    va_list ap;
    va_start(ap, fmt);
    if (fmt) vfprintf(stderr, fmt, ap);
    va_end(ap);
    fputc('\n', stderr);
    u22_exit(status);
}

/* A sanitizer report after the daemon already "exited" in its X error handler is not a
 * state the real process can reach.  Drop it; the worker loop restarts the fuzzer. */
void __asan_on_error(void);
void __asan_on_error(void)
{
    if (u22_x_fatal_pending && u22_in_target && !u22_faithful) {
        say("U22-ZOMBIE: sanitizer report after fatal X error discarded\n");
        _exit(77);
    }
}
void __ubsan_on_report(void);
void __ubsan_on_report(void)
{
    __asan_on_error();
}


pid_t u22_fork(void);
pid_t u22_fork(void) { u22_n_fork++; return 424242; }

pid_t u22_waitpid(pid_t pid, int *status, int options);
pid_t u22_waitpid(pid_t pid, int *status, int options)
{
    (void)options;
    if (status)
        *status = (child_exit_code & 0xff) << 8;
    return pid;
}

/* exec replaces the process image: the daemon is gone */
int u22_execl(const char *path, const char *arg, ...);
int u22_execl(const char *path, const char *arg, ...) { (void)path; (void)arg; u22_exit(0); }
int u22_execlp(const char *file, const char *arg, ...);
int u22_execlp(const char *file, const char *arg, ...) { (void)file; (void)arg; u22_exit(0); }
int u22_execv(const char *path, char *const argv[]);
int u22_execv(const char *path, char *const argv[]) { (void)path; (void)argv; u22_exit(0); }
int u22_execve(const char *path, char *const argv[], char *const envp[]);
int u22_execve(const char *path, char *const argv[], char *const envp[]) { (void)path; (void)argv; (void)envp; u22_exit(0); }

int u22_system(const char *cmd);
int u22_system(const char *cmd) { (void)cmd; u22_n_system++; return 0; }

static int keep_fds[64];
static int n_keep_fds;

/* qrexec policy socket (policy.EvalSimple): answer allow/deny as dom0's daemon would */
int u22_connect(int fd, const struct sockaddr *addr, socklen_t len);
int u22_connect(int fd, const struct sockaddr *addr, socklen_t len)
{
    if (addr && addr->sa_family == AF_UNIX) {
        int sp[2];
        const char *resp = u22_policy_allow ? "result=allow\n" : "result=deny\n";
        if (socketpair(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0, sp))
            return -1;
        if (write(sp[1], resp, strlen(resp)) < 0) { }
        shutdown(sp[1], SHUT_WR);
        dup2(sp[0], fd);
        close(sp[0]);
        if (n_keep_fds < 64)
            keep_fds[n_keep_fds++] = sp[1];
        else
            close(sp[1]);
        return 0;
    }
    return connect(fd, addr, len);
}

/* struct ioctl_gntdev_map_grant_ref starts with { uint32_t count; uint32_t pad; uint64_t index; } */
int u22_ioctl(int fd, unsigned long req, ...);
int u22_ioctl(int fd, unsigned long req, ...)
{
    va_list ap;
    va_start(ap, req);
    void *arg = va_arg(ap, void *);
    va_end(ap);
    if (_IOC_TYPE(req) == 'G' && _IOC_NR(req) == 0) {
        uint64_t index = 0;
        memcpy((char *)arg + 8, &index, sizeof index);
        return 0;
    }
    return ioctl(fd, req, arg);
}


/* The gui-agent talks to the Xorg qubes driver over /var/run/xf86-qubes-socket: it writes a
 * struct xdriver_cmd { uint32_t type, arg1, arg2; } and reads one status byte ('0' = ok);
 * for 'W' it then reads a size_t length and a window-dump body (msg_window_dump_hdr and
 * grant refs).  There is no Xorg driver here, so the replies are produced in-process. */
int u22_xdrv_fd = -1;
unsigned long u22_n_xdrv;
static uint8_t xq[1 << 12];
static size_t xq_len, xq_pos;

static void xq_put(const void *p, size_t n)
{
    if (xq_len + n <= sizeof xq) {
        memcpy(xq + xq_len, p, n);
        xq_len += n;
    }
}

ssize_t u22_write(int fd, const void *buf, size_t n);
ssize_t u22_write(int fd, const void *buf, size_t n)
{
    if (fd < 0 || fd != u22_xdrv_fd)
        return write(fd, buf, n);
    if (n == 12) {
        uint32_t type;
        memcpy(&type, buf, 4);
        u22_n_xdrv++;
        xq_put("0", 1);
        if (type == 'W') {
            const uint32_t dump[7] = { 0, 64, 48, 24, 11, 12, 13 };
            size_t len = sizeof dump;
            xq_put(&len, sizeof len);
            xq_put(dump, sizeof dump);
        }
    }
    return (ssize_t)n;
}

ssize_t u22_read(int fd, void *buf, size_t n);
ssize_t u22_read(int fd, void *buf, size_t n)
{
    if (fd < 0 || fd != u22_xdrv_fd)
        return read(fd, buf, n);
    size_t a = xq_len - xq_pos;
    if (n > a) n = a;
    memcpy(buf, xq + xq_pos, n);
    xq_pos += n;
    if (xq_pos == xq_len)
        xq_pos = xq_len = 0;
    return (ssize_t)n;
}

int u22_accept(int fd, struct sockaddr *addr, socklen_t *len);
int u22_accept(int fd, struct sockaddr *addr, socklen_t *len)
{
    (void)fd; (void)addr; (void)len;
    if (u22_xdrv_fd < 0)
        u22_xdrv_fd = eventfd(0, EFD_CLOEXEC);
    return u22_xdrv_fd;
}

static uint64_t fake_ms;
static uint32_t fake_rng;

ssize_t u22_getrandom(void *buf, size_t len, unsigned flags);
ssize_t u22_getrandom(void *buf, size_t len, unsigned flags)
{
    (void)flags;
    uint8_t *b = buf;
    for (size_t i = 0; i < len; i++) {
        fake_rng ^= fake_rng << 13; fake_rng ^= fake_rng >> 17; fake_rng ^= fake_rng << 5;
        b[i] = (uint8_t)fake_rng;
    }
    return (ssize_t)len;
}

int u22_clock_gettime(clockid_t clk, struct timespec *ts);
int u22_clock_gettime(clockid_t clk, struct timespec *ts)
{
    (void)clk;
    ts->tv_sec = (time_t)(fake_ms / 1000);
    ts->tv_nsec = (long)(fake_ms % 1000) * 1000000L;
    return 0;
}

void u22_time_advance(unsigned ms) { fake_ms += ms; }


struct trk_ent { void *p; void *site; size_t sz; };
#define TRK_CAP 8192u
#define TOMB ((void *)1)
static struct trk_ent trk[TRK_CAP];
static unsigned trk_used;

static unsigned trk_hash(void *p)
{
    return (unsigned)(((uintptr_t)p >> 4) * 2654435761u) & (TRK_CAP - 1);
}

static void trk_add(void *p, size_t sz, void *site)
{
    if (!p || !u22_in_target || trk_used >= TRK_CAP / 4 * 3)
        return;
    unsigned i = trk_hash(p);
    while (trk[i].p && trk[i].p != TOMB)
        i = (i + 1) & (TRK_CAP - 1);
    if (!trk[i].p)
        trk_used++;
    trk[i].p = p; trk[i].site = site; trk[i].sz = sz;
}

static int trk_del(void *p)
{
    if (!p || !trk_used)
        return 0;
    unsigned i = trk_hash(p);
    while (trk[i].p) {
        if (trk[i].p == p) { trk[i].p = TOMB; return 1; }
        i = (i + 1) & (TRK_CAP - 1);
    }
    return 0;
}

void *u22_malloc(size_t n);
void *u22_malloc(size_t n) { void *p = malloc(n); trk_add(p, n, __builtin_return_address(0)); return p; }
void *u22_calloc(size_t a, size_t b);
void *u22_calloc(size_t a, size_t b) { void *p = calloc(a, b); trk_add(p, a * b, __builtin_return_address(0)); return p; }
void *u22_realloc(void *p, size_t n);
void *u22_realloc(void *p, size_t n)
{
    int was = trk_del(p);
    void *q = realloc(p, n);
    if (!q && n) {
        if (was) trk_add(p, 0, __builtin_return_address(0));
        return NULL;
    }
    trk_add(q, n, __builtin_return_address(0));
    return q;
}
void u22_free(void *p);
void u22_free(void *p) { trk_del(p); free(p); }
char *u22_strdup(const char *s);
char *u22_strdup(const char *s) { char *p = strdup(s); trk_add(p, p ? strlen(p) + 1 : 0, __builtin_return_address(0)); return p; }

static void trk_sweep(int normal_end)
{
    if (!trk_used)
        return;
    for (unsigned i = 0; i < TRK_CAP; i++) {
        if (trk[i].p && trk[i].p != TOMB) {
            if (normal_end) {
                u22_n_leak_normal++;
                if (leak_log && u22_n_leak_normal <= 2000)
                    fprintf(leak_log, "leak size=%zu site=%p\n", trk[i].sz, trk[i].site);
            }
            free(trk[i].p);
        }
    }
    memset(trk, 0, sizeof trk);
    trk_used = 0;
}


static struct { Display *d; Pixmap p; } pm[256];

static void pm_add(Display *d, Pixmap p)
{
    for (int i = 0; i < 256; i++)
        if (!pm[i].p) { pm[i].d = d; pm[i].p = p; return; }
}

Pixmap u22_XCreatePixmap(Display *d, Drawable dr, unsigned w, unsigned h, unsigned depth);
Pixmap u22_XCreatePixmap(Display *d, Drawable dr, unsigned w, unsigned h, unsigned depth)
{
    /* trayicon.c copies the whole window image of a docked window into a pixmap of the same
     * size on every update (known: the earlier GUI daemon audit-02, proof "trayicon-bounded-pixmap").  Above
     * 4 megapixels one such input takes seconds, so the fuzzer stops the input here. */
    if (u22_in_target && !u22_faithful && (uint64_t)w * h > (4u << 20)) {
        u22_n_cut++;
        siglongjmp(u22_top, 4);
    }
    Pixmap p = XCreatePixmap(d, dr, w, h, depth);
    if (u22_in_target) pm_add(d, p);
    return p;
}
Pixmap u22_XCreateBitmapFromData(Display *d, Drawable dr, const char *data, unsigned w, unsigned h);
Pixmap u22_XCreateBitmapFromData(Display *d, Drawable dr, const char *data, unsigned w, unsigned h)
{
    Pixmap p = XCreateBitmapFromData(d, dr, data, w, h);
    if (u22_in_target) pm_add(d, p);
    return p;
}
int u22_XFreePixmap(Display *d, Pixmap p);
int u22_XFreePixmap(Display *d, Pixmap p)
{
    for (int i = 0; i < 256; i++)
        if (pm[i].p == p && pm[i].d == d) { pm[i].p = 0; break; }
    return XFreePixmap(d, p);
}

static void pm_sweep(void)
{
    for (int i = 0; i < 256; i++)
        if (pm[i].p) { XFreePixmap(pm[i].d, pm[i].p); pm[i].p = 0; }
}


gboolean u22_notify_init(const char *app);
gboolean u22_notify_init(const char *app) { (void)app; u22_n_notify++; return TRUE; }
void u22_notify_uninit(void);
void u22_notify_uninit(void) { }
void *u22_notify_notification_new(const char *s, const char *b, const char *i);
void *u22_notify_notification_new(const char *s, const char *b, const char *i)
{
    (void)s; (void)b; (void)i;
    return g_object_new(G_TYPE_OBJECT, NULL);
}
void u22_notify_notification_set_timeout(void *n, gint t);
void u22_notify_notification_set_timeout(void *n, gint t) { (void)n; (void)t; }
gboolean u22_notify_notification_show(void *n, GError **e);
gboolean u22_notify_notification_show(void *n, GError **e) { (void)n; (void)e; return TRUE; }


struct libvchan { int unused; };
static struct libvchan fake_vc;
static int vc_fd = -1;
static const uint8_t *vin;
static size_t vin_len, vin_pos, vin_soft;
static const size_t *vin_rec_end;
static int vin_n_rec;
static int agent_stalled;

/* bytes the peer sends in reaction to something it received (computed while the input runs);
 * they are delivered before the rest of the recorded stream */
static uint8_t inj[4096];
static size_t inj_len, inj_pos;

void u22_vin_inject(const void *p, size_t n)
{
    if (inj_pos == inj_len)
        inj_pos = inj_len = 0;
    if (inj_len + n <= sizeof inj) {
        memcpy(inj + inj_len, p, n);
        inj_len += n;
    }
}

void *u22_fake_vchan(void) { return &fake_vc; }

void u22_vin_limit_record(int k)
{
    if (k >= 0 && k < vin_n_rec && vin_rec_end[k] > vin_soft)
        vin_soft = vin_rec_end[k];
}

void u22_vin_limit_all(void) { vin_soft = vin_len; }

void u22_agent_stall(int on) { agent_stalled = on; }

libvchan_t *libvchan_client_init(int domain, int port) { (void)domain; (void)port; return &fake_vc; }
libvchan_t *libvchan_server_init(int domain, int port, size_t rmin, size_t wmin)
{
    (void)domain; (void)port; (void)rmin; (void)wmin;
    return &fake_vc;
}
void libvchan_close(libvchan_t *c) { (void)c; }

EVTCHN libvchan_fd_for_select(libvchan_t *c)
{
    (void)c;
    if (vc_fd < 0)
        vc_fd = eventfd(1, EFD_CLOEXEC);
    return vc_fd;
}

int libvchan_is_open(libvchan_t *c)
{
    (void)c;
    return (inj_pos < inj_len || vin_pos < vin_soft || vin_soft < vin_len) ? VCHAN_CONNECTED : VCHAN_DISCONNECTED;
}

/* the reader is blocked: the next chunk the peer sent arrives */
int libvchan_wait(libvchan_t *c)
{
    (void)c;
    if (vin_pos < vin_soft)
        return 0;
    for (int k = 0; k < vin_n_rec; k++)
        if (vin_rec_end[k] > vin_soft) { vin_soft = vin_rec_end[k]; return 0; }
    vin_soft = vin_len;
    return 0;
}

int libvchan_data_ready(libvchan_t *c)
{
    (void)c;
    u22_check_fatal();
    size_t a = (vin_soft > vin_pos ? vin_soft - vin_pos : 0) + (inj_len - inj_pos);
    return a > 0x7fffffff ? 0x7fffffff : (int)a;
}

int libvchan_read(libvchan_t *c, void *data, size_t size)
{
    u22_check_fatal();
    if (inj_pos < inj_len) {
        size_t n = inj_len - inj_pos;
        if (n > size) n = size;
        memcpy(data, inj + inj_pos, n);
        inj_pos += n;
        return (int)n;
    }
    if (vin_pos >= vin_soft)
        libvchan_wait(c);
    size_t a = vin_soft > vin_pos ? vin_soft - vin_pos : 0;
    if (size > a) size = a;
    memcpy(data, vin + vin_pos, size);
    vin_pos += size;
    return (int)size;
}

int libvchan_recv(libvchan_t *c, void *data, size_t size)
{
    size_t a = vin_soft > vin_pos ? vin_soft - vin_pos : 0;
    if (a < size) return -1;
    return libvchan_read(c, data, size);
}

int libvchan_buffer_space(libvchan_t *c)
{
    (void)c;
    return agent_stalled ? 0 : (1 << 20);
}

/* ---- scan of everything the code under test sends to its peer ----
 * The build uses -ftrivial-auto-var-init=pattern (uninitialised stack bytes are 0xAA) and
 * ASan fills fresh heap memory with 0xBE.  Four such bytes in a row inside an outgoing
 * message mean the peer receives memory the code never initialised. */
static uint8_t ob[1 << 16];
static size_t ob_len, ob_want, ob_body_total;
static unsigned out_prefix;
static int out_phase;
static struct msg_hdr out_hdr;

void u22_out_begin(unsigned prefix_len)
{
    out_prefix = prefix_len;
    out_phase = prefix_len ? 0 : 1;
    ob_len = 0;
    ob_want = prefix_len ? prefix_len : sizeof(struct msg_hdr);
}

static void out_pattern(const char *what, const uint8_t *b, size_t n, size_t skip_from, size_t skip_to)
{
    size_t run = 0;
    for (size_t i = 0; i < n; i++) {
        if (i >= skip_from && i < skip_to) { run = 0; continue; }
        if ((b[i] == 0xAA || b[i] == 0xBE) && (run == 0 || b[i] == b[i - 1]))
            run++;
        else
            run = (b[i] == 0xAA || b[i] == 0xBE) ? 1 : 0;
        if (run >= 4) {
            u22_diag("U22-UNINIT-OUT: %s type=%u window=0x%x len=%u: 4 bytes of 0x%02x ending at offset %zu\n",
                     what, out_hdr.type, out_hdr.window, out_hdr.untrusted_len, b[i], i);
            abort();
        }
    }
}

static void out_feed(const uint8_t *d, size_t n)
{
    u22_n_out_bytes += n;
    if (ob_want == (size_t)-1)
        return;
    while (n) {
        size_t take = ob_want - ob_len;
        if (take > n) take = n;
        if (out_phase == 2) {
            /* body: keep at most sizeof ob for the scan, count the rest */
            size_t room = sizeof ob - (ob_len < sizeof ob ? ob_len : sizeof ob);
            size_t cp = take < room ? take : room;
            if (cp) memcpy(ob + ob_len, d, cp);
        } else {
            memcpy(ob + ob_len, d, take);
        }
        ob_len += take; d += take; n -= take;
        if (ob_len < ob_want)
            return;
        if (out_phase == 0) {
            memset(&out_hdr, 0, sizeof out_hdr);
            out_pattern("handshake", ob, ob_len, 0, 0);
            out_phase = 1; ob_len = 0; ob_want = sizeof(struct msg_hdr);
        } else if (out_phase == 1) {
            memcpy(&out_hdr, ob, sizeof out_hdr);
            out_pattern("header", ob, sizeof out_hdr, 4, 8);
            ob_body_total = out_hdr.untrusted_len;
            if (ob_body_total) {
                out_phase = 2; ob_len = 0; ob_want = ob_body_total;
                continue;
            }
            u22_n_out_msgs++;
            if (trace_out) u22_diag("U22-OUT type=%u window=0x%x len=0\n", out_hdr.type, out_hdr.window);
            if (u22_out_hook) { size_t a = 0, b = 0; u22_out_hook(out_hdr.type, out_hdr.window, 0, ob, &a, &b); }
            ob_len = 0; ob_want = sizeof(struct msg_hdr);
        } else {
            size_t have = ob_body_total < sizeof ob ? ob_body_total : sizeof ob;
            size_t a = 0, b = 0;
            int skip = 0;
            u22_n_out_msgs++;
            if (trace_out) {
                u22_diag("U22-OUT type=%u window=0x%x len=%u body=", out_hdr.type, out_hdr.window, out_hdr.untrusted_len);
                for (size_t t = 0; t < have && t < 32; t++) u22_diag("%02x", ob[t]);
                u22_diag("\n");
            }
            if (u22_out_hook)
                skip = u22_out_hook(out_hdr.type, out_hdr.window, out_hdr.untrusted_len, ob, &a, &b);
            if (!skip)
                out_pattern("body", ob, have, a, b);
            out_phase = 1; ob_len = 0; ob_want = sizeof(struct msg_hdr);
        }
    }
}

int libvchan_write(libvchan_t *c, const void *data, size_t size)
{
    (void)c;
    u22_check_fatal();
    if (agent_stalled)
        return 0;
    out_feed(data, size);
    return (int)size;
}

int libvchan_send(libvchan_t *c, const void *data, size_t size) { return libvchan_write(c, data, size); }

void u22_at_eof(void)
{
    /* the peer closed the vchan: the daemon re-executes itself, the agent exits */
    u22_exit(0);
}


void u22_rt_init(void)
{
    const char *s;
    diag_fd = dup(2);
    u22_faithful = getenv("U22_FAITHFUL") != NULL;
    if ((s = getenv("U22_CHILD_EXIT")))
        child_exit_code = atoi(s);
    if ((s = getenv("U22_POLICY")) && !strcmp(s, "deny"))
        u22_policy_allow = 0;
    suppress_list = getenv("U22_SUPPRESS");
    trace_out = getenv("U22_TRACE") != NULL;
    if ((s = getenv("U22_LEAK_LOG")))
        leak_log = fopen(s, "a");
}

void u22_input_begin(const uint8_t *stream, size_t len, const size_t *rec_end, int n_rec)
{
    vin = stream; vin_len = len; vin_pos = 0; vin_soft = 0;
    vin_rec_end = rec_end; vin_n_rec = n_rec;
    agent_stalled = 0;
    fake_ms = 1000000;
    fake_rng = 0x2545F491u;
    u22_x_fatal_pending = 0;
    u22_in_xerr = 0;
    xq_len = xq_pos = 0;
    inj_len = inj_pos = 0;
    out_phase = 0; ob_len = 0; out_prefix = 0; ob_want = (size_t)-1;
}

void u22_input_end(int normal_end)
{
    u22_x_fatal_pending = 0;
    trk_sweep(normal_end);
    pm_sweep();
    while (n_keep_fds)
        close(keep_fds[--n_keep_fds]);
    if (leak_log)
        fflush(leak_log);
}
