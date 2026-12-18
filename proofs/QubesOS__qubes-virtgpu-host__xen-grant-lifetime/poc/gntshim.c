/*
 * audit test shim: a minimal stand-in for /dev/xen/gntdev.
 *
 * LD_PRELOAD it into a process that uses vm-memory's Xen grant backend.
 * IOCTL_GNTDEV_MAP_GRANT_REF records (index -> first grant ref, count).
 * mmap() of the fake gntdev fd at that index maps the matching pages of a
 * "guest RAM" file (FAKE_GUESTMEM), page = grant ref, MAP_SHARED, so data
 * written through a live grant mapping lands in that file like it would
 * land in the guest's page. munmap() and the unmap ioctl are logged to
 * stderr so a later fault address can be matched against them.
 *
 * Test harness only. It does not model grant permissions or revocation.
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>

#define MAXFD 4096
#define MAXMAP 4096

static int fake[MAXFD];
static struct { uint64_t index; uint32_t ref, count; } maps[MAXMAP];
static int nmaps;
static uint64_t next_index = 0;
static int guest_fd = -1;

static int (*r_open)(const char *, int, ...);
static int (*r_open64)(const char *, int, ...);
static int (*r_openat)(int, const char *, int, ...);
static int (*r_openat64)(int, const char *, int, ...);
static int (*r_ioctl)(int, unsigned long, ...);
static void *(*r_mmap)(void *, size_t, int, int, int, off_t);
static int (*r_munmap)(void *, size_t);

static void init(void)
{
    if (r_mmap)
        return;
    r_open = dlsym(RTLD_NEXT, "open");
    r_open64 = dlsym(RTLD_NEXT, "open64");
    r_openat = dlsym(RTLD_NEXT, "openat");
    r_openat64 = dlsym(RTLD_NEXT, "openat64");
    r_ioctl = dlsym(RTLD_NEXT, "ioctl");
    r_mmap = dlsym(RTLD_NEXT, "mmap");
    r_munmap = dlsym(RTLD_NEXT, "munmap");
}

static int make_fake(void)
{
    int fd = memfd_create("fake-gntdev", MFD_CLOEXEC);
    if (fd >= 0 && fd < MAXFD)
        fake[fd] = 1;
    if (guest_fd < 0) {
        const char *p = getenv("FAKE_GUESTMEM");
        guest_fd = p ? r_open(p, O_RDWR | O_CLOEXEC) : -1;
        if (guest_fd < 0)
            fprintf(stderr, "[gntshim] FAKE_GUESTMEM not usable\n");
    }
    fprintf(stderr, "[gntshim] open /dev/xen/gntdev -> fd %d\n", fd);
    return fd;
}

#define OPEN_WRAP(name, real, ...)                                             \
    {                                                                          \
        init();                                                                \
        if (!strcmp(path, "/dev/xen/gntdev"))                                  \
            return make_fake();                                                \
        va_list ap;                                                            \
        va_start(ap, flags);                                                   \
        int mode = va_arg(ap, int);                                            \
        va_end(ap);                                                            \
        return real(__VA_ARGS__, mode);                                        \
    }

int open(const char *path, int flags, ...) OPEN_WRAP(open, r_open, path, flags)
int open64(const char *path, int flags, ...) OPEN_WRAP(open64, r_open64, path, flags)
int openat(int dfd, const char *path, int flags, ...) OPEN_WRAP(openat, r_openat, dfd, path, flags)
int openat64(int dfd, const char *path, int flags, ...) OPEN_WRAP(openat64, r_openat64, dfd, path, flags)

int ioctl(int fd, unsigned long req, ...)
{
    init();
    va_list ap;
    va_start(ap, req);
    uint8_t *arg = va_arg(ap, uint8_t *);
    va_end(ap);
    if (fd >= 0 && fd < MAXFD && fake[fd] && ((req >> 8) & 0xff) == 'G') {
        unsigned nr = req & 0xff;
        if (nr == 0) { /* IOCTL_GNTDEV_MAP_GRANT_REF */
            uint32_t count = *(uint32_t *)arg;
            uint32_t ref = *(uint32_t *)(arg + 20); /* refs[0].ref */
            if (count == 0 || nmaps == MAXMAP) {
                errno = EINVAL;
                return -1;
            }
            *(uint64_t *)(arg + 8) = next_index;
            maps[nmaps].index = next_index;
            maps[nmaps].ref = ref;
            maps[nmaps].count = count;
            nmaps++;
            fprintf(stderr, "[gntshim] MAP_GRANT_REF ref=%u count=%u -> index=0x%llx\n", ref,
                    count, (unsigned long long)next_index);
            next_index += (uint64_t)count << 12;
            return 0;
        }
        if (nr == 1) { /* IOCTL_GNTDEV_UNMAP_GRANT_REF */
            fprintf(stderr, "[gntshim] UNMAP_GRANT_REF index=0x%llx\n",
                    (unsigned long long)*(uint64_t *)arg);
            return 0;
        }
        errno = ENOTTY;
        return -1;
    }
    return r_ioctl(fd, req, arg);
}

void *mmap(void *addr, size_t len, int prot, int flags, int fd, off_t off)
{
    init();
    if (fd >= 0 && fd < MAXFD && fake[fd]) {
        for (int i = 0; i < nmaps; i++) {
            if (maps[i].index == (uint64_t)off) {
                void *p = r_mmap(addr, len, prot | PROT_READ, MAP_SHARED, guest_fd,
                                 (off_t)maps[i].ref << 12);
                fprintf(stderr, "[gntshim] mmap grant ref=%u len=%zu -> va=%p\n", maps[i].ref,
                        len, p);
                return p;
            }
        }
        errno = EINVAL;
        return MAP_FAILED;
    }
    return r_mmap(addr, len, prot, flags, fd, off);
}

void *mmap64(void *addr, size_t len, int prot, int flags, int fd, off_t off)
{
    return mmap(addr, len, prot, flags, fd, off);
}

int munmap(void *addr, size_t len)
{
    init();
    if (getenv("GNTSHIM_LOG_MUNMAP"))
        fprintf(stderr, "[gntshim] munmap va=%p len=%zu\n", addr, len);
    return r_munmap(addr, len);
}
