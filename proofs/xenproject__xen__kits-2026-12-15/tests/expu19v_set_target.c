
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>

#define __HYPERVISOR_domctl 36
#define XEN_DOMCTL_INTERFACE_VERSION 0x00000019U
#define XEN_DOMCTL_set_target 46U

struct privcmd_hypercall {
    uint64_t op;
    uint64_t arg[5];
};
#define IOCTL_PRIVCMD_HYPERCALL _IOC(_IOC_NONE, 'P', 0, sizeof(struct privcmd_hypercall))

struct xen_domctl_minimal {
    uint32_t cmd;
    uint32_t interface_version;
    uint16_t domain;
    uint16_t _pad[3];
    union {
        uint16_t target;
        uint8_t  pad[128];
    } u;
};

int main(int argc, char **argv)
{
    if ( argc != 3 ) {
        fprintf(stderr, "Usage: %s <stub_domid> <target_domid>\n", argv[0]);
        return 2;
    }
    int fd = open("/dev/xen/privcmd", O_RDWR);
    if ( fd < 0 ) { perror("open /dev/xen/privcmd"); return 1; }

    struct xen_domctl_minimal *dc = mmap(NULL, 4096, PROT_READ | PROT_WRITE,
                                         MAP_PRIVATE | MAP_ANONYMOUS | MAP_LOCKED, -1, 0);
    if ( dc == MAP_FAILED ) { perror("mmap"); return 1; }
    memset(dc, 0, sizeof(*dc));
    dc->cmd = XEN_DOMCTL_set_target;
    dc->interface_version = XEN_DOMCTL_INTERFACE_VERSION;
    dc->domain = (uint16_t)strtoul(argv[1], NULL, 0);
    dc->u.target = (uint16_t)strtoul(argv[2], NULL, 0);

    struct privcmd_hypercall hc = {
        .op = __HYPERVISOR_domctl,
        .arg = { (uint64_t)(uintptr_t)dc, 0, 0, 0, 0 }
    };
    long rc = ioctl(fd, IOCTL_PRIVCMD_HYPERCALL, &hc);
    if ( rc < 0 ) rc = -errno;
    printf("set_target(stub=%u, target=%u) -> rc=%ld\n", dc->domain, dc->u.target, rc);
    return rc == 0 ? 0 : 1;
}
