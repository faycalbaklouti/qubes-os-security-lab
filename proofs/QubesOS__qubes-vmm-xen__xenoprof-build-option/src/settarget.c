#define __XEN_TOOLS__ 1
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>

#include <public/xen.h>
#include <public/domctl.h>

struct privcmd_hypercall {
    uint64_t op;
    uint64_t arg[5];
};
#define IOCTL_PRIVCMD_HYPERCALL \
    _IOC(_IOC_NONE, 'P', 0, sizeof(struct privcmd_hypercall))

int main(int argc, char **argv)
{
    struct xen_domctl *dc;
    struct privcmd_hypercall hc = { .op = __HYPERVISOR_domctl };
    long rc;
    int fd;

    if ( argc != 3 )
    {
        fprintf(stderr, "usage: %s <dm_domid> <target_domid>\n", argv[0]);
        return 2;
    }

    fd = open("/dev/xen/privcmd", O_RDWR);
    if ( fd < 0 )
    {
        perror("open /dev/xen/privcmd");
        return 1;
    }

    dc = mmap(NULL, 4096, PROT_READ | PROT_WRITE,
              MAP_PRIVATE | MAP_ANONYMOUS | MAP_LOCKED, -1, 0);
    if ( dc == MAP_FAILED )
    {
        perror("mmap");
        return 1;
    }
    memset(dc, 0, 4096);
    dc->cmd = XEN_DOMCTL_set_target;
    dc->interface_version = XEN_DOMCTL_INTERFACE_VERSION;
    dc->domain = (domid_t)strtoul(argv[1], NULL, 0);
    dc->u.set_target.target = (domid_t)strtoul(argv[2], NULL, 0);
    hc.arg[0] = (uintptr_t)dc;

    rc = ioctl(fd, IOCTL_PRIVCMD_HYPERCALL, &hc);
    printf("XEN_DOMCTL_set_target(domain=%u, target=%u, if_version=%#x) -> rc=%ld errno=%d\n",
           dc->domain, dc->u.set_target.target, XEN_DOMCTL_INTERFACE_VERSION,
           rc, rc < 0 ? errno : 0);
    close(fd);

    return rc < 0;
}
