#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>
#include <xen/gntalloc.h>

int exp_u35_gntalloc_one(uint16_t domid, uint32_t *out_gref, void **out_va, int *out_fd, uint64_t *out_index)
{
    int fd = open("/dev/xen/gntalloc", O_RDWR | O_CLOEXEC);
    if (fd < 0) {
        perror("open /dev/xen/gntalloc");
        return -1;
    }
    struct ioctl_gntalloc_alloc_gref req;
    memset(&req, 0, sizeof(req));
    req.domid = domid;
    req.flags = GNTALLOC_FLAG_WRITABLE;
    req.count = 1;
    if (ioctl(fd, IOCTL_GNTALLOC_ALLOC_GREF, &req) != 0) {
        perror("IOCTL_GNTALLOC_ALLOC_GREF");
        close(fd);
        return -1;
    }
    void *va = mmap(NULL, 4096, PROT_READ | PROT_WRITE, MAP_SHARED, fd, (off_t)req.index);
    if (va == MAP_FAILED) {
        perror("mmap /dev/xen/gntalloc");
        close(fd);
        return -1;
    }
    memset(va, 0, 4096);
    *out_gref = req.gref_ids[0];
    *out_va = va;
    *out_fd = fd;
    *out_index = req.index;
    return 0;
}

void exp_u35_gntdealloc_one(int fd, void *va, uint64_t index)
{
    if (va)
        munmap(va, 4096);
    if (fd >= 0) {
        struct ioctl_gntalloc_dealloc_gref d;
        memset(&d, 0, sizeof(d));
        d.index = index;
        d.count = 1;
        ioctl(fd, IOCTL_GNTALLOC_DEALLOC_GREF, &d);
        close(fd);
    }
}
