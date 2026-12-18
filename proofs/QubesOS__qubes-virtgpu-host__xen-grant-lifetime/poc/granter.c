#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>
#include <xen/gntalloc.h>

int main(int argc, char **argv)
{
    if (argc != 3) {
        fprintf(stderr, "usage: granter <peer_domid> <wait_seconds>\n");
        return 2;
    }
    uint16_t peer = (uint16_t)atoi(argv[1]);
    int wait_s = atoi(argv[2]);
    int fd = open("/dev/xen/gntalloc", O_RDWR | O_CLOEXEC);
    if (fd < 0) {
        perror("open /dev/xen/gntalloc");
        return 1;
    }
    struct ioctl_gntalloc_alloc_gref req;
    memset(&req, 0, sizeof(req));
    req.domid = peer;
    req.flags = GNTALLOC_FLAG_WRITABLE;
    req.count = 1;
    if (ioctl(fd, IOCTL_GNTALLOC_ALLOC_GREF, &req) != 0) {
        perror("IOCTL_GNTALLOC_ALLOC_GREF");
        return 1;
    }
    volatile uint8_t *page = mmap(NULL, 4096, PROT_READ | PROT_WRITE, MAP_SHARED, fd, (off_t)req.index);
    if (page == MAP_FAILED) {
        perror("mmap");
        return 1;
    }
    memset((void *)page, 0, 4096);
    printf("GREF=%u\n", req.gref_ids[0]);
    fflush(stdout);
    for (int i = 0; i < wait_s * 10; i++)
        usleep(100000);
    uint32_t stride0;
    uint64_t size;
    memcpy(&stride0, (const void *)page, 4);
    memcpy(&size, (const void *)(page + 40), 8);
    printf("RESULT: granting domain reads its page: strides[0]=%u size=%llu\n", stride0, (unsigned long long)size);
    munmap((void *)page, 4096);
    struct ioctl_gntalloc_dealloc_gref d = { .index = req.index, .count = 1 };
    ioctl(fd, IOCTL_GNTALLOC_DEALLOC_GREF, &d);
    close(fd);
    return 0;
}
