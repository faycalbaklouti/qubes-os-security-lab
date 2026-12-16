/*
 * qrexec-fuzz mock layer shared by the qrexec harnesses.  Built without
 * mock-fuzz.h, so it can reach libc where needed.  Local file descriptors
 * (H2) are emulated: reading, writing, polling or closing an fd that was
 * already closed is reported as a bug (use-after-close / double close).
 */
#include <assert.h>
#include <stdarg.h>
#include "fuzz.h"

#define MAX_FILES 16
#define U21_POLL_LIMIT 2000000UL

static fuzz_file_t files[MAX_FILES];

jmp_buf u21_exit_jmp;
bool u21_exit_armed;
int u21_exit_status;
int u21_vchan_mode;
bool u21_vchan_open = true;
volatile sig_atomic_t *u21_sigchld, *u21_sigusr1;
pid_t u21_local_pid;
bool u21_local_alive;
int u21_fork_result = 1;
int u21_socket_mode;
const char *u21_policy_response = "result=deny\n";
char u21_req_buf[1 << 17];
size_t u21_req_len;
void (*u21_policy_req_hook)(void);
unsigned long u21_poll_calls;
bool u21_is_service;
unsigned long u21_k1_hits;
bool u21_close_hits_fuzz_files = true;

static bool policy_req_checked;

void _Noreturn u21_fail(const char *msg)
{
    fprintf(stderr, "U21 ORACLE FAILURE: %s\n", msg);
    abort();
}

static const uint8_t *dec_p;
static size_t dec_n;

void u21_dec_init(const uint8_t *p, size_t n) { dec_p = p; dec_n = n; }
size_t u21_dec_left(void) { return dec_n; }

uint8_t u21_dec_u8(uint8_t dflt)
{
    if (!dec_n)
        return dflt;
    dec_n--;
    return *dec_p++;
}

uint16_t u21_dec_u16(uint16_t dflt)
{
    if (dec_n < 2) {
        dec_n = 0;
        return dflt;
    }
    uint16_t v = (uint16_t)(dec_p[0] | (dec_p[1] << 8));
    dec_p += 2;
    dec_n -= 2;
    return v;
}

uint32_t u21_dec_u32(uint32_t dflt)
{
    if (dec_n < 4) {
        dec_n = 0;
        return dflt;
    }
    uint32_t v;
    memcpy(&v, dec_p, 4);
    dec_p += 4;
    dec_n -= 4;
    return v;
}

struct lfd {
    int fd;
    bool used, open, is_socket, shut_rd, shut_wr;
    int flags;
    const uint8_t *data;
    size_t len;
};

#define NLFD 6
static struct lfd lfds[NLFD];

static struct lfd *lfd_find(int fd)
{
    for (int i = 0; i < NLFD; i++)
        if (lfds[i].used && lfds[i].fd == fd)
            return &lfds[i];
    return NULL;
}

void u21_lfd_reset(void) { memset(lfds, 0, sizeof(lfds)); }

void u21_lfd_add(int fd, bool is_socket, const uint8_t *data, size_t len)
{
    for (int i = 0; i < NLFD; i++) {
        if (!lfds[i].used) {
            lfds[i] = (struct lfd){
                .fd = fd, .used = true, .open = true, .is_socket = is_socket,
                .data = data, .len = len,
            };
            return;
        }
    }
    u21_fail("harness bug: too many local fds");
}

fuzz_file_t *fuzz_file_create(int fd, const void *input_data, size_t input_size)
{
    if (fd < 0 || fd >= MAX_FILES)
        u21_fail("harness bug: fuzz_file_create fd out of range");
    fuzz_file_t *file = &files[fd];
    if (file->allocated)
        u21_fail("harness bug: fuzz file already allocated");
    file->allocated = true;
    file->fd = fd;
    file->open_read = true;
    file->open_write = true;
    file->input_data = input_data;
    file->input_size = input_size;
    return file;
}

void fuzz_file_destroy(fuzz_file_t *file) { file->allocated = false; }

static void file_read(fuzz_file_t *file, void *buf, size_t count)
{
    assert(count <= file->input_size);
    memcpy(buf, file->input_data, count);
    file->input_data = (const uint8_t *)file->input_data + count;
    file->input_size -= count;
}

static volatile uint8_t sink[256];

static void touch(const void *buf, size_t count)
{
    const uint8_t *b = buf;
    for (size_t i = 0; i < count; i += sizeof(sink)) {
        size_t n = count - i < sizeof(sink) ? count - i : sizeof(sink);
        memcpy((void *)sink, b + i, n);
    }
}

void u21_policy_close(void)
{
    if (files[U21_POLICY_FD].allocated)
        files[U21_POLICY_FD].allocated = false;
    policy_req_checked = false;
}

int fuzz_libvchan_send(fuzz_file_t *file, const void *data, size_t size)
{
    if (!file->allocated)
        u21_fail("libvchan_send on an unallocated vchan");
    touch(data, size);
    if (u21_vchan_mode == 1 && (!u21_vchan_open || u21_dec_u8(0xff) == 0))
        return -1;
    return (int)size;
}

int fuzz_libvchan_write(fuzz_file_t *file, const void *data, size_t size)
{
    return fuzz_libvchan_send(file, data, size);
}

int fuzz_libvchan_read(fuzz_file_t *file, void *data, size_t size)
{
    if (!file->allocated || !file->open_read)
        u21_fail("libvchan_read from a closed vchan");
    if (size == 0)
        return 0;
    if (file->input_size == 0)
        return -1;
    if (size > file->input_size)
        size = file->input_size;
    file_read(file, data, size);
    return (int)size;
}

int fuzz_libvchan_recv(fuzz_file_t *file, void *data, size_t size)
{
    if (u21_vchan_mode == 0)
        return fuzz_libvchan_read(file, data, size);
    if (!file->allocated || !file->open_read)
        u21_fail("libvchan_recv from a closed vchan");
    if (size == 0)
        return 0;
    if (size > file->input_size) {
        file->input_size = 0;
        return -1;
    }
    file_read(file, data, size);
    return (int)size;
}

int fuzz_libvchan_wait(fuzz_file_t *file)
{
    (void)file;
    if (u21_vchan_mode == 1 && u21_dec_u8(0xff) == 1)
        return -1;
    return 0;
}

void fuzz_libvchan_close(fuzz_file_t *file)
{
    file->open_read = false;
    file->open_write = false;
}

int fuzz_libvchan_fd_for_select(fuzz_file_t *file) { return file->fd; }

int fuzz_libvchan_is_open(fuzz_file_t *file)
{
    if (!(file->open_read && file->open_write))
        return 0;
    if (u21_vchan_mode == 1) {
        if (!u21_vchan_open)
            return 0;
        uint8_t d = u21_dec_u8(0xff);
        if (d < 8 || (d == 0xff && file->input_size == 0)) {
            u21_vchan_open = false;
            return 0;
        }
    }
    return 1;
}

int fuzz_libvchan_data_ready(fuzz_file_t *file)
{
    if (u21_vchan_mode == 1) {
        if (file->input_size == 0)
            return 0;
        uint8_t d = u21_dec_u8(0xff);
        if (d < 32 && u21_vchan_open)
            return 0;
        return file->input_size > 65536 ? 65536 : (int)file->input_size;
    }
    return (int)file->input_size;
}

int fuzz_libvchan_buffer_space(fuzz_file_t *file)
{
    (void)file;
    if (u21_vchan_mode == 1) {
        uint8_t d = u21_dec_u8(0xff);
        return d == 0xff ? 65536 : d * 257;
    }
    return 1024;
}

fuzz_file_t *fuzz_libvchan_client_init(int domain, int port)
{
    (void)domain; (void)port;
    u21_fail("harness bug: libvchan_client_init reached");
}

fuzz_file_t *fuzz_libvchan_client_init_async(int domain, int port, int *fd)
{
    (void)domain; (void)port; (void)fd;
    u21_fail("harness bug: libvchan_client_init_async reached");
}

int fuzz_libvchan_client_init_async_finish(fuzz_file_t *file, bool blocking)
{
    (void)file; (void)blocking;
    u21_fail("harness bug: libvchan_client_init_async_finish reached");
}

struct fuzz_file *libvchan_server_init(int domain, int port, size_t read_min, size_t write_min)
{
    (void)domain; (void)port; (void)read_min; (void)write_min;
    u21_fail("harness bug: libvchan_server_init reached");
}

ssize_t fuzz_read(int fd, void *buf, size_t count)
{
    struct lfd *l = lfd_find(fd);
    if (l) {
        if (!l->open)
            u21_fail("read() on a local fd that was already closed");
        if (count == 0 || l->shut_rd)
            return 0;
        uint8_t d = u21_dec_u8(0xff);
        if (d != 0xff && d < 16) {
            errno = EAGAIN;
            return -1;
        }
        if (d != 0xff && d < 20) {
            errno = ECONNRESET;
            return -1;
        }
        size_t n = l->len < count ? l->len : count;
        if (d != 0xff) {
            size_t lim = (size_t)(d - 20) * 300 + 1;
            if (n > lim)
                n = lim;
        }
        memcpy(buf, l->data, n);
        l->data += n;
        l->len -= n;
        return (ssize_t)n;
    }
    if (fd >= 0 && fd < MAX_FILES && files[fd].allocated) {
        if (!files[fd].open_read)
            u21_fail("read() on a closed fuzz file");
        if (fd == U21_POLICY_FD && !policy_req_checked) {
            policy_req_checked = true;
            if (u21_policy_req_hook)
                u21_policy_req_hook();
        }
        if (count == 0 || files[fd].input_size == 0)
            return 0;
        if (count > files[fd].input_size)
            count = files[fd].input_size;
        file_read(&files[fd], buf, count);
        return (ssize_t)count;
    }
    errno = EBADF;
    return -1;
}

ssize_t fuzz_write(int fd, const void *buf, size_t count)
{
    struct lfd *l = lfd_find(fd);
    if (l) {
        if (!l->open)
            u21_fail("write() on a local fd that was already closed");
        if (count == 0)
            return 0;
        if (l->shut_wr) {
            errno = EPIPE;
            return -1;
        }
        uint8_t d = u21_dec_u8(0xff);
        size_t n = count;
        if (d != 0xff) {
            if (d < 32) {
                errno = EAGAIN;
                return -1;
            }
            if (d < 36) {
                errno = EPIPE;
                return -1;
            }
            size_t lim = (size_t)(d - 36) * 300 + 1;
            if (n > lim)
                n = lim;
        }
        touch(buf, n);
        return (ssize_t)n;
    }
    if (fd >= 0 && fd < MAX_FILES && files[fd].allocated) {
        if (!files[fd].open_write)
            u21_fail("write() on a closed fuzz file");
        touch(buf, count);
        return (ssize_t)count;
    }
    if (fd == 1 || fd == 2) {
        touch(buf, count);
        return (ssize_t)count;
    }
    errno = EBADF;
    return -1;
}

int fuzz_close(int fd)
{
    struct lfd *l = lfd_find(fd);
    if (l) {
        if (!l->open)
            u21_fail("close() on a local fd that was already closed (double close)");
        l->open = false;
        return 0;
    }
    if (u21_close_hits_fuzz_files && fd >= 0 && fd < MAX_FILES && files[fd].allocated) {
        files[fd].open_read = false;
        files[fd].open_write = false;
    }
    return 0;
}

int fuzz_shutdown(int fd, int how)
{
    struct lfd *l = lfd_find(fd);
    if (!l) {
        errno = EBADF;
        return -1;
    }
    if (!l->open)
        u21_fail("shutdown() on a local fd that was already closed");
    if (!l->is_socket) {
        errno = ENOTSOCK;
        return -1;
    }
    if (how == SHUT_WR || how == SHUT_RDWR)
        l->shut_wr = true;
    if (how == SHUT_RD || how == SHUT_RDWR)
        l->shut_rd = true;
    return 0;
}

int fuzz_fcntl(int fd, int cmd, ...)
{
    va_list ap;
    va_start(ap, cmd);
    int arg = va_arg(ap, int);
    va_end(ap);
    struct lfd *l = lfd_find(fd);
    if (l) {
        if (!l->open) {
            errno = EBADF;
            return -1;
        }
        if (cmd == F_GETFL)
            return l->flags;
        if (cmd == F_SETFL)
            l->flags = arg;
        return 0;
    }
    return 0;
}

static void trace_ppoll(struct pollfd *fds, nfds_t nfds, const struct timespec *tmo)
{
    static int enabled = -1;
    if (enabled < 0)
        enabled = getenv("U21_TRACE") != NULL;
    if (!enabled || (u21_poll_calls > 40 && u21_poll_calls % 500000))
        return;
    fprintf(stderr, "ppoll#%lu tmo=%lds vchan_left=%zu open=%d dec_left=%zu fds:",
            u21_poll_calls, tmo ? (long)tmo->tv_sec : -1L, files[3].input_size,
            u21_vchan_open, dec_n);
    for (nfds_t i = 0; i < nfds; i++)
        fprintf(stderr, " [%d ev=%#x]", fds[i].fd, fds[i].events);
    fputc('\n', stderr);
}

int fuzz_ppoll(struct pollfd *fds, nfds_t nfds, const struct timespec *tmo,
               const sigset_t *sigmask)
{
    (void)sigmask;
    if (++u21_poll_calls > U21_POLL_LIMIT)
        u21_fail("ppoll() called more than 2M times for one input: livelock");
    trace_ppoll(fds, nfds, tmo);
    if (u21_vchan_mode == 1 && dec_n == 0) {
        if (u21_local_alive && u21_sigchld)
            *u21_sigchld = 1;
        bool only_vchan = true;
        for (nfds_t i = 0; i < nfds; i++)
            if (fds[i].fd >= 0 && fds[i].fd != 3)
                only_vchan = false;
        if (only_vchan && !u21_is_service && !u21_vchan_open && !u21_local_alive &&
            files[3].input_size == 0) {
            u21_k1_hits++;
            fuzz_exit(-1000);
        }
    }
    int ready = 0;
    for (nfds_t i = 0; i < nfds; i++) {
        fds[i].revents = 0;
        if (fds[i].fd < 0)
            continue;
        struct lfd *l = lfd_find(fds[i].fd);
        if (l) {
            if (!l->open)
                u21_fail("ppoll() on a local fd that was already closed");
            uint8_t d = u21_dec_u8(0xff);
            if (d == 0xff) {
                fds[i].revents = fds[i].events & (POLLIN | POLLOUT);
            } else {
                if ((d & 1) && (fds[i].events & POLLIN))
                    fds[i].revents |= POLLIN;
                if ((d & 2) && (fds[i].events & POLLOUT))
                    fds[i].revents |= POLLOUT;
                if ((d & 0x1c) == 0x04)
                    fds[i].revents |= POLLHUP;
                if ((d & 0x1c) == 0x08)
                    fds[i].revents |= POLLERR;
            }
        } else if (fds[i].fd < MAX_FILES && files[fds[i].fd].allocated) {
            uint8_t d = u21_dec_u8(0xff);
            if (d == 0xff || (d & 1))
                fds[i].revents = POLLIN;
        }
        if (fds[i].revents)
            ready++;
    }
    uint8_t s = u21_dec_u8(0xff);
    if (s != 0xff) {
        if ((s & 1) && u21_sigchld)
            *u21_sigchld = 1;
        if ((s & 2) && u21_sigusr1)
            *u21_sigusr1 = 1;
        if ((s & 0x0c) == 0x0c) {
            errno = EINTR;
            return -1;
        }
    }
    return ready;
}

pid_t fuzz_waitpid(pid_t pid, int *status, int options)
{
    if (u21_local_pid > 0 && (pid == u21_local_pid || pid == -1)) {
        if (!u21_local_alive) {
            errno = ECHILD;
            return -1;
        }
        if (options & WNOHANG) {
            uint8_t d = u21_dec_u8(0xff);
            if (d != 0xff && d < 0x80)
                return 0;
            if (d != 0xff && (d & 0x40))
                *status = (d & 0x1f) + 1;
            else
                *status = (d == 0xff ? 0 : (d & 0x3f)) << 8;
        } else {
            *status = 0;
        }
        u21_local_alive = false;
        return u21_local_pid;
    }
    errno = ECHILD;
    return -1;
}

int fuzz_fork(void) { return u21_fork_result; }

static void report_k1(void)
{
    if (u21_k1_hits)
        fprintf(stderr, "U21 K1 (client waits forever after peer vanished with undeliverable stdin data): %lu inputs\n",
                u21_k1_hits);
}

__attribute__((constructor)) static void register_k1_report(void) { atexit(report_k1); }

void _Noreturn fuzz_exit(int status)
{
    if (!u21_exit_armed)
        u21_fail("harness bug: exit() reached without an armed jump buffer");
    u21_exit_status = status;
    longjmp(u21_exit_jmp, 1);
}

int fuzz_socket(int domain, int type, int protocol)
{
    (void)domain; (void)type; (void)protocol;
    if (u21_socket_mode != 1) {
        errno = EACCES;
        return -1;
    }
    if (files[U21_POLICY_FD].allocated)
        u21_fail("harness bug: second policy socket in one input");
    u21_req_len = 0;
    policy_req_checked = false;
    fuzz_file_create(U21_POLICY_FD, u21_policy_response, strlen(u21_policy_response));
    return U21_POLICY_FD;
}

int fuzz_connect(int fd, const void *addr, socklen_t len)
{
    (void)addr; (void)len;
    if (fd == U21_POLICY_FD)
        return 0;
    errno = ECONNREFUSED;
    return -1;
}

ssize_t fuzz_send(int fd, const void *buf, size_t len, int flags)
{
    (void)flags;
    if (fd != U21_POLICY_FD) {
        errno = EBADF;
        return -1;
    }
    if (u21_req_len + len > sizeof(u21_req_buf))
        u21_fail("policy request larger than 128 KiB");
    memcpy(u21_req_buf + u21_req_len, buf, len);
    u21_req_len += len;
    return (ssize_t)len;
}

#define NTRACK 1024
static void *tracked[NTRACK];

void *u21_malloc_tracked(size_t n)
{
    void *p = malloc(n);
    if (!p)
        return NULL;
    for (int i = 0; i < NTRACK; i++) {
        if (!tracked[i]) {
            tracked[i] = p;
            return p;
        }
    }
    u21_fail("harness bug: allocation tracking table full");
}

void u21_free_tracked(void *p)
{
    for (int i = 0; i < NTRACK; i++)
        if (p && tracked[i] == p)
            tracked[i] = NULL;
    free(p);
}

void u21_free_all_tracked(void)
{
    for (int i = 0; i < NTRACK; i++) {
        free(tracked[i]);
        tracked[i] = NULL;
    }
}

int fuzz_atexit(void (*fn)(void)) { (void)fn; return 0; }

int fuzz_pipe(int fds[2])
{
    fds[0] = 900;
    fds[1] = 901;
    return 0;
}

long fuzz_syscall(long nr, ...) { (void)nr; return 0; }
