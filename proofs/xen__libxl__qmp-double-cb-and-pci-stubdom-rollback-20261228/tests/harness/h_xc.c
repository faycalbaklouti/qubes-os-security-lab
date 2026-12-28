#include "h_internal.h"

#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define H_XC_MAX_DOMS 16
#define H_XC_MAX_LOG  512

typedef struct h_xc_dom {
    bool valid;
    uint32_t domid;
    uint32_t flags;
    uint8_t handle[16];
    h_xc_dom_perms perms;
} h_xc_dom;

typedef struct h_xc_log_entry {
    uint32_t domid;
    char func[40];
    char args[96];
    int allow;
    int rc;
} h_xc_log_entry;

struct xc_interface_core {
    int open_magic;
};

static struct xc_interface_core g_xch_singleton;
static h_xc_dom g_doms[H_XC_MAX_DOMS];
static h_xc_log_entry g_log[H_XC_MAX_LOG];
static int g_log_len = 0;

static bool g_fail_assign_enabled = false;
static uint32_t g_fail_assign_domid = 0;
static uint32_t g_fail_assign_sbdf = 0;
static int g_fail_assign_errno = EIO;

static void range_add(h_u64_range *arr, int *nr, uint64_t start, uint64_t len)
{
    if (len == 0)
        return;
    uint64_t end = start + len;
    h_u64_range tmp[H_XC_MAX_RANGES];
    int out = 0;
    bool inserted = false;

    for (int i = 0; i < *nr; i++) {
        if (arr[i].end < start) {
            tmp[out++] = arr[i];
        } else if (end < arr[i].start) {
            if (!inserted) {
                tmp[out].start = start;
                tmp[out].end = end;
                out++;
                inserted = true;
            }
            tmp[out++] = arr[i];
        } else {
            if (arr[i].start < start)
                start = arr[i].start;
            if (arr[i].end > end)
                end = arr[i].end;
        }
    }
    if (!inserted) {
        if (out >= H_XC_MAX_RANGES) {
            fprintf(stderr, "h_xc: H_XC_MAX_RANGES overflow\n");
            abort();
        }
        tmp[out].start = start;
        tmp[out].end = end;
        out++;
    }
    memcpy(arr, tmp, (size_t)out * sizeof(tmp[0]));
    *nr = out;
}

static void range_remove(h_u64_range *arr, int *nr, uint64_t start, uint64_t len)
{
    if (len == 0)
        return;
    uint64_t end = start + len;
    h_u64_range tmp[H_XC_MAX_RANGES];
    int out = 0;

    for (int i = 0; i < *nr; i++) {
        if (arr[i].end <= start || arr[i].start >= end) {
            tmp[out++] = arr[i];
        } else {
            if (arr[i].start < start) {
                tmp[out].start = arr[i].start;
                tmp[out].end = start;
                out++;
            }
            if (arr[i].end > end) {
                tmp[out].start = end;
                tmp[out].end = arr[i].end;
                out++;
            }
        }
    }
    memcpy(arr, tmp, (size_t)out * sizeof(tmp[0]));
    *nr = out;
}

static void u32set_add(uint32_t *arr, int *nr, int cap, uint32_t v)
{
    for (int i = 0; i < *nr; i++) {
        if (arr[i] == v)
            return;
    }
    if (*nr >= cap) {
        fprintf(stderr, "h_xc: u32set overflow\n");
        abort();
    }
    int pos = *nr;
    while (pos > 0 && arr[pos - 1] > v) {
        arr[pos] = arr[pos - 1];
        pos--;
    }
    arr[pos] = v;
    (*nr)++;
}

static bool u32set_remove(uint32_t *arr, int *nr, uint32_t v)
{
    for (int i = 0; i < *nr; i++) {
        if (arr[i] == v) {
            memmove(&arr[i], &arr[i + 1], (size_t)(*nr - i - 1) * sizeof(arr[0]));
            (*nr)--;
            return true;
        }
    }
    return false;
}

static void intset_add(int *arr, int *nr, int cap, int v)
{
    for (int i = 0; i < *nr; i++) {
        if (arr[i] == v)
            return;
    }
    if (*nr >= cap) {
        fprintf(stderr, "h_xc: intset overflow\n");
        abort();
    }
    int pos = *nr;
    while (pos > 0 && arr[pos - 1] > v) {
        arr[pos] = arr[pos - 1];
        pos--;
    }
    arr[pos] = v;
    (*nr)++;
}

static bool intset_remove(int *arr, int *nr, int v)
{
    for (int i = 0; i < *nr; i++) {
        if (arr[i] == v) {
            memmove(&arr[i], &arr[i + 1], (size_t)(*nr - i - 1) * sizeof(arr[0]));
            (*nr)--;
            return true;
        }
    }
    return false;
}

static h_xc_dom *find_dom(uint32_t domid)
{
    for (int i = 0; i < H_XC_MAX_DOMS; i++) {
        if (g_doms[i].valid && g_doms[i].domid == domid)
            return &g_doms[i];
    }
    return NULL;
}

static void add_dom(uint32_t domid, uint32_t flags)
{
    for (int i = 0; i < H_XC_MAX_DOMS; i++) {
        if (!g_doms[i].valid) {
            memset(&g_doms[i], 0, sizeof(g_doms[i]));
            g_doms[i].valid = true;
            g_doms[i].domid = domid;
            g_doms[i].flags = flags;
            for (int b = 0; b < 16; b++)
                g_doms[i].handle[b] = (uint8_t)((domid * 17U + (uint32_t)b) & 0xffU);
            return;
        }
    }
    abort();
}

static void log_call(uint32_t domid, const char *func, const char *args,
                     int allow, int rc)
{
    if (g_log_len >= H_XC_MAX_LOG)
        return;
    h_xc_log_entry *e = &g_log[g_log_len++];
    e->domid = domid;
    snprintf(e->func, sizeof(e->func), "%s", func);
    snprintf(e->args, sizeof(e->args), "%s", args);
    e->allow = allow;
    e->rc = rc;
}

void h_xc_reset(void)
{
    memset(g_doms, 0, sizeof(g_doms));
    memset(g_log, 0, sizeof(g_log));
    g_log_len = 0;
    g_fail_assign_enabled = false;
    g_fail_assign_domid = 0;
    g_fail_assign_sbdf = 0;
    g_fail_assign_errno = EIO;

    add_dom(H_DOM_DOM0, XEN_DOMINF_running);
    add_dom(H_DOM_H1, XEN_DOMINF_hvm_guest | XEN_DOMINF_running);
    add_dom(H_DOM_S1, XEN_DOMINF_running);
    add_dom(H_DOM_H2, XEN_DOMINF_hvm_guest | XEN_DOMINF_running);
}

void h_xc_seed_p1_for_stubdom(void)
{
    h_xc_dom *s1 = find_dom(H_DOM_S1);
    if (!s1)
        abort();
    range_add(s1->perms.iomem, &s1->perms.nr_iomem,
              H_P1_IOMEM_START_MFN, H_P1_IOMEM_NR_MFNS);
    range_add(s1->perms.ioport, &s1->perms.nr_ioport,
              H_P1_IOPORT_START, H_P1_IOPORT_NR);
    intset_add(s1->perms.pirqs, &s1->perms.nr_pirqs, H_XC_MAX_IRQS, (int)H_P1_IRQ);
    u32set_add(s1->perms.irqs, &s1->perms.nr_irqs, H_XC_MAX_IRQS, H_P1_IRQ);
}

void h_xc_add_p2_to_perms(h_xc_dom_perms *p)
{
    range_add(p->iomem, &p->nr_iomem, H_P2_IOMEM_START_MFN, H_P2_IOMEM_NR_MFNS);
    range_add(p->ioport, &p->nr_ioport, H_P2_IOPORT_START, H_P2_IOPORT_NR);
    intset_add(p->pirqs, &p->nr_pirqs, H_XC_MAX_IRQS, (int)H_P2_IRQ);
    u32set_add(p->irqs, &p->nr_irqs, H_XC_MAX_IRQS, H_P2_IRQ);
}

void h_xc_add_m0_to_perms(h_xc_dom_perms *p)
{
    range_add(p->iomem, &p->nr_iomem, H_M0_IOMEM_START_MFN, H_M0_IOMEM_NR_MFNS);
    range_add(p->ioport, &p->nr_ioport, H_M0_IOPORT_START, H_M0_IOPORT_NR);
    intset_add(p->pirqs, &p->nr_pirqs, H_XC_MAX_IRQS, (int)H_M0_IRQ);
    u32set_add(p->irqs, &p->nr_irqs, H_XC_MAX_IRQS, H_M0_IRQ);
}

void h_xc_clear_call_log(void)
{
    g_log_len = 0;
}

void h_xc_print_call_log(void)
{
    printf("KEY xc_log_count %d\n", g_log_len);
    for (int i = 0; i < g_log_len; i++) {
        printf("XC_LOG[%d] dom=%u %s(%s) allow=%d rc=%d\n",
               i, g_log[i].domid, g_log[i].func, g_log[i].args,
               g_log[i].allow, g_log[i].rc);
    }
}

void h_xc_set_fail_assign(uint32_t domid, uint32_t sbdf, int err_errno)
{
    g_fail_assign_enabled = true;
    g_fail_assign_domid = domid;
    g_fail_assign_sbdf = sbdf;
    g_fail_assign_errno = err_errno;
}

bool h_xc_get_dom_perms(uint32_t domid, h_xc_dom_perms *out)
{
    h_xc_dom *d = find_dom(domid);
    if (!d)
        return false;
    *out = d->perms;
    return true;
}

bool h_xc_perms_equal(const h_xc_dom_perms *a, const h_xc_dom_perms *b)
{
    if (a->nr_iomem != b->nr_iomem ||
        a->nr_ioport != b->nr_ioport ||
        a->nr_irqs != b->nr_irqs ||
        a->nr_pirqs != b->nr_pirqs)
        return false;
    for (int i = 0; i < a->nr_iomem; i++) {
        if (a->iomem[i].start != b->iomem[i].start ||
            a->iomem[i].end != b->iomem[i].end)
            return false;
    }
    for (int i = 0; i < a->nr_ioport; i++) {
        if (a->ioport[i].start != b->ioport[i].start ||
            a->ioport[i].end != b->ioport[i].end)
            return false;
    }
    for (int i = 0; i < a->nr_irqs; i++) {
        if (a->irqs[i] != b->irqs[i])
            return false;
    }
    for (int i = 0; i < a->nr_pirqs; i++) {
        if (a->pirqs[i] != b->pirqs[i])
            return false;
    }
    return true;
}

void h_xc_print_perms(const char *tag, uint32_t domid, const h_xc_dom_perms *p)
{
    printf("KEY %s dom=%u iomem=[", tag, domid);
    for (int i = 0; i < p->nr_iomem; i++) {
        printf("%s0x%lx..0x%lx", i ? "," : "",
               (unsigned long)p->iomem[i].start,
               (unsigned long)(p->iomem[i].end - 1));
    }
    printf("] ioport=[");
    for (int i = 0; i < p->nr_ioport; i++) {
        printf("%s0x%lx..0x%lx", i ? "," : "",
               (unsigned long)p->ioport[i].start,
               (unsigned long)(p->ioport[i].end - 1));
    }
    printf("] irq=[");
    for (int i = 0; i < p->nr_irqs; i++) {
        printf("%s%u", i ? "," : "", p->irqs[i]);
    }
    printf("] pirq=[");
    for (int i = 0; i < p->nr_pirqs; i++) {
        printf("%s%d", i ? "," : "", p->pirqs[i]);
    }
    printf("] assigned=[");
    for (int i = 0; i < p->nr_assigned; i++) {
        printf("%s0x%x", i ? "," : "", p->assigned[i]);
    }
    printf("]\n");
}

int h_xc_count_calls_for_dom(uint32_t domid)
{
    int n = 0;
    for (int i = 0; i < g_log_len; i++) {
        if (g_log[i].domid == domid)
            n++;
    }
    return n;
}

int h_xc_count_revokes_for_dom(uint32_t domid)
{
    int n = 0;
    for (int i = 0; i < g_log_len; i++) {
        if (g_log[i].domid == domid && g_log[i].allow == 0)
            n++;
    }
    return n;
}

bool h_xc_was_assigned(uint32_t domid, uint32_t sbdf)
{
    h_xc_dom *d = find_dom(domid);
    if (!d)
        return false;
    for (int i = 0; i < d->perms.nr_assigned; i++) {
        if (d->perms.assigned[i] == sbdf)
            return true;
    }
    return false;
}

xc_interface *xc_interface_open(xentoollog_logger *logger,
                                xentoollog_logger *dombuild_logger,
                                unsigned open_flags)
{
    (void)logger;
    (void)dombuild_logger;
    (void)open_flags;
    g_xch_singleton.open_magic = 0x5843;
    return &g_xch_singleton;
}

int xc_interface_close(xc_interface *xch)
{
    (void)xch;
    g_xch_singleton.open_magic = 0;
    return 0;
}

int xc_domain_getinfo_single(xc_interface *xch, uint32_t domid,
                             xc_domaininfo_t *info)
{
    (void)xch;
    h_xc_dom *d = find_dom(domid);
    if (!d) {
        errno = ESRCH;
        return -1;
    }
    memset(info, 0, sizeof(*info));
    info->domain = (domid_t)d->domid;
    info->flags = d->flags;
    memcpy(info->handle, d->handle, sizeof(d->handle));
    info->max_vcpu_id = 1;
    info->nr_online_vcpus = 1;
    return 0;
}

int xc_flask_sid_to_context(xc_interface *xch, int sid, char *buf, uint32_t size)
{
    (void)xch;
    (void)sid;
    (void)buf;
    (void)size;
    errno = ENOSYS;
    return -1;
}

int xc_test_assign_device(xc_interface *xch, uint32_t domid,
                          uint32_t machine_sbdf)
{
    (void)xch;
    char abuf[64];
    snprintf(abuf, sizeof(abuf), "sbdf=0x%x", machine_sbdf);

    for (int i = 0; i < H_XC_MAX_DOMS; i++) {
        if (!g_doms[i].valid || g_doms[i].domid == domid)
            continue;
        for (int j = 0; j < g_doms[i].perms.nr_assigned; j++) {
            if (g_doms[i].perms.assigned[j] == machine_sbdf) {
                errno = EBUSY;
                log_call(domid, "xc_test_assign_device", abuf, -1, -1);
                return -1;
            }
        }
    }
    log_call(domid, "xc_test_assign_device", abuf, -1, 0);
    return 0;
}

int xc_assign_device(xc_interface *xch, uint32_t domid,
                     uint32_t machine_sbdf, uint32_t flag)
{
    (void)xch;
    char abuf[64];
    snprintf(abuf, sizeof(abuf), "sbdf=0x%x,flag=0x%x", machine_sbdf, flag);

    h_xc_dom *d = find_dom(domid);
    if (!d) {
        errno = ESRCH;
        log_call(domid, "xc_assign_device", abuf, 1, -1);
        return -1;
    }
    if (g_fail_assign_enabled &&
        domid == g_fail_assign_domid &&
        machine_sbdf == g_fail_assign_sbdf) {
        errno = g_fail_assign_errno;
        log_call(domid, "xc_assign_device", abuf, 1, -1);
        return -1;
    }
    u32set_add(d->perms.assigned, &d->perms.nr_assigned, H_XC_MAX_DEVS, machine_sbdf);
    log_call(domid, "xc_assign_device", abuf, 1, 0);
    return 0;
}

int xc_deassign_device(xc_interface *xch, uint32_t domid,
                       uint32_t machine_sbdf)
{
    (void)xch;
    char abuf[64];
    snprintf(abuf, sizeof(abuf), "sbdf=0x%x", machine_sbdf);

    h_xc_dom *d = find_dom(domid);
    if (!d) {
        errno = ESRCH;
        log_call(domid, "xc_deassign_device", abuf, 0, -1);
        return -1;
    }
    u32set_remove(d->perms.assigned, &d->perms.nr_assigned, machine_sbdf);
    log_call(domid, "xc_deassign_device", abuf, 0, 0);
    return 0;
}

int xc_domain_iomem_permission(xc_interface *xch, uint32_t domid,
                               unsigned long first_mfn,
                               unsigned long nr_mfns,
                               uint8_t allow_access)
{
    (void)xch;
    char abuf[80];
    snprintf(abuf, sizeof(abuf), "mfn=0x%lx,nr=0x%lx,allow=%u",
             first_mfn, nr_mfns, (unsigned)allow_access);

    h_xc_dom *d = find_dom(domid);
    if (!d) {
        errno = ESRCH;
        log_call(domid, "xc_domain_iomem_permission", abuf, allow_access ? 1 : 0, -1);
        return -1;
    }
    if (allow_access)
        range_add(d->perms.iomem, &d->perms.nr_iomem, first_mfn, nr_mfns);
    else
        range_remove(d->perms.iomem, &d->perms.nr_iomem, first_mfn, nr_mfns);
    log_call(domid, "xc_domain_iomem_permission", abuf, allow_access ? 1 : 0, 0);
    return 0;
}

int xc_domain_ioport_permission(xc_interface *xch, uint32_t domid,
                                uint32_t first_port, uint32_t nr_ports,
                                uint32_t allow_access)
{
    (void)xch;
    char abuf[80];
    snprintf(abuf, sizeof(abuf), "port=0x%x,nr=0x%x,allow=%u",
             first_port, nr_ports, allow_access);

    h_xc_dom *d = find_dom(domid);
    if (!d) {
        errno = ESRCH;
        log_call(domid, "xc_domain_ioport_permission", abuf, allow_access ? 1 : 0, -1);
        return -1;
    }
    if (allow_access)
        range_add(d->perms.ioport, &d->perms.nr_ioport, first_port, nr_ports);
    else
        range_remove(d->perms.ioport, &d->perms.nr_ioport, first_port, nr_ports);
    log_call(domid, "xc_domain_ioport_permission", abuf, allow_access ? 1 : 0, 0);
    return 0;
}

int xc_domain_irq_permission(xc_interface *xch, uint32_t domid,
                             uint32_t pirq, bool allow_access)
{
    (void)xch;
    char abuf[64];
    snprintf(abuf, sizeof(abuf), "pirq=%u,allow=%d", pirq, allow_access ? 1 : 0);

    h_xc_dom *d = find_dom(domid);
    if (!d) {
        errno = ESRCH;
        log_call(domid, "xc_domain_irq_permission", abuf, allow_access ? 1 : 0, -1);
        return -1;
    }
    if (allow_access)
        u32set_add(d->perms.irqs, &d->perms.nr_irqs, H_XC_MAX_IRQS, pirq);
    else
        u32set_remove(d->perms.irqs, &d->perms.nr_irqs, pirq);
    log_call(domid, "xc_domain_irq_permission", abuf, allow_access ? 1 : 0, 0);
    return 0;
}

int xc_physdev_map_pirq(xc_interface *xch, uint32_t domid,
                        int index, int *pirq)
{
    (void)xch;
    int mapped = (pirq && *pirq > 0) ? *pirq : index;
    char abuf[64];
    snprintf(abuf, sizeof(abuf), "index=%d,pirq=%d", index, mapped);

    h_xc_dom *d = find_dom(domid);
    if (!d) {
        errno = ESRCH;
        log_call(domid, "xc_physdev_map_pirq", abuf, 1, -1);
        return -1;
    }
    if (pirq)
        *pirq = mapped;
    intset_add(d->perms.pirqs, &d->perms.nr_pirqs, H_XC_MAX_IRQS, mapped);
    log_call(domid, "xc_physdev_map_pirq", abuf, 1, 0);
    return 0;
}

int xc_physdev_unmap_pirq(xc_interface *xch, uint32_t domid, int pirq)
{
    (void)xch;
    char abuf[64];
    snprintf(abuf, sizeof(abuf), "pirq=%d", pirq);

    h_xc_dom *d = find_dom(domid);
    if (!d) {
        errno = ESRCH;
        log_call(domid, "xc_physdev_unmap_pirq", abuf, 0, -1);
        return -1;
    }
    bool existed = intset_remove(d->perms.pirqs, &d->perms.nr_pirqs, pirq);
    if (!existed) {
        errno = ENOENT;
        log_call(domid, "xc_physdev_unmap_pirq", abuf, 0, -1);
        return -1;
    }
    log_call(domid, "xc_physdev_unmap_pirq", abuf, 0, 0);
    return 0;
}
