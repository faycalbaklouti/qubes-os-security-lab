#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>
#include <stdint.h>
#include <sys/mman.h>
#include <xenstore.h>
#include <xenevtchn.h>
#include <xengnttab.h>
#include <libxenvchan.h>

#include "stubs.h"

int fault = FAIL_NONE;
int unshare_ok;
int unshare_bad;
int share_pages_calls;

struct region {
    void *p;
    size_t len;
    int live;
};
#define MAX_REGIONS 8
static struct region regions[MAX_REGIONS];

static void *alloc_region(size_t len)
{
    void *p = mmap(NULL, len, PROT_READ | PROT_WRITE,
                   MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (p == MAP_FAILED) {
        perror("mmap");
        exit(99);
    }
    for (int i = 0; i < MAX_REGIONS; i++)
        if (!regions[i].live) {
            regions[i].p = p;
            regions[i].len = len;
            regions[i].live = 1;
            break;
        }
    return p;
}

int live_regions(void)
{
    int n = 0;
    for (int i = 0; i < MAX_REGIONS; i++)
        n += regions[i].live;
    return n;
}

static char evt_storage;
static char gntshr_storage;
static char gnttab_storage;
static char xs_storage;

xenevtchn_handle *xenevtchn_open(struct xentoollog_logger *logger, unsigned int flags)
{
    (void)logger;
    (void)flags;
    if (fault == FAIL_EVT_OPEN)
        return NULL;
    return (xenevtchn_handle *)&evt_storage;
}

int xenevtchn_close(xenevtchn_handle *xce)
{
    (void)xce;
    return 0;
}

xenevtchn_port_or_error_t xenevtchn_bind_unbound_port(xenevtchn_handle *xce,
                                                      uint32_t domid)
{
    (void)xce;
    (void)domid;
    if (fault == FAIL_EVT_BIND)
        return -1;
    return 7;
}

xenevtchn_port_or_error_t xenevtchn_bind_interdomain(xenevtchn_handle *xce,
                                                     uint32_t domid,
                                                     uint32_t remote_port)
{
    (void)xce;
    (void)domid;
    (void)remote_port;
    if (fault == FAIL_CLI_EVT_BIND)
        return -1;
    return 9;
}

int xenevtchn_unbind(xenevtchn_handle *xce, evtchn_port_t port)
{
    (void)xce;
    (void)port;
    return 0;
}

int xenevtchn_unmask(xenevtchn_handle *xce, evtchn_port_t port)
{
    (void)xce;
    (void)port;
    return 0;
}

int xenevtchn_notify(xenevtchn_handle *xce, evtchn_port_t port)
{
    (void)xce;
    (void)port;
    return 0;
}

int xenevtchn_pending(xenevtchn_handle *xce)
{
    (void)xce;
    return 0;
}

int xenevtchn_fd(xenevtchn_handle *xce)
{
    (void)xce;
    return -1;
}

xengntshr_handle *xengntshr_open(struct xentoollog_logger *logger,
                                 unsigned int open_flags)
{
    (void)logger;
    (void)open_flags;
    if (fault == FAIL_GNT_OPEN)
        return NULL;
    return (xengntshr_handle *)&gntshr_storage;
}

int xengntshr_close(xengntshr_handle *xgs)
{
    (void)xgs;
    return 0;
}

void *xengntshr_share_page_notify(xengntshr_handle *xgs, uint32_t domid,
                                  uint32_t *ref, int writable,
                                  uint32_t notify_offset,
                                  evtchn_port_t notify_port)
{
    (void)xgs;
    (void)domid;
    (void)writable;
    (void)notify_offset;
    (void)notify_port;
    if (fault == FAIL_GNT_RING)
        return NULL;
    *ref = 42;
    return alloc_region(4096);
}

void *xengntshr_share_pages(xengntshr_handle *xgs, uint32_t domid, int count,
                            uint32_t *refs, int writable)
{
    (void)xgs;
    (void)domid;
    (void)writable;
    share_pages_calls++;
    if (fault == FAIL_GNT_READ && share_pages_calls == 1)
        return NULL;
    if (fault == FAIL_GNT_WRITE && share_pages_calls == 2)
        return NULL;
    for (int i = 0; i < count; i++)
        refs[i] = 100 + i;
    return alloc_region((size_t)count * 4096);
}

int xengntshr_unshare(xengntshr_handle *xgs, void *start_address, uint32_t count)
{
    (void)xgs;
    for (int i = 0; i < MAX_REGIONS; i++)
        if (regions[i].live && regions[i].p == start_address &&
            regions[i].len == (size_t)count * 4096) {
            munmap(start_address, regions[i].len);
            regions[i].live = 0;
            unshare_ok++;
            return 0;
        }
    unshare_bad++;
    fprintf(stderr, "stub: xengntshr_unshare(%p, %u pages) on an address that was never shared\n",
            start_address, count);
    errno = EINVAL;
    return -1;
}

xengnttab_handle *xengnttab_open(struct xentoollog_logger *logger,
                                 unsigned int open_flags)
{
    (void)logger;
    (void)open_flags;
    return (xengnttab_handle *)&gnttab_storage;
}

int xengnttab_close(xengnttab_handle *xgt)
{
    (void)xgt;
    return 0;
}

void *xengnttab_map_grant_ref_notify(xengnttab_handle *xgt, uint32_t domid,
                                     uint32_t ref, int prot,
                                     uint32_t notify_offset,
                                     evtchn_port_t notify_port)
{
    (void)xgt;
    (void)domid;
    (void)ref;
    (void)prot;
    (void)notify_offset;
    (void)notify_port;
    return NULL;
}

void *xengnttab_map_domain_grant_refs(xengnttab_handle *xgt, uint32_t count,
                                      uint32_t domid, uint32_t *refs, int prot)
{
    (void)xgt;
    (void)count;
    (void)domid;
    (void)refs;
    (void)prot;
    return NULL;
}

int xengnttab_unmap(xengnttab_handle *xgt, void *start_address, uint32_t count)
{
    (void)xgt;
    (void)start_address;
    (void)count;
    return 0;
}

struct xs_handle *xs_open(unsigned long flags)
{
    (void)flags;
    if (fault == FAIL_XS_OPEN)
        return NULL;
    return (struct xs_handle *)&xs_storage;
}

void xs_close(struct xs_handle *xsh)
{
    (void)xsh;
}

void *xs_read(struct xs_handle *h, xs_transaction_t t, const char *path,
              unsigned int *len)
{
    (void)h;
    (void)t;
    if (len)
        *len = 2;
    if (strcmp(path, "domid") == 0)
        return strdup("0");
    if (fault == FAIL_CLI_XS_READ)
        return NULL;
    return strdup("42");
}

bool xs_write(struct xs_handle *h, xs_transaction_t t, const char *path,
              const void *data, unsigned int len)
{
    (void)h;
    (void)t;
    (void)path;
    (void)data;
    (void)len;
    return true;
}

bool xs_set_permissions(struct xs_handle *h, xs_transaction_t t,
                        const char *path, struct xs_permissions *perms,
                        unsigned int num_perms)
{
    (void)h;
    (void)t;
    (void)path;
    (void)perms;
    (void)num_perms;
    return true;
}

xs_transaction_t xs_transaction_start(struct xs_handle *h)
{
    (void)h;
    if (fault == FAIL_XS_TX)
        return 0;
    return (xs_transaction_t)1;
}

bool xs_transaction_end(struct xs_handle *h, xs_transaction_t t, bool abort)
{
    (void)h;
    (void)t;
    (void)abort;
    return true;
}

bool xs_rm(struct xs_handle *h, xs_transaction_t t, const char *path)
{
    (void)h;
    (void)t;
    (void)path;
    return true;
}
