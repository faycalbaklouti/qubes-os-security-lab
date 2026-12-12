#define __XEN_TOOLS__ 1
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>
#include <xen/xen.h>
#include <xen/domctl.h>
#include <linux/ioctl.h>
typedef struct privcmd_hypercall {
    uint64_t op;
    uint64_t arg[5];
} privcmd_hypercall_t;
#define IOCTL_PRIVCMD_HYPERCALL _IOC(_IOC_NONE, 'P', 0, sizeof(privcmd_hypercall_t))

static int do_hc(int fd, xen_domctl_t *dc) {
    privcmd_hypercall_t hc;
    memset(&hc, 0, sizeof(hc));
    hc.op = __HYPERVISOR_domctl;
    hc.arg[0] = (uintptr_t)dc;
    errno = 0;
    return ioctl(fd, IOCTL_PRIVCMD_HYPERCALL, &hc);
}

int main(void) {
    int fd = open("/dev/xen/privcmd", O_RDWR);
    if (fd < 0) { perror("open(/dev/xen/privcmd)"); return 2; }
    xen_domctl_t *dc = mmap(NULL, 4096, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS | MAP_LOCKED, -1, 0);
    if (dc == MAP_FAILED) { perror("mmap"); return 2; }

    /* 1. Trigger failing explicit-domid XEN_DOMCTL_createdomain(domain=123) */
    memset(dc, 0, sizeof(*dc));
    dc->cmd = XEN_DOMCTL_createdomain;
    dc->interface_version = XEN_DOMCTL_INTERFACE_VERSION;
    dc->domain = 123;
    int r1 = do_hc(fd, dc);
    int e1 = errno;
    printf("1) XEN_DOMCTL_createdomain(explicit domain=123, iface=0x%x) -> ret=%d errno=%d (%s)\n",
           XEN_DOMCTL_INTERFACE_VERSION, r1, e1, strerror(e1));
    fflush(stdout);

    /* 2. Contrast: lock-free XEN_DOMCTL_getdomaininfo(dom0) */
    memset(dc, 0, sizeof(*dc));
    dc->cmd = XEN_DOMCTL_getdomaininfo;
    dc->interface_version = XEN_DOMCTL_INTERFACE_VERSION;
    dc->domain = 0;
    int r_info = do_hc(fd, dc);
    printf("2) Lock-free XEN_DOMCTL_getdomaininfo(dom0) -> ret=%d\n", r_info);
    fflush(stdout);

    /* 3. Real domctl_lock test: auto-allocated XEN_DOMCTL_createdomain(0xFFFF) + XEN_DOMCTL_destroydomain */
    memset(dc, 0, sizeof(*dc));
    dc->cmd = XEN_DOMCTL_createdomain;
    dc->interface_version = XEN_DOMCTL_INTERFACE_VERSION;
    dc->domain = 0xFFFF;
    dc->u.createdomain.max_vcpus = 1;
    dc->u.createdomain.max_evtchn_port = 1023;
    dc->u.createdomain.max_grant_frames = -1;
    dc->u.createdomain.max_maptrack_frames = -1;
    dc->u.createdomain.grant_opts = XEN_DOMCTL_GRANT_version(1);
    int r2 = do_hc(fd, dc);
    int e2 = errno;
    domid_t new_dom = dc->domain;
    printf("3) Locked XEN_DOMCTL_createdomain(auto) -> ret=%d errno=%d (%s) allocated_domid=%u\n",
           r2, e2, strerror(e2), new_dom);
    fflush(stdout);

    if (r2 == 0) {
        memset(dc, 0, sizeof(*dc));
        dc->cmd = XEN_DOMCTL_destroydomain;
        dc->interface_version = XEN_DOMCTL_INTERFACE_VERSION;
        dc->domain = new_dom;
        int r3 = do_hc(fd, dc);
        printf("4) Locked XEN_DOMCTL_destroydomain(d%u) -> ret=%d\n", new_dom, r3);
        fflush(stdout);
    }
    close(fd);
    return (r2 == 0) ? 0 : 1;
}
