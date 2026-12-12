#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>

#define __HYPERVISOR_memory_op 12
#define __HYPERVISOR_domctl    36
#define XENMEM_populate_physmap 6
#define XENMEMF_populate_on_demand (1U << 16)
#define XEN_DOMCTL_INTERFACE_VERSION 0x00000019U
#define XEN_DOMCTL_set_target 46U

struct privcmd_hypercall {
    uint64_t op;
    uint64_t arg[5];
};
#define IOCTL_PRIVCMD_HYPERCALL _IOC(_IOC_NONE, 'P', 0, sizeof(struct privcmd_hypercall))

struct xen_memory_reservation {
    uint64_t extent_start;
    uint64_t nr_extents;
    uint32_t extent_order;
    uint32_t mem_flags;
    uint16_t domid;
};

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

static long do_hcall(int fd, uint64_t op, uint64_t a0, uint64_t a1)
{
    struct privcmd_hypercall hc = { .op = op, .arg = { a0, a1, 0, 0, 0 } };
    long rc = ioctl(fd, IOCTL_PRIVCMD_HYPERCALL, &hc);
    if ( rc < 0 )
        return -errno;
    return rc;
}

static uint64_t mono_us(void)
{
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (uint64_t)ts.tv_sec * 1000000ULL + (uint64_t)(ts.tv_nsec / 1000ULL);
}

int main(int argc, char **argv)
{
    if ( argc < 2 )
    {
        fprintf(stderr, "Usage: %s set_target <stub_domid> <target_domid> | pod <domid> <gfn_hex> <order>\n", argv[0]);
        return 2;
    }

    int fd = open("/dev/xen/privcmd", O_RDWR);
    if ( fd < 0 ) { perror("open /dev/xen/privcmd"); return 1; }

    if ( strcmp(argv[1], "set_target") == 0 && argc == 4 )
    {
        struct xen_domctl_minimal *dc = mmap(NULL, 4096, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS|MAP_LOCKED, -1, 0);
        if ( dc == MAP_FAILED ) { perror("mmap"); return 1; }
        memset(dc, 0, sizeof(*dc));
        dc->cmd = XEN_DOMCTL_set_target;
        dc->interface_version = XEN_DOMCTL_INTERFACE_VERSION;
        dc->domain = (uint16_t)strtoul(argv[2], NULL, 0);
        dc->u.target = (uint16_t)strtoul(argv[3], NULL, 0);
        long rc = do_hcall(fd, __HYPERVISOR_domctl, (uint64_t)(uintptr_t)dc, 0);
        printf("set_target(stub=%u, target=%u) -> rc=%ld\n", dc->domain, dc->u.target, rc);
        return rc == 0 ? 0 : 1;
    }

    if ( strcmp(argv[1], "pod") == 0 && argc == 5 )
    {
        uint16_t domid = (uint16_t)strtoul(argv[2], NULL, 0);
        uint64_t gfn = strtoull(argv[3], NULL, 0);
        uint32_t order = (uint32_t)strtoul(argv[4], NULL, 0);

        uint8_t *page = mmap(NULL, 4096, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS|MAP_LOCKED, -1, 0);
        if ( page == MAP_FAILED ) { perror("mmap"); return 1; }
        struct xen_memory_reservation *res = (struct xen_memory_reservation *)page;
        uint64_t *ext = (uint64_t *)(page + 256);
        *ext = gfn;
        memset(res, 0, sizeof(*res));
        res->extent_start = (uint64_t)(uintptr_t)ext;
        res->nr_extents = 1;
        res->extent_order = order;
        res->mem_flags = XENMEMF_populate_on_demand;
        res->domid = domid;

        uint64_t t0 = mono_us();
        long rc = do_hcall(fd, __HYPERVISOR_memory_op, XENMEM_populate_physmap, (uint64_t)(uintptr_t)res);
        uint64_t dt = mono_us() - t0;
        printf("dom0_pod(domid=%u, gfn=0x%lx, order=%u) -> rc=%ld elapsed_us=%lu (%.3f ms)\n",
               domid, (unsigned long)gfn, order, rc, (unsigned long)dt, (double)dt / 1000.0);
        return 0;
    }

    fprintf(stderr, "Bad arguments\n");
    return 2;
}
