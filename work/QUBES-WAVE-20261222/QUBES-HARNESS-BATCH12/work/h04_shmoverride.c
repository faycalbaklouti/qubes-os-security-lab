#define _GNU_SOURCE 1
#define XC_WANT_COMPAT_MAP_FOREIGN_API
#include <stdarg.h>
#include <stdlib.h>
#include <inttypes.h>
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <errno.h>
#include <signal.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>
#include <xenctrl.h>
#include <xengnttab.h>

static int test_open(const char *path, int flags, ...) {
    mode_t mode = 0;
    if (flags & O_CREAT) {
        va_list ap;
        va_start(ap, flags);
        mode = (mode_t)va_arg(ap, int);
        va_end(ap);
    }
    if (!strcmp(path, "/dev/xen/gntdev"))
        path = "/dev/zero";
    return open(path, flags, mode);
}
#define open test_open

#include "shmoverride.c"

#undef open

static char fake_xc, fake_xgt;
static int xc_close_null_calls = 0;

xc_interface *xc_interface_open(xentoollog_logger *logger,
                                xentoollog_logger *dombuild_logger,
                                unsigned open_flags) {
    (void)logger;
    (void)dombuild_logger;
    (void)open_flags;
    fprintf(stderr, "STUB xc_interface_open FAIL_PRIVCMD=%s\n", getenv("FAIL_PRIVCMD") ? getenv("FAIL_PRIVCMD") : "(null)");
    if (getenv("FAIL_PRIVCMD")) {
        errno = EACCES;
        return NULL;
    }
    return (xc_interface *)&fake_xc;
}

int xc_interface_close(xc_interface *xch) {
    if (xch == NULL)
        xc_close_null_calls++;
    return 0;
}

void *xc_map_foreign_pages(xc_interface *xch, uint32_t dom, int prot,
                           const xen_pfn_t *arr, int num) {
    (void)xch; (void)dom; (void)prot; (void)arr; (void)num;
    errno = EINVAL;
    return NULL;
}

xengnttab_handle *xengnttab_open(struct xentoollog_logger *logger,
                                 unsigned open_flags) {
    (void)logger;
    (void)open_flags;
    return (xengnttab_handle *)&fake_xgt;
}

int xengnttab_close(xengnttab_handle *xgt) {
    (void)xgt;
    return 0;
}

void *xengnttab_map_domain_grant_refs(xengnttab_handle *xgt, uint32_t count,
                                      uint32_t domid, uint32_t *refs, int prot) {
    (void)xgt; (void)count; (void)domid; (void)refs; (void)prot;
    errno = EINVAL;
    return NULL;
}

int xengnttab_unmap(xengnttab_handle *xgt, void *start_address, uint32_t count) {
    (void)xgt; (void)start_address; (void)count;
    return 0;
}

int main(int argc, char **argv) {
    const char *mode = (argc > 1) ? argv[1] : "fstat";
    printf("MODE=%s shm_args=%p global_buf.st_rdev=%lu xc_close_null_calls=%d\n",
           mode, (void *)shm_args, (unsigned long)global_buf.st_rdev, xc_close_null_calls);
    fflush(stdout);

    int fd = open("/dev/zero", O_RDWR);
    if (fd < 0) {
        perror("open /dev/zero");
        return 2;
    }
    if (!strcmp(mode, "fstat")) {
        struct stat st;
        int rc = fstat(fd, &st);
        printf("fstat_returned=%d errno=%d\n", rc, errno);
    } else if (!strcmp(mode, "mmap")) {
        void *p = mmap(NULL, 4096, PROT_READ, MAP_SHARED, fd, 0);
        printf("mmap_returned=%p errno=%d\n", p, errno);
    }
    close(fd);
    return 0;
}
