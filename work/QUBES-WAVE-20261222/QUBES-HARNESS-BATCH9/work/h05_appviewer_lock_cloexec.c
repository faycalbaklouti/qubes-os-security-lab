#include <errno.h>
#include <fcntl.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <unistd.h>

#define main qubes_guid_orig_main
#include "xside.c"
#undef main

libvchan_t *libvchan_server_init(int d, int p, size_t r, size_t w) { (void)d;(void)p;(void)r;(void)w; return NULL; }
libvchan_t *libvchan_client_init(int d, int p) { (void)d;(void)p; return NULL; }
libvchan_t *libvchan_client_init_async(int d, int p, int *w) { (void)d;(void)p;(void)w; return NULL; }
int libvchan_client_init_async_finish(libvchan_t *c, bool b) { (void)c;(void)b; return -1; }
int libvchan_recv(libvchan_t *c, void *d, size_t s) { (void)c;(void)d;(void)s; return -1; }
int libvchan_send(libvchan_t *c, const void *d, size_t s) { (void)c;(void)d;(void)s; return -1; }
int libvchan_read(libvchan_t *c, void *d, size_t s) { (void)c;(void)d;(void)s; return -1; }
int libvchan_write(libvchan_t *c, const void *d, size_t s) { (void)c;(void)d;(void)s; return -1; }
int libvchan_wait(libvchan_t *c) { (void)c; return -1; }
void libvchan_close(libvchan_t *c) { (void)c; }
int libvchan_fd_for_select(libvchan_t *c) { (void)c; return -1; }
int libvchan_is_open(libvchan_t *c) { (void)c; return 0; }
int libvchan_data_ready(libvchan_t *c) { (void)c; return 0; }
int libvchan_buffer_space(libvchan_t *c) { (void)c; return 0; }

int __real_open(const char *pathname, int flags, ...);
int __real_openat(int dirfd, const char *pathname, int flags, ...);

static int g_observed_lock_open_flags = -1;

int __wrap_open(const char *pathname, int flags, ...) {
    mode_t mode = 0;
    bool has_mode = (flags & O_CREAT) != 0;
    if (has_mode) {
        va_list ap;
        va_start(ap, flags);
        mode = (mode_t)va_arg(ap, int);
        va_end(ap);
    }
    const char *target = pathname;
    if (pathname && strcmp(pathname, "/run/qubes/appviewer.lock") == 0) {
        g_observed_lock_open_flags = flags;
        const char *redir = getenv("H05_LOCK_PATH");
        if (redir) target = redir;
    } else if (pathname && strcmp(pathname, "/dev/xen") == 0) {
        const char *redir = getenv("H05_DEV_XEN");
        if (redir) target = redir;
    } else if (pathname && strcmp(pathname, QUBES_CLIPBOARD_FILENAME) == 0) {
        const char *redir = getenv("H05_CLIP_PATH");
        if (redir) target = redir;
    }
    if (has_mode) {
        return __real_open(target, flags, mode);
    }
    return __real_open(target, flags);
}

int __wrap_openat(int dirfd, const char *pathname, int flags, ...) {
    mode_t mode = 0;
    bool has_mode = (flags & O_CREAT) != 0;
    if (has_mode) {
        va_list ap;
        va_start(ap, flags);
        mode = (mode_t)va_arg(ap, int);
        va_end(ap);
    }
    if (has_mode) {
        return __real_openat(dirfd, pathname, flags, mode);
    }
    return __real_openat(dirfd, pathname, flags);
}

int __wrap_execl(const char *path, const char *arg0, ...) {
    char *argv_buf[32];
    int n = 0;
    argv_buf[n++] = (char *)arg0;
    va_list ap;
    va_start(ap, arg0);
    while (n < 31) {
        char *a = va_arg(ap, char *);
        argv_buf[n++] = a;
        if (!a) break;
    }
    va_end(ap);
    argv_buf[31] = NULL;

    const char *real_path = path;
    if (path && strcmp(path, QREXEC_CLIENT_PATH) == 0) {
        const char *redir = getenv("H05_QREXEC_CLIENT");
        if (redir) real_path = redir;
    }
    return execv(real_path, argv_buf);
}

int main(int argc, char **argv) {
    bool force_cloexec = (argc >= 2 && strcmp(argv[1], "--set-cloexec") == 0);

    Ghandles g;
    memset(&g, 0, sizeof(g));
    snprintf(g.vmname, sizeof(g.vmname), "hvm-attacker");
    g.domid = 12;
    g.target_domid = 11;
    g.in_dom0 = 1;
    g.clipboard_buffer_size = 65536;
    g.window_background_color_pre_parse = "black";
    g.cmdline_color = "red";
    g.trayicon_mode = TRAY_BORDER;

    mkghandles(&g);

    int fd_flags = fcntl(g.inter_appviewer_lock_fd, F_GETFD);
    printf("GUID_PID=%d LOCK_FD=%d OPEN_FLAGS=0x%x OPEN_HAS_O_CLOEXEC=%d F_GETFD_HAS_FD_CLOEXEC=%d QREXEC_CLIPBOARD=%d\n",
           (int)getpid(),
           g.inter_appviewer_lock_fd,
           g_observed_lock_open_flags,
           (g_observed_lock_open_flags >= 0 && (g_observed_lock_open_flags & O_CLOEXEC)) ? 1 : 0,
           (fd_flags >= 0 && (fd_flags & FD_CLOEXEC)) ? 1 : 0,
           g.qrexec_clipboard);
    fflush(stdout);

    if (force_cloexec) {
        if (fcntl(g.inter_appviewer_lock_fd, F_SETFD, FD_CLOEXEC) != 0) abort();
    }

    fetch_qubes_clipboard_using_qrexec(&g);
    return 0;
}
