/*
 * domctl-probe: run inside a throwaway nested Xen dom0 to observe whether
 * XEN_DOMCTL_createdomain error paths leave the domctl lock held.
 *
 *   domctl-probe explicit  - ask for explicit domid 5 (-EINVAL path)
 *   domctl-probe exhaust   - create+destroy PV domains until createdomain
 *                            fails (domid space used up, -ENOMEM path)
 *
 * After the failing call it issues XEN_DOMCTL_getdomaininfo(0) in a child
 * process and reports whether that ordinary domctl ever returns.
 */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#define __XEN_TOOLS__ 1
#include "xenpub/xen.h"      /* symlink to <xen-src>/xen/include/public */
#include "xenpub/domctl.h"

struct privcmd_hypercall {
    uint64_t op;
    uint64_t arg[5];
};
#define IOCTL_PRIVCMD_HYPERCALL \
    _IOC(_IOC_NONE, 'P', 0, sizeof(struct privcmd_hypercall))

static int fd;
static struct xen_domctl *dc;

static long domctl(void)
{
    struct privcmd_hypercall h = {
        .op = __HYPERVISOR_domctl,
        .arg = { (uint64_t)(unsigned long)dc },
    };
    long r = ioctl(fd, IOCTL_PRIVCMD_HYPERCALL, &h);

    return r < 0 ? -errno : r;
}

static void prep(uint32_t cmd, domid_t dom)
{
    memset(dc, 0, sizeof(*dc));
    dc->cmd = cmd;
    dc->interface_version = XEN_DOMCTL_INTERFACE_VERSION;
    dc->domain = dom;
}

static long create(domid_t want, domid_t *got)
{
    long r;

    prep(XEN_DOMCTL_createdomain, want);
    dc->u.createdomain.max_vcpus = 1;
    dc->u.createdomain.max_evtchn_port = 1023;
    dc->u.createdomain.max_grant_frames = -1;
    dc->u.createdomain.max_maptrack_frames = -1;
    dc->u.createdomain.grant_opts = XEN_DOMCTL_GRANT_version(1);
    r = domctl();
    if ( got )
        *got = dc->domain;
    return r;
}

static long destroy(domid_t dom)
{
    prep(XEN_DOMCTL_destroydomain, dom);
    return domctl();
}

static long getinfo0(void)
{
    prep(XEN_DOMCTL_getdomaininfo, 0);
    return domctl();
}

/*
 * Does a domctl that takes domctl_lock still complete?  XEN_DOMCTL_
 * getdomaininfo is handled before the lock is taken, so it is only used as a
 * contrast; the real check is a plain XEN_DOMCTL_createdomain (+ destroy),
 * run in a child process with a timeout.
 */
static void probe_followup(const char *when)
{
    pid_t pid;
    int status, waited;

    printf("[probe] %s: lock-free XEN_DOMCTL_getdomaininfo(0) -> %ld\n",
           when, getinfo0());

    pid = fork();
    if ( pid == 0 )
    {
        domid_t dom = 0;
        long r = create(0xFFFF, &dom);

        printf("[probe] %s: locked XEN_DOMCTL_createdomain -> %ld (d%u)\n",
               when, r, dom);
        if ( !r )
            printf("[probe] %s: XEN_DOMCTL_destroydomain(d%u) -> %ld\n",
                   when, dom, destroy(dom));
        _exit(0);
    }
    for ( waited = 0; waited < 20; waited++ )
    {
        if ( waitpid(pid, &status, WNOHANG) == pid )
        {
            printf("[probe] %s: RESULT domctl lock free (locked domctl completed)\n",
                   when);
            return;
        }
        sleep(1);
    }
    printf("[probe] %s: RESULT locked domctl did NOT return within 20 s "
           "-> domctl lock leaked\n", when);
}

int main(int argc, char **argv)
{
    const char *mode = argc > 1 ? argv[1] : "explicit";
    long r;

    setvbuf(stdout, NULL, _IONBF, 0);
    fd = open("/dev/xen/privcmd", O_RDWR | O_CLOEXEC);
    if ( fd < 0 )
    {
        perror("open /dev/xen/privcmd");
        return 2;
    }
    dc = mmap(NULL, 4096, PROT_READ | PROT_WRITE,
              MAP_PRIVATE | MAP_ANONYMOUS | MAP_LOCKED, -1, 0);
    if ( dc == MAP_FAILED || mlock(dc, 4096) )
    {
        perror("mmap/mlock");
        return 2;
    }

    r = getinfo0();
    printf("[probe] baseline XEN_DOMCTL_getdomaininfo(0) -> %ld\n", r);

    if ( !strcmp(mode, "explicit") )
    {
        r = create(5, NULL);
        printf("[probe] XEN_DOMCTL_createdomain(explicit domid 5) -> %ld\n", r);
        probe_followup("after explicit-domid create");
    }
    else
    {
        unsigned long n = 0;
        domid_t dom = 0, last = 0;
        time_t t0 = time(NULL);

        for ( ;; )
        {
            r = create(0xFFFF, &dom);
            if ( r )
                break;
            n++;
            last = dom;
            if ( destroy(dom) )
                printf("[probe] destroy d%u failed\n", dom);
            if ( (n & 4095) == 0 )
                printf("[probe] created+destroyed %lu domains (last d%u, %lds)\n",
                       n, last, (long)(time(NULL) - t0));
        }
        printf("[probe] createdomain #%lu failed with %ld; last domid handed out "
               "was d%u (%lds)\n", n + 1, r, last, (long)(time(NULL) - t0));
        probe_followup("after domid exhaustion");
    }
    return 0;
}
