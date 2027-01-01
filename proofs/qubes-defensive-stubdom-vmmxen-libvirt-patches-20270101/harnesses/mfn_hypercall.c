/*
 * Runs the XENMEM_get_mfn_from_pfn handler from the Xen patch 1200
 * against a model of the domain RCU lock, the p2m lock and the guest
 * buffers. Every lock taken must be released on every return path.
 *
 * Scenarios: ok not_hardware_domain bad_domid too_many_pfns out_of_memory
 *            invalid_mfn copy_fault
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>

#define XEN_GUEST_HANDLE(t) t *
typedef unsigned long xen_pfn_t;
typedef unsigned short domid_t;
typedef struct { unsigned long m; } mfn_t;
typedef int p2m_type_t;
struct p2m_domain { int unused; };

struct xen_get_mfn_from_pfn {
    XEN_GUEST_HANDLE(xen_pfn_t) pfn_list;
    unsigned int nr_pfns;
    domid_t domid;
};
typedef struct xen_get_mfn_from_pfn xen_get_mfn_from_pfn_t;

struct domain { int id; };
struct vcpu { struct domain *domain; };

static struct domain target = { 1 };
static struct domain caller = { 0 };
static struct vcpu current_vcpu = { &caller };
#define current (&current_vcpu)

#define INVALID_MFN ((mfn_t){ ~0UL })
#define mfn_x(v) ((v).m)

static int hardware_domain = 1;
static int rcu_locks;
static int p2m_locks;
static int fail_alloc;
static int fail_copy_from;
static unsigned long invalid_pfn = ~0UL;

static int is_hardware_domain(struct domain *d)
{
    return d == &caller && hardware_domain;
}

static struct domain *rcu_lock_domain_by_any_id(domid_t id)
{
    if (id != target.id)
        return NULL;
    rcu_locks++;
    return &target;
}

static void rcu_unlock_domain(struct domain *d)
{
    (void)d;
    rcu_locks--;
}

static struct p2m_domain *p2m_get_hostp2m(struct domain *d)
{
    (void)d;
    return NULL;
}

static mfn_t get_gfn_query(struct domain *d, unsigned long gfn, p2m_type_t *t)
{
    (void)d;
    (void)t;
    p2m_locks++;
    if (gfn == invalid_pfn)
        return INVALID_MFN;
    return (mfn_t){ gfn + 0x1000 };
}

static void put_gfn(struct domain *d, unsigned long gfn)
{
    (void)d;
    (void)gfn;
    p2m_locks--;
}

static void *xmalloc_bytes(size_t n)
{
    return fail_alloc ? NULL : malloc(n);
}
#define xmalloc_array(type, n) ((type *)xmalloc_bytes((n) * sizeof(type)))
#define xfree(p) free(p)

#define copy_from_guest(dst, src, n) \
    (fail_copy_from ? 1 : (memcpy((dst), (src), (n) * sizeof(*(dst))), 0))
#define copy_to_guest(dst, src, n) \
    (memcpy((dst), (src), (n) * sizeof(*(dst))), 0)

#pragma GCC diagnostic push
/* The unmodified patch declares p2m and never reads it. */
#pragma GCC diagnostic ignored "-Wunused-but-set-variable"
#pragma GCC diagnostic ignored "-Wsign-compare"
#include MFN_FRAGMENT
#pragma GCC diagnostic pop

static int run(unsigned int nr, domid_t domid, xen_pfn_t *list)
{
    struct xen_get_mfn_from_pfn cmd = { list, nr, domid };

    return get_mfn_from_pfn(&cmd);
}

static int report(const char *name, int rc, int want_rc)
{
    int ok = rc == want_rc && rcu_locks == 0 && p2m_locks == 0;

    printf("%s %s (rc=%d rcu locks held=%d p2m locks held=%d)\n",
           ok ? "PASS" : "FAIL", name, rc, rcu_locks, p2m_locks);
    return !ok;
}

int main(int argc, char **argv)
{
    const char *s = argc > 1 ? argv[1] : "";
    xen_pfn_t list[2049] = { 10, 11, 12 };
    int rc;

    if (strcmp(s, "ok") == 0) {
        rc = run(3, 1, list);
        if (rc == 0 && list[0] == 0x100a && list[2] == 0x100c)
            return report(s, rc, 0);
        printf("FAIL ok (rc=%d list[0]=%lx)\n", rc, list[0]);
        return 1;
    }
    if (strcmp(s, "not_hardware_domain") == 0) {
        hardware_domain = 0;
        return report(s, run(3, 1, list), -EPERM);
    }
    if (strcmp(s, "bad_domid") == 0)
        return report(s, run(3, 9, list), -ESRCH);
    if (strcmp(s, "too_many_pfns") == 0)
        return report(s, run(2049, 1, list), -ENOMEM);
    if (strcmp(s, "out_of_memory") == 0) {
        fail_alloc = 1;
        return report(s, run(3, 1, list), -ENOMEM);
    }
    if (strcmp(s, "invalid_mfn") == 0) {
        invalid_pfn = 11;
        return report(s, run(3, 1, list), -EINVAL);
    }
    if (strcmp(s, "copy_fault") == 0) {
        fail_copy_from = 1;
        return report(s, run(3, 1, list), -EFAULT);
    }
    fprintf(stderr, "unknown scenario '%s'\n", s);
    return 2;
}
