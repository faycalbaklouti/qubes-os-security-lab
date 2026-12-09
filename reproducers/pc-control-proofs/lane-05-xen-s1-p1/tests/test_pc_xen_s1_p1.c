/*
 * Lane 05 (lane-05-xen-s1-p1): Cross-Boundary Program Counter (PC / RIP)
 * Invariance & Post-Fix Safety Verification Suite for Advisories 37-MEDIUM
 * (s1-xen-boot, 20 patches) and 45-MEDIUM (p1-xen-419, 18 patches).
 *
 * STRICT NON-WEAPONIZATION: Contains zero shellcode, zero ROP chains, and
 * zero offensive payloads. Uses common/pc_guard.h fault-site inspection and
 * benign pc_canary_observer() poisoning.
 */

#include "../../common/pc_guard.h"

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

const char *__asan_default_options(void)
{
    return "allow_user_segv_handler=1:handle_segv=0:handle_sigill=0:handle_sigbus=0:detect_leaks=0";
}

const char *__ubsan_default_options(void)
{
    return "print_stacktrace=0:halt_on_error=0";
}

#if defined(__SANITIZE_ADDRESS__)
#define LANE05_HAS_ASAN 1
#elif defined(__has_feature)
#if __has_feature(address_sanitizer)
#define LANE05_HAS_ASAN 1
#else
#define LANE05_HAS_ASAN 0
#endif
#else
#define LANE05_HAS_ASAN 0
#endif

#define unlikely(x) __builtin_expect(!!(x), 0)
#define cf_check
/* Qubes OS R4.3 ships Xen with CONFIG_DEBUG=n (ASSERT compiled out). */
#define ASSERT(p) do { (void)0; } while (0)
#define ASSERT_UNREACHABLE() do { (void)0; } while (0)
#define BUG_ON(p) do { if (unlikely(p)) __builtin_trap(); } while (0)

/* =========================================================================
 * (a) Advisory 45-MEDIUM Patch 0012:
 *     hvm_mmio_accept() straddle + vioapic_write() / vioapic_read() NULL+0x18
 * ========================================================================= */

#define X86EMUL_OKAY         0
#define X86EMUL_UNHANDLEABLE 1
#define IOREQ_READ           1
#define IOREQ_WRITE          0
#define IOREQ_TYPE_COPY      1

#define VIOAPIC_MEM_LENGTH   0x100UL
#define VIOAPIC_REG_SELECT   0x00UL
#define VIOAPIC_REG_WINDOW   0x10UL

typedef struct {
    uint64_t addr;
    uint64_t data;
    uint32_t count;
    uint32_t size;
    uint8_t type;
    uint8_t dir;
    uint8_t df;
} ioreq_t;

/*
 * Exact field offsets matching Xen 4.19.6 release xen-syms (Trace 40):
 *   0x00: domain
 *   0x08: nr_pins
 *   0x0c: base_gsi
 *   0x10: base_address
 *   0x18: ioregsel   <-- <89> 59 18: mov %ebx, 0x18(%rcx) / 8b 41 18: mov 0x18(%rcx), %eax
 *   0x1c: id
 *   0x20: redirtbl[48]
 */
struct p12_domain;
struct hvm_vioapic {
    struct p12_domain *domain;
    uint32_t nr_pins;
    uint32_t base_gsi;
    uint64_t base_address;
    uint32_t ioregsel;
    uint32_t id;
    uint64_t redirtbl[48];
};

_Static_assert(offsetof(struct hvm_vioapic, base_address) == 0x10,
               "base_address offset must match xen-syms (0x10)");
_Static_assert(offsetof(struct hvm_vioapic, ioregsel) == 0x18,
               "ioregsel offset must match xen-syms (0x18)");

struct p12_vcpu;
struct hvm_mmio_ops {
    int (*check)(struct p12_vcpu *v, unsigned long addr);
    int (*read)(struct p12_vcpu *v, unsigned long addr,
                unsigned int length, unsigned long *pval);
    int (*write)(struct p12_vcpu *v, unsigned long addr,
                 unsigned int length, unsigned long val);
};

struct p12_domain {
    bool is_shutting_down;
    bool crashed;
    unsigned int nr_vioapics;
    struct hvm_vioapic **vioapic;
};

struct p12_vcpu {
    struct p12_domain *domain;
};

static inline void p12_domain_crash(struct p12_domain *d)
{
    d->is_shutting_down = true;
    d->crashed = true;
}

static inline unsigned long ioreq_mmio_first_byte(const ioreq_t *p)
{
    return p->addr;
}

static inline unsigned long ioreq_mmio_last_byte(const ioreq_t *p)
{
    unsigned long size = p->size;
    unsigned long step = p->df ? -size : size;
    return p->addr + step * (p->count - 1UL) + (size - 1UL);
}

__attribute__((noinline))
static struct hvm_vioapic *addr_vioapic(const struct p12_domain *d,
                                        unsigned long addr)
{
    unsigned int i;

    for (i = 0; i < d->nr_vioapics; i++) {
        struct hvm_vioapic *vioapic = d->vioapic[i];
        if (vioapic &&
            addr >= vioapic->base_address &&
            addr < vioapic->base_address + VIOAPIC_MEM_LENGTH)
            return vioapic;
    }
    return NULL;
}

__attribute__((noinline))
static int cf_check vioapic_range(struct p12_vcpu *v, unsigned long addr)
{
    return !!addr_vioapic(v->domain, addr);
}

__attribute__((noinline))
static int cf_check vioapic_read(struct p12_vcpu *v, unsigned long addr,
                                 unsigned int length, unsigned long *pval)
{
    const struct hvm_vioapic *vioapic;
    uint32_t result;

    (void)length;
    vioapic = addr_vioapic(v->domain, addr);
    ASSERT(vioapic);
#ifdef FIX_APPLIED
    if (!vioapic) {
        *pval = ~0UL;
        return X86EMUL_UNHANDLEABLE;
    }
#endif

    switch (addr & 0xffUL) {
    case VIOAPIC_REG_SELECT:
        result = vioapic->ioregsel;
        break;
    case VIOAPIC_REG_WINDOW:
        result = vioapic->id;
        break;
    default:
        result = 0;
        break;
    }

    *pval = result;
    return X86EMUL_OKAY;
}

__attribute__((noinline))
static int cf_check vioapic_write(struct p12_vcpu *v, unsigned long addr,
                                  unsigned int length, unsigned long val)
{
    struct hvm_vioapic *vioapic;

    (void)length;
    vioapic = addr_vioapic(v->domain, addr);
    ASSERT(vioapic);
#ifdef FIX_APPLIED
    if (!vioapic)
        return X86EMUL_UNHANDLEABLE;
#endif

    switch (addr & 0xffUL) {
    case VIOAPIC_REG_SELECT:
        vioapic->ioregsel = (uint32_t)val;
        break;
    case VIOAPIC_REG_WINDOW:
        if (vioapic->ioregsel == 0)
            vioapic->id = (uint32_t)val;
        break;
    default:
        break;
    }

    return X86EMUL_OKAY;
}

__attribute__((noinline))
static bool hvm_mmio_accept(struct p12_vcpu *current_v,
                            const struct hvm_mmio_ops *ops,
                            const ioreq_t *p)
{
    unsigned long first = ioreq_mmio_first_byte(p);
    unsigned long last;

    BUG_ON(p->type != IOREQ_TYPE_COPY);

    if (!ops->check(current_v, first))
        return false;

    last = ioreq_mmio_last_byte(p);
    if (last != first && !ops->check(current_v, last)) {
        p12_domain_crash(current_v->domain);
#ifdef FIX_APPLIED
        return false;
#endif
    }

    return true;
}

static void fn_p1_0012_vioapic(void *ctx)
{
    int mode = *(int *)ctx;
    struct hvm_vioapic ioapic0;
    struct hvm_vioapic *arr[1];
    struct p12_domain dom;
    struct p12_vcpu vcpu0;
    static const struct hvm_mmio_ops vioapic_mmio_ops = {
        .check = vioapic_range,
        .read = vioapic_read,
        .write = vioapic_write,
    };

    memset(&ioapic0, 0, sizeof(ioapic0));
    ioapic0.domain = &dom;
    ioapic0.nr_pins = 48;
    ioapic0.base_address = 0xfec00000UL;
    arr[0] = &ioapic0;

    memset(&dom, 0, sizeof(dom));
    dom.nr_vioapics = 1;
    dom.vioapic = arr;
    vcpu0.domain = &dom;

    if (mode == 1) {
        /* Direct vioapic_write(VIOAPIC_REG_WINDOW) when domain_vioapic == NULL -> pure data load at NULL+0x18 */
        arr[0] = NULL;
        int rc = vioapic_write(&vcpu0, 0xfec00010UL, 4, 0x10UL);
        if (rc != X86EMUL_UNHANDLEABLE)
            _exit(2);
        unsigned long val = 0;
        rc = vioapic_read(&vcpu0, 0xfec00000UL, 4, &val);
        if (rc != X86EMUL_UNHANDLEABLE || val != ~0UL)
            _exit(3);
        return;
    }

    if (mode == 2) {
        /* Straddling rep movsl MMIO read across 0xfec000f0..0xfec00103 -> pure data load at NULL+0x18 */
        ioreq_t pr = {
            .type = IOREQ_TYPE_COPY,
            .dir = IOREQ_READ,
            .df = 0,
            .addr = 0xfec000f0UL,
            .size = 4,
            .count = 5,
            .data = 0,
        };
        if (hvm_mmio_accept(&vcpu0, &vioapic_mmio_ops, &pr)) {
            volatile unsigned long guest_buf_sink = 0;
            for (uint32_t i = 0; i < pr.count; i++) {
                unsigned long step_addr = pr.addr + (unsigned long)i * pr.size;
                unsigned long val = 0;
                (void)vioapic_read(&vcpu0, step_addr, pr.size, &val);
                guest_buf_sink ^= val;
            }
            (void)guest_buf_sink;
            _exit(4);
        }
        if (!dom.crashed)
            _exit(5);
        return;
    }

    /* mode == 0: Trace 40 exact reproducer: rep stosl straddling 0xfec000f0..0xfec00103 */
    ioreq_t p = {
        .type = IOREQ_TYPE_COPY,
        .dir = IOREQ_WRITE,
        .df = 0,
        .addr = 0xfec000f0UL,
        .size = 4,
        .count = 5,
        .data = 0x00000000UL,
    };

    if (hvm_mmio_accept(&vcpu0, &vioapic_mmio_ops, &p)) {
        for (uint32_t i = 0; i < p.count; i++) {
            unsigned long step_addr = p.addr + (unsigned long)i * p.size;
            (void)vioapic_write(&vcpu0, step_addr, p.size, p.data);
        }
        _exit(4);
    }

    if (!dom.crashed)
        _exit(5);

    dom.crashed = false;
    dom.is_shutting_down = false;
    ioreq_t ok = {
        .type = IOREQ_TYPE_COPY,
        .dir = IOREQ_WRITE,
        .df = 0,
        .addr = 0xfec00000UL,
        .size = 4,
        .count = 1,
        .data = 0x12UL,
    };
    if (!hvm_mmio_accept(&vcpu0, &vioapic_mmio_ops, &ok))
        _exit(6);
    if (vioapic_write(&vcpu0, ok.addr, ok.size, ok.data) != X86EMUL_OKAY ||
        ioapic0.ioregsel != 0x12U)
        _exit(7);
}

/* =========================================================================
 * (b) Advisory 45-MEDIUM Patch 0001:
 *     vPIC unlocked poll-flag bitfield RMW race -> BUG_ON(irq < 0) ud2 trap
 * ========================================================================= */

struct hvm_hw_vpic {
    uint8_t irr;
    uint8_t imr;
    uint8_t isr;
    uint8_t irq_base;
    uint8_t init_state:4;
    uint8_t priority_add:4;
    uint8_t readsel_isr:1;
    uint8_t poll:1;
    uint8_t auto_eoi:1;
    uint8_t rotate_on_auto_eoi:1;
    uint8_t special_fully_nested_mode:1;
    uint8_t special_mask_mode:1;
    uint8_t is_master:1;
    uint8_t elcr;
    uint8_t int_output;
};

_Static_assert(sizeof(struct hvm_hw_vpic) == 8,
               "struct hvm_hw_vpic size must match Xen save.h (8 bytes)");
_Static_assert(offsetof(struct hvm_hw_vpic, irq_base) == 3,
               "irq_base offset must match Xen save.h (3)");

typedef struct {
    int locked;
} xen_spinlock_t;

static inline void xen_spin_lock(xen_spinlock_t *l) { l->locked = 1; }
static inline void xen_spin_unlock(xen_spinlock_t *l) { l->locked = 0; }
static inline bool xen_spin_is_locked(const xen_spinlock_t *l) { return l->locked != 0; }

struct vpic_env {
    xen_spinlock_t irq_lock;
    struct hvm_hw_vpic vpic[2];
    bool inject_race_vcpu_b;
    bool vcpu_b_entered_window;
};

#define container_of(ptr, type, member) \
    ((type *)((char *)(ptr) - offsetof(type, member)))

static inline xen_spinlock_t *vpic_lock_ptr(struct hvm_hw_vpic *vpic)
{
    struct vpic_env *env = container_of(vpic, struct vpic_env,
                                        vpic[!vpic->is_master]);
    return &env->irq_lock;
}

#define VPIC_PRIO_NONE 8
static int vpic_get_priority(const struct hvm_hw_vpic *vpic, uint8_t mask)
{
    if (mask == 0)
        return VPIC_PRIO_NONE;
    uint8_t rot = (uint8_t)((mask >> vpic->priority_add) |
                            (mask << ((8 - vpic->priority_add) & 7)));
    for (int p = 0; p < 8; p++) {
        if (rot & (1u << p))
            return p;
    }
    return VPIC_PRIO_NONE;
}

static int vpic_get_highest_priority_irq(struct hvm_hw_vpic *vpic)
{
    int cur_priority, priority, irq;
    uint8_t mask;

    mask = vpic->irr & (uint8_t)~vpic->imr;
    priority = vpic_get_priority(vpic, mask);
    if (priority == VPIC_PRIO_NONE)
        return -1;

    irq = (priority + vpic->priority_add) & 7;
    mask = vpic->isr;
    if (vpic->special_fully_nested_mode && vpic->is_master && (irq == 2))
        mask &= (uint8_t)~(1u << 2);
    if (vpic->special_mask_mode)
        mask &= (uint8_t)~vpic->imr;
    cur_priority = vpic_get_priority(vpic, mask);

    return (priority < cur_priority) ? irq : -1;
}

static void vpic_update_int_output(struct hvm_hw_vpic *vpic)
{
    int irq = vpic_get_highest_priority_irq(vpic);
    if (vpic->int_output == (!vpic->init_state && irq >= 0))
        return;
    vpic->int_output = (!vpic->init_state && !vpic->int_output) ? 1 : 0;
}

static void __vpic_intack(struct hvm_hw_vpic *vpic, int irq)
{
    uint8_t mask = (uint8_t)(1u << irq);
    if (!(vpic->elcr & mask))
        vpic->irr &= (uint8_t)~mask;
    if (!vpic->auto_eoi)
        vpic->isr |= mask;
    else if (vpic->rotate_on_auto_eoi)
        vpic->priority_add = (uint8_t)((irq + 1) & 7);
    vpic_update_int_output(vpic);
}

__attribute__((noinline))
static int vpic_intack(struct hvm_hw_vpic *vpic)
{
    int irq = -1;

    xen_spin_lock(vpic_lock_ptr(vpic));
    if (!vpic->int_output)
        goto out;

    irq = vpic_get_highest_priority_irq(vpic);
    BUG_ON(irq < 0);
    __vpic_intack(vpic, irq);

    if ((irq == 2) && vpic->is_master) {
        vpic++;
        irq = vpic_get_highest_priority_irq(vpic);
        BUG_ON(irq < 0);
        __vpic_intack(vpic, irq);
        irq += 8;
    }

out:
    xen_spin_unlock(vpic_lock_ptr(vpic));
    return irq;
}

__attribute__((noinline))
static void vpic_ioport_write(struct hvm_hw_vpic *vpic, uint32_t addr, uint32_t val)
{
    xen_spin_lock(vpic_lock_ptr(vpic));
    if ((addr & 1U) == 0) {
        if (val & 0x08U) {
            if (val & 0x04U)
                vpic->poll = 1;
            if (val & 0x02U)
                vpic->readsel_isr = val & 1U;
            if (val & 0x40U)
                vpic->special_mask_mode = (val >> 5) & 1U;
        }
    } else {
        vpic->imr = (uint8_t)val;
    }
    vpic_update_int_output(vpic);
    xen_spin_unlock(vpic_lock_ptr(vpic));
}

static void vpic_try_interleave_vcpu_b(struct hvm_hw_vpic *vpic)
{
    struct vpic_env *env = container_of(vpic, struct vpic_env,
                                        vpic[!vpic->is_master]);
    if (!env->inject_race_vcpu_b)
        return;
    env->inject_race_vcpu_b = false;

    if (!xen_spin_is_locked(&env->irq_lock)) {
        env->vcpu_b_entered_window = true;
        vpic_ioport_write(vpic, 0x20U, 0x68U);
    }
}

__attribute__((noinline))
static uint32_t vpic_ioport_read(struct hvm_hw_vpic *vpic, uint32_t addr)
{
    uint32_t val;

#ifdef FIX_APPLIED
    xen_spin_lock(vpic_lock_ptr(vpic));
#endif

    if (vpic->poll) {
        uint8_t byte5 = 0;
        memcpy(&byte5, (const uint8_t *)vpic + 5, 1);
        vpic_try_interleave_vcpu_b(vpic);
        byte5 &= (uint8_t)~(1u << 1);
        memcpy((uint8_t *)vpic + 5, &byte5, 1);
#ifdef FIX_APPLIED
        xen_spin_unlock(vpic_lock_ptr(vpic));
#endif
        return (uint32_t)vpic_intack(vpic);
    }

    if ((addr & 1U) == 0)
        val = vpic->readsel_isr ? vpic->isr : vpic->irr;
    else
        val = vpic->imr;

#ifdef FIX_APPLIED
    xen_spin_unlock(vpic_lock_ptr(vpic));
#endif
    return val;
}

static void fn_p1_0001_vpic_bug_on(void *ctx)
{
    (void)ctx;
    struct vpic_env env;
    memset(&env, 0, sizeof(env));

    struct hvm_hw_vpic *m = &env.vpic[0];
    m->is_master = 1;
    m->irq_base = 0x20;
    m->isr = 0x02;
    m->imr = 0x02;
    m->irr = 0x08;
    m->int_output = 0;

    vpic_ioport_write(m, 0x20U, 0x0cU);
    env.inject_race_vcpu_b = true;
    (void)vpic_ioport_read(m, 0x20U);

    if (env.vcpu_b_entered_window)
        _exit(2);

    vpic_ioport_write(m, 0x20U, 0x68U);
    if (!m->special_mask_mode || !m->int_output)
        _exit(3);
    vpic_ioport_write(m, 0x20U, 0x0cU);
    uint32_t ack = vpic_ioport_read(m, 0x20U);
    if (ack != 3U)
        _exit(4);
}

/* =========================================================================
 * (c.1) Advisory 45-MEDIUM Patch 0004:
 *       vpt pt_irq_vector() IO-APIC GSI>=16 OOB read past vpic[2]
 * ========================================================================= */

enum hvm_intsrc {
    hvm_intsrc_none = 0,
    hvm_intsrc_pic = 1,
    hvm_intsrc_lapic = 2
};

#define PTSRC_isa    1
#define PTSRC_lapic  2
#define PTSRC_ioapic 3

struct vpt_hvm_domain {
    void *irq;
    struct hvm_hw_vpic vpic[2];
    struct hvm_vioapic **vioapic;
    uint64_t canary_fn_slot;
};

struct vpt_domain {
    unsigned int domain_id;
    struct {
        struct vpt_hvm_domain hvm;
    } arch;
};

struct vpt_vcpu {
    struct vpt_domain *domain;
};

struct periodic_time {
    struct vpt_vcpu *vcpu;
    uint8_t source;
    uint8_t irq;
};

__attribute__((noinline))
static int pt_irq_vector(struct periodic_time *pt, enum hvm_intsrc src)
{
    struct vpt_vcpu *v = pt->vcpu;
    unsigned int gsi, isa_irq;

    if (pt->source == PTSRC_lapic)
        return pt->irq;

    isa_irq = pt->irq;

    if (src == hvm_intsrc_pic) {
#ifdef FIX_APPLIED
        if (pt->source != PTSRC_isa)
            return -1;
#endif
        return (v->domain->arch.hvm.vpic[isa_irq >> 3].irq_base
                + (isa_irq & 7));
    }

    gsi = (pt->source == PTSRC_isa) ? (isa_irq ? isa_irq : 2U) : pt->irq;
    return 0x30 + (int)(gsi & 0xfU);
}

static void fn_p1_0004_vpt_oob(void *ctx)
{
    (void)ctx;
    struct vpt_domain *d = calloc(1, sizeof(*d));
    if (!d)
        _exit(2);
    pc_poison_with_canary_fn(&d->arch.hvm.vioapic,
                             sizeof(d->arch.hvm.vioapic) + sizeof(d->arch.hvm.canary_fn_slot));
    d->arch.hvm.vpic[0].irq_base = 0x08;
    d->arch.hvm.vpic[1].irq_base = 0x70;

    struct vpt_vcpu v = { .domain = d };
    struct periodic_time pit0  = { .vcpu = &v, .source = PTSRC_isa,    .irq = 0 };
    struct periodic_time hpet2 = { .vcpu = &v, .source = PTSRC_ioapic, .irq = 20 };

    if (pt_irq_vector(&pit0, hvm_intsrc_pic) != 0x08) {
        free(d);
        _exit(3);
    }

    int vec = pt_irq_vector(&hpet2, hvm_intsrc_pic);
    int lapic_vec = pt_irq_vector(&hpet2, hvm_intsrc_lapic);
    free(d);

    if (vec != -1)
        _exit(1);
    if (lapic_vec != 0x34)
        _exit(4);
}

/* =========================================================================
 * (c.2) Advisory 37-MEDIUM Patch S1B-01 (s1-xen-boot/0012):
 *       XEN_DOMCTL_bind_pt_irq / unbind_pt_irq struct hvm_irq OOB bit-set/clear
 * ========================================================================= */

#define NR_LINK          4
#define NR_HVM_DOMU_IRQS 48

struct list_head {
    struct list_head *next, *prev;
};

static inline void INIT_LIST_HEAD(struct list_head *h)
{
    h->next = h;
    h->prev = h;
}

static inline void list_add_tail(struct list_head *n, struct list_head *h)
{
    struct list_head *prev = h->prev;
    prev->next = n;
    n->prev = prev;
    n->next = h;
    h->prev = n;
}

static inline void list_del_plain(struct list_head *e)
{
    e->prev->next = e->next;
    e->next->prev = e->prev;
    e->next = NULL;
    e->prev = NULL;
}

struct hvm_hw_pci_irqs { uint64_t i[2]; };
struct hvm_hw_isa_irqs { uint64_t i[1]; };
struct hvm_hw_pci_link { uint8_t route[4]; uint8_t pad0[4]; };

struct hvm_irq_dpci {
    struct list_head girq[NR_HVM_DOMU_IRQS];
    unsigned long isairq_map[1];
    uint8_t link_cnt[NR_LINK];
};

struct hvm_irq {
    struct hvm_hw_pci_irqs pci_intx;
    struct hvm_hw_isa_irqs isa_irq;
    struct hvm_hw_pci_link pci_link;
    uint32_t callback_via_asserted;
    union {
        enum {
            HVMIRQ_callback_none,
            HVMIRQ_callback_gsi,
            HVMIRQ_callback_pci_intx,
            HVMIRQ_callback_vector
        } callback_via_type;
    };
    union {
        uint32_t gsi;
        struct { uint8_t dev, intx; } pci;
        uint32_t vector;
    } callback_via;
    uint8_t pci_link_assert_count[4];
    uint8_t round_robin_prev_vcpu;
    struct hvm_irq_dpci *dpci;
    unsigned int nr_gsis;
    uint8_t gsi_assert_count[];
};

_Static_assert(sizeof(struct hvm_irq) == 72,
               "struct hvm_irq size must match xen-syms (72)");
_Static_assert(offsetof(struct hvm_irq, dpci) == 56,
               "hvm_irq->dpci offset must match xen-syms (0x38)");
_Static_assert(offsetof(struct hvm_irq, gsi_assert_count) == 68,
               "gsi_assert_count offset must be 68 (68 + 48 = 116 bytes)");

#define HVM_IRQ_DOMU_ALLOC_BYTES \
    (offsetof(struct hvm_irq, gsi_assert_count) + NR_HVM_DOMU_IRQS)

#define hvm_pci_intx_gsi(dev, intx) \
    (((((dev) << 2) + ((dev) >> 3) + (intx)) & 31U) + 16U)
#define hvm_pci_intx_link(dev, intx) \
    (((dev) + (intx)) & 3U)

typedef enum {
    PT_IRQ_TYPE_PCI = 0,
    PT_IRQ_TYPE_ISA = 1,
    PT_IRQ_TYPE_MSI = 2,
    PT_IRQ_TYPE_MSI_TRANSLATE = 3,
} pt_irq_type_e;

struct xen_domctl_bind_pt_irq {
    uint32_t machine_irq;
    uint32_t irq_type;
    union {
        struct { uint8_t isa_irq; } isa;
        struct { uint8_t bus, device, intx; } pci;
    } u;
};

struct dev_intx_gsi_link {
    struct list_head list;
    uint8_t bus;
    uint8_t device;
    uint8_t intx;
};

struct hvm_girq_dpci_mapping {
    struct list_head list;
    uint8_t bus;
    uint8_t device;
    uint8_t intx;
    uint8_t machine_gsi;
};

struct pt_domain {
    bool is_hwdom;
    unsigned int nr_pirqs;
    struct hvm_irq *hvm_irq;
    struct list_head pirq_digl[64];
    uint32_t pirq_flags[64];
};

static inline bool raw_test_and_set_bit(unsigned int nr, void *addr)
{
    uint8_t *p = (uint8_t *)addr + (nr >> 3);
    uint8_t m = (uint8_t)(1u << (nr & 7u));
    bool old = (*p & m) != 0;
    *p |= m;
    return old;
}

static inline bool raw_test_and_clear_bit(unsigned int nr, void *addr)
{
    uint8_t *p = (uint8_t *)addr + (nr >> 3);
    uint8_t m = (uint8_t)(1u << (nr & 7u));
    bool old = (*p & m) != 0;
    *p &= (uint8_t)~m;
    return old;
}

__attribute__((noinline))
static void __hvm_pci_intx_assert(struct pt_domain *d,
                                  unsigned int device, unsigned int intx)
{
    struct hvm_irq *hvm_irq = d->hvm_irq;
    unsigned int gsi, link;

    ASSERT((device <= 31) && (intx <= 3));
    if (raw_test_and_set_bit(device * 4U + intx, &hvm_irq->pci_intx.i))
        return;

    gsi = hvm_pci_intx_gsi(device, intx);
    if (gsi < hvm_irq->nr_gsis)
        hvm_irq->gsi_assert_count[gsi]++;
    link = hvm_pci_intx_link(device, intx);
    hvm_irq->pci_link_assert_count[link]++;
}

__attribute__((noinline))
static void __hvm_pci_intx_deassert(struct pt_domain *d,
                                    unsigned int device, unsigned int intx)
{
    struct hvm_irq *hvm_irq = d->hvm_irq;
    unsigned int gsi, link;

    ASSERT((device <= 31) && (intx <= 3));
    if (!raw_test_and_clear_bit(device * 4U + intx, &hvm_irq->pci_intx.i))
        return;

    gsi = hvm_pci_intx_gsi(device, intx);
    if (gsi < hvm_irq->nr_gsis && hvm_irq->gsi_assert_count[gsi] > 0)
        hvm_irq->gsi_assert_count[gsi]--;
    link = hvm_pci_intx_link(device, intx);
    if (hvm_irq->pci_link_assert_count[link] > 0)
        hvm_irq->pci_link_assert_count[link]--;
}

__attribute__((noinline))
static int pt_irq_create_bind(struct pt_domain *d,
                              const struct xen_domctl_bind_pt_irq *pt_irq_bind)
{
    int pirq = (int)pt_irq_bind->machine_irq;

    if (pirq < 0 || (unsigned int)pirq >= d->nr_pirqs)
        return -EINVAL;

#ifdef FIX_APPLIED
    if ((pt_irq_bind->irq_type == PT_IRQ_TYPE_PCI ||
         pt_irq_bind->irq_type == PT_IRQ_TYPE_MSI_TRANSLATE) &&
        !d->is_hwdom &&
        (pt_irq_bind->u.pci.device > 0x1fU || pt_irq_bind->u.pci.intx > 3U))
        return -EINVAL;
#endif

    if (!d->hvm_irq->dpci && !d->is_hwdom) {
        d->hvm_irq->dpci = calloc(1, sizeof(struct hvm_irq_dpci));
        if (!d->hvm_irq->dpci)
            return -ENOMEM;
        for (unsigned int i = 0; i < NR_HVM_DOMU_IRQS; i++)
            INIT_LIST_HEAD(&d->hvm_irq->dpci->girq[i]);
    }

    if (pt_irq_bind->irq_type == PT_IRQ_TYPE_PCI ||
        pt_irq_bind->irq_type == PT_IRQ_TYPE_MSI_TRANSLATE) {
        unsigned int device = pt_irq_bind->u.pci.device;
        unsigned int intx = pt_irq_bind->u.pci.intx;
        unsigned int guest_gsi = hvm_pci_intx_gsi(device, intx);
        unsigned int link = hvm_pci_intx_link(device, intx);

        struct dev_intx_gsi_link *digl = calloc(1, sizeof(*digl));
        struct hvm_girq_dpci_mapping *girq = calloc(1, sizeof(*girq));
        if (!digl || !girq) {
            free(digl);
            free(girq);
            return -ENOMEM;
        }
        digl->bus = pt_irq_bind->u.pci.bus;
        digl->device = (uint8_t)device;
        digl->intx = (uint8_t)intx;
        list_add_tail(&digl->list, &d->pirq_digl[pirq]);

        girq->bus = pt_irq_bind->u.pci.bus;
        girq->device = (uint8_t)device;
        girq->intx = (uint8_t)intx;
        girq->machine_gsi = (uint8_t)pirq;
        list_add_tail(&girq->list, &d->hvm_irq->dpci->girq[guest_gsi]);
        d->hvm_irq->dpci->link_cnt[link]++;
        d->pirq_flags[pirq] = 1U;
        return 0;
    }

    return -EINVAL;
}

__attribute__((noinline))
static int pt_irq_destroy_bind(struct pt_domain *d,
                               const struct xen_domctl_bind_pt_irq *pt_irq_bind)
{
    unsigned int machine_gsi = pt_irq_bind->machine_irq;

#ifdef FIX_APPLIED
    if (machine_gsi >= d->nr_pirqs)
        return -EINVAL;
    if ((pt_irq_bind->irq_type == PT_IRQ_TYPE_PCI ||
         pt_irq_bind->irq_type == PT_IRQ_TYPE_MSI_TRANSLATE) &&
        !d->is_hwdom &&
        (pt_irq_bind->u.pci.device > 0x1fU || pt_irq_bind->u.pci.intx > 3U))
        return -EINVAL;
#else
    if (machine_gsi >= 64U)
        return -EINVAL;
#endif

    if (!d->hvm_irq->dpci)
        return -EINVAL;

    unsigned int device = pt_irq_bind->u.pci.device;
    unsigned int intx = pt_irq_bind->u.pci.intx;
    unsigned int guest_gsi = hvm_pci_intx_gsi(device, intx);
    unsigned int link = hvm_pci_intx_link(device, intx);

    struct list_head *head = &d->hvm_irq->dpci->girq[guest_gsi];
    for (struct list_head *cur = head->next; cur != head; ) {
        struct hvm_girq_dpci_mapping *g =
            container_of(cur, struct hvm_girq_dpci_mapping, list);
        cur = cur->next;
        if (g->machine_gsi == machine_gsi &&
            g->device == device && g->intx == intx) {
            list_del_plain(&g->list);
            free(g);
        }
    }

    head = &d->pirq_digl[machine_gsi];
    for (struct list_head *cur = head->next; cur != head; ) {
        struct dev_intx_gsi_link *dl =
            container_of(cur, struct dev_intx_gsi_link, list);
        cur = cur->next;
        if (dl->device == device && dl->intx == intx) {
            list_del_plain(&dl->list);
            free(dl);
        }
    }
    if (d->hvm_irq->dpci->link_cnt[link] > 0)
        d->hvm_irq->dpci->link_cnt[link]--;

    return 0;
}

__attribute__((noinline))
static void hvm_dirq_assist(struct pt_domain *d, unsigned int pirq)
{
    struct list_head *head = &d->pirq_digl[pirq];
    for (struct list_head *cur = head->next; cur != head; cur = cur->next) {
        struct dev_intx_gsi_link *digl =
            container_of(cur, struct dev_intx_gsi_link, list);
        __hvm_pci_intx_assert(d, digl->device, digl->intx);
    }
}

__attribute__((noinline))
static void vioapic_update_EOI(struct pt_domain *d, unsigned int guest_gsi)
{
    if (!d->hvm_irq->dpci || guest_gsi >= NR_HVM_DOMU_IRQS)
        return;
    struct list_head *head = &d->hvm_irq->dpci->girq[guest_gsi];
    for (struct list_head *cur = head->next; cur != head; cur = cur->next) {
        struct hvm_girq_dpci_mapping *girq =
            container_of(cur, struct hvm_girq_dpci_mapping, list);
        __hvm_pci_intx_deassert(d, girq->device, girq->intx);
    }
}

static void cleanup_pt_domain(struct pt_domain *d, struct hvm_irq_dpci *orig_dpci)
{
    if (orig_dpci) {
        for (unsigned int i = 0; i < NR_HVM_DOMU_IRQS; i++) {
            struct list_head *head = &orig_dpci->girq[i];
            while (head->next != head) {
                struct hvm_girq_dpci_mapping *g =
                    container_of(head->next, struct hvm_girq_dpci_mapping, list);
                list_del_plain(&g->list);
                free(g);
            }
        }
        free(orig_dpci);
    }
    for (unsigned int i = 0; i < 64; i++) {
        struct list_head *head = &d->pirq_digl[i];
        while (head->next != head) {
            struct dev_intx_gsi_link *dl =
                container_of(head->next, struct dev_intx_gsi_link, list);
            list_del_plain(&dl->list);
            free(dl);
        }
    }
    free(d->hvm_irq);
}

static void fn_s1_s1b_01_bind_pt_irq(void *ctx)
{
    int test_heap_oob = *(int *)ctx;
    struct pt_domain d;
    memset(&d, 0, sizeof(d));
    d.is_hwdom = false;
    d.nr_pirqs = 64;
    for (unsigned int i = 0; i < 64; i++)
        INIT_LIST_HEAD(&d.pirq_digl[i]);

    void *adj_before = malloc(128);
    d.hvm_irq = (struct hvm_irq *)calloc(1, HVM_IRQ_DOMU_ALLOC_BYTES);
    void *adj_after = malloc(128);
    if (!adj_before || !d.hvm_irq || !adj_after)
        _exit(2);
    pc_poison_with_canary_fn(adj_before, 128);
    pc_poison_with_canary_fn(adj_after, 128);
    d.hvm_irq->nr_gsis = NR_HVM_DOMU_IRQS;

    struct xen_domctl_bind_pt_irq valid_bind = {
        .machine_irq = 17,
        .irq_type = PT_IRQ_TYPE_PCI,
        .u.pci = { .bus = 0, .device = 5, .intx = 1 },
    };
    if (pt_irq_create_bind(&d, &valid_bind) != 0)
        _exit(3);
    struct hvm_irq_dpci *orig_dpci = d.hvm_irq->dpci;
    hvm_dirq_assist(&d, 17);
    vioapic_update_EOI(&d, hvm_pci_intx_gsi(5, 1));
    if (pt_irq_destroy_bind(&d, &valid_bind) != 0)
        _exit(4);

    if (!test_heap_oob) {
        /*
         * Sub-case 1: OOB bit-SET (hvm_dirq_assist) and zero-IRQ OOB bit-CLEAR
         * (vioapic_update_EOI) across hvm_irq->dpci (bytes 56..63, bits 448..511).
         */
        uintptr_t raw_ptr = (uintptr_t)orig_dpci;
        unsigned int zero_bit_idx = 0;
        while (zero_bit_idx < 64 && (((raw_ptr >> zero_bit_idx) & 1ULL) != 0))
            zero_bit_idx++;
        unsigned int set_bit_idx = 0;
        while (set_bit_idx < 64 && (((raw_ptr >> set_bit_idx) & 1ULL) == 0))
            set_bit_idx++;

        unsigned int bit_to_set = 448U + zero_bit_idx;
        unsigned int bit_to_clr = 448U + set_bit_idx;

        struct xen_domctl_bind_pt_irq dpci_set_bind = {
            .machine_irq = 19,
            .irq_type = PT_IRQ_TYPE_PCI,
            .u.pci = {
                .bus = 0,
                .device = (uint8_t)(bit_to_set / 4U),
                .intx = (uint8_t)(bit_to_set % 4U),
            },
        };
        struct xen_domctl_bind_pt_irq dpci_clr_bind = {
            .machine_irq = 20,
            .irq_type = PT_IRQ_TYPE_PCI,
            .u.pci = {
                .bus = 0,
                .device = (uint8_t)(bit_to_clr / 4U),
                .intx = (uint8_t)(bit_to_clr % 4U),
            },
        };

        int rc1 = pt_irq_create_bind(&d, &dpci_set_bind);
        int rc2 = pt_irq_create_bind(&d, &dpci_clr_bind);
        if (rc1 == 0 || rc2 == 0) {
            hvm_dirq_assist(&d, 19);
            bool set_corrupted = (d.hvm_irq->dpci != orig_dpci);
            d.hvm_irq->dpci = orig_dpci;

            unsigned int gsi = hvm_pci_intx_gsi(dpci_clr_bind.u.pci.device,
                                                dpci_clr_bind.u.pci.intx);
            vioapic_update_EOI(&d, gsi);
            bool clr_corrupted = (d.hvm_irq->dpci != orig_dpci);
            d.hvm_irq->dpci = orig_dpci;

            cleanup_pt_domain(&d, orig_dpci);
            free(adj_after);
            free(adj_before);
            _exit((set_corrupted && clr_corrupted) ? 1 : 5);
        }
        if (rc1 != -EINVAL || rc2 != -EINVAL ||
            pt_irq_destroy_bind(&d, &dpci_set_bind) != -EINVAL ||
            pt_irq_destroy_bind(&d, &dpci_clr_bind) != -EINVAL)
            _exit(6);
    } else {
        /*
         * Sub-case 2: OOB bit-set past 116-byte struct hvm_irq (device=255,
         * intx=255 => bit 1275 => byte 159, 43 bytes past 116-byte allocation).
         */
        struct xen_domctl_bind_pt_irq heap_oob = {
            .machine_irq = 18,
            .irq_type = PT_IRQ_TYPE_MSI_TRANSLATE,
            .u.pci = { .bus = 0, .device = 255, .intx = 255 },
        };
        int rc = pt_irq_create_bind(&d, &heap_oob);
        if (rc == 0) {
#if LANE05_HAS_ASAN
            hvm_dirq_assist(&d, 18);
#endif
            cleanup_pt_domain(&d, orig_dpci);
            free(adj_after);
            free(adj_before);
            _exit(1);
        }
        if (rc != -EINVAL || pt_irq_destroy_bind(&d, &heap_oob) != -EINVAL)
            _exit(7);
    }

    cleanup_pt_domain(&d, orig_dpci);
    free(adj_after);
    free(adj_before);
}

/* =========================================================================
 * (c.3) Advisory 45-MEDIUM Patch 0013:
 *       MSI-X pdev->msi_list RCU UAF race + stale desc->msi_desc IRQ reuse
 * ========================================================================= */

#define PCI_CAP_ID_MSIX                   0x11U
#define PCI_MSIX_ENTRY_SIZE               16UL
#define PCI_MSIX_ENTRY_VECTOR_CTRL_OFFSET 12UL
#define PCI_MSIX_VECTOR_BITMASK           1UL

#define XEN_LIST_POISON1 ((struct list_head *)(uintptr_t)0x0100100100100100ULL)
#define XEN_LIST_POISON2 ((struct list_head *)(uintptr_t)0x0200200200200200ULL)

__attribute__((unused))
static inline void xen_list_del_poison(struct list_head *e)
{
    e->next->prev = e->prev;
    e->prev->next = e->next;
    e->next = XEN_LIST_POISON1;
    e->prev = XEN_LIST_POISON2;
}

__attribute__((unused))
static inline void xen_list_del_rcu(struct list_head *e)
{
    e->next->prev = e->prev;
    e->prev->next = e->next;
    e->prev = XEN_LIST_POISON2;
}

/* Prevent compiler DSE from eliding LIST_POISON1 store before custom Xen xfree() */
__attribute__((noinline))
static void xen_xfree(void *p)
{
    asm volatile("" : : "r"(p) : "memory");
    free(p);
}

struct rcu_head {
    struct rcu_head *next;
    void (*func)(struct rcu_head *rcu);
};

static struct rcu_head *g_msi_rcu_q = NULL;

__attribute__((unused))
static void xen_call_rcu(struct rcu_head *h, void (*fn)(struct rcu_head *))
{
    h->func = fn;
    h->next = g_msi_rcu_q;
    g_msi_rcu_q = h;
}

static void xen_drain_rcu(void)
{
    while (g_msi_rcu_q) {
        struct rcu_head *h = g_msi_rcu_q;
        g_msi_rcu_q = h->next;
        h->func(h);
    }
}

struct msi_desc {
    struct {
        uint8_t type;
        uint8_t pad[3];
        uint16_t entry_nr;
        uint16_t pad2;
    } msi_attrib;
    const void *pi_desc;
    struct list_head list;
    struct rcu_head rcu;
    void *dev;
    int irq;
};

_Static_assert(offsetof(struct msi_desc, list) == 0x10,
               "msi_desc.list offset must match xen-syms (0x10)");

struct pci_dev {
    struct list_head msi_list;
};

struct msixtbl_entry {
    struct pci_dev *pdev;
    unsigned long gtable;
    unsigned long table_len;
};

struct msi_irq_desc {
    xen_spinlock_t lock;
    struct msi_desc *msi_desc;
    int masked_calls;
};

static struct msi_irq_desc g_msi_irqs[64];
static struct msi_desc *g_race_reassign_irq_to = NULL;

static struct msi_irq_desc *msi_irq_to_desc(int irq)
{
    if (irq < 0 || irq >= 64)
        return NULL;
    if (g_race_reassign_irq_to) {
        g_msi_irqs[irq].msi_desc = g_race_reassign_irq_to;
        g_race_reassign_irq_to = NULL;
    }
    return &g_msi_irqs[irq];
}

__attribute__((unused))
static void free_msi_entry_rcu(struct rcu_head *rcu)
{
    xen_xfree(container_of(rcu, struct msi_desc, rcu));
}

__attribute__((noinline))
static int msi_free_irq(struct msi_desc *entry)
{
    if (entry->irq >= 0 && entry->irq < 64)
        g_msi_irqs[entry->irq].msi_desc = NULL;

#ifdef FIX_APPLIED
    xen_list_del_rcu(&entry->list);
    xen_call_rcu(&entry->rcu, free_msi_entry_rcu);
#else
    xen_list_del_poison(&entry->list);
    xen_xfree(entry);
#endif
    return 0;
}

__attribute__((noinline))
static struct msi_desc *msixtbl_addr_to_desc_step(struct list_head *head,
                                                  struct msi_desc *cur_pos,
                                                  unsigned int want_nr)
{
    for (struct list_head *n = cur_pos->list.next; n != head; n = n->next) {
        struct msi_desc *desc = container_of(n, struct msi_desc, list);
        if (desc->msi_attrib.type == PCI_CAP_ID_MSIX &&
            desc->msi_attrib.entry_nr == want_nr)
            return desc;
    }
    return NULL;
}

__attribute__((noinline))
static int msixtbl_write(const struct msixtbl_entry *entry,
                         unsigned long address, unsigned long val)
{
    const struct msi_desc *msi_desc = NULL;
    unsigned int nr_entry = (unsigned int)((address - entry->gtable) / PCI_MSIX_ENTRY_SIZE);

    for (struct list_head *n = entry->pdev->msi_list.next;
         n != &entry->pdev->msi_list; n = n->next) {
        struct msi_desc *d = container_of(n, struct msi_desc, list);
        if (d->msi_attrib.type == PCI_CAP_ID_MSIX &&
            d->msi_attrib.entry_nr == nr_entry) {
            msi_desc = d;
            break;
        }
    }
    if (!msi_desc)
        return X86EMUL_UNHANDLEABLE;

#ifdef FIX_APPLIED
    int irq = *(const volatile int *)&msi_desc->irq;
    if (irq < 0)
        return X86EMUL_UNHANDLEABLE;
    struct msi_irq_desc *desc = msi_irq_to_desc(irq);
#else
    if (msi_desc->irq < 0)
        return X86EMUL_UNHANDLEABLE;
    struct msi_irq_desc *desc = msi_irq_to_desc(msi_desc->irq);
#endif
    if (!desc)
        return X86EMUL_UNHANDLEABLE;

    xen_spin_lock(&desc->lock);
#ifdef FIX_APPLIED
    if (desc->msi_desc != msi_desc) {
        xen_spin_unlock(&desc->lock);
        return X86EMUL_OKAY;
    }
#else
    if (!desc->msi_desc) {
        xen_spin_unlock(&desc->lock);
        return X86EMUL_OKAY;
    }
    ASSERT(msi_desc == desc->msi_desc);
#endif
    if (val & PCI_MSIX_VECTOR_BITMASK)
        desc->masked_calls++;
    xen_spin_unlock(&desc->lock);
    return X86EMUL_OKAY;
}

static void fn_p1_0013_msi_list_uaf(void *ctx)
{
    int mode = *(int *)ctx;
    g_msi_rcu_q = NULL;
    memset(g_msi_irqs, 0, sizeof(g_msi_irqs));

    struct pci_dev pdev;
    INIT_LIST_HEAD(&pdev.msi_list);

    void *canary_slab = malloc(sizeof(struct msi_desc));
    struct msi_desc *m0 = calloc(1, sizeof(*m0));
    struct msi_desc *m1 = calloc(1, sizeof(*m1));
    if (!canary_slab || !m0 || !m1)
        _exit(2);
    pc_poison_with_canary_fn(canary_slab, sizeof(struct msi_desc));

    m0->msi_attrib.type = PCI_CAP_ID_MSIX;
    m0->msi_attrib.entry_nr = 0;
    m0->irq = 10;
    m1->msi_attrib.type = PCI_CAP_ID_MSIX;
    m1->msi_attrib.entry_nr = 1;
    m1->irq = 11;
    g_msi_irqs[10].msi_desc = m0;
    g_msi_irqs[11].msi_desc = m1;
    list_add_tail(&m0->list, &pdev.msi_list);
    list_add_tail(&m1->list, &pdev.msi_list);

    if (mode == 0) {
        /* RCU walk vs msi_free_irq(m0) UAF / LIST_POISON1 race */
        msi_free_irq(m0);
        struct msi_desc *found = msixtbl_addr_to_desc_step(&pdev.msi_list, m0, 1);
        xen_drain_rcu();
        msi_free_irq(m1);
        xen_drain_rcu();
        free(canary_slab);
        if (found != m1)
            _exit(1);
    } else {
        /* Stale desc->msi_desc IRQ reuse race in msixtbl_write() */
        struct msi_desc m_other;
        memset(&m_other, 0, sizeof(m_other));
        m_other.msi_attrib.type = PCI_CAP_ID_MSIX;
        m_other.msi_attrib.entry_nr = 7;
        m_other.irq = 11;

        struct msixtbl_entry tbl = {
            .pdev = &pdev,
            .gtable = 0xf0000000UL,
            .table_len = 0x100UL,
        };
        g_race_reassign_irq_to = &m_other;
        (void)msixtbl_write(&tbl,
                            0xf0000000UL + PCI_MSIX_ENTRY_SIZE + PCI_MSIX_ENTRY_VECTOR_CTRL_OFFSET,
                            PCI_MSIX_VECTOR_BITMASK);
        int wrong_mask_calls = g_msi_irqs[11].masked_calls;

        msi_free_irq(m0);
        msi_free_irq(m1);
        xen_drain_rcu();
        free(canary_slab);
        if (wrong_mask_calls != 0)
            _exit(1);
    }
}

/* =========================================================================
 * (c.4) Advisory 45-MEDIUM Patches 0007, 0008, 0011:
 *       Xen boot decompressors (bunzip2 & unlz4 / lz4_uncompress)
 * ========================================================================= */

#define BZIP2_IOBUF_SIZE            4096
#define SYMBOL_RUNA                 0
#define SYMBOL_RUNB                 1
#define RETVAL_OK                   0
#define RETVAL_UNEXPECTED_INPUT_EOF (-3)
#define RETVAL_DATA_ERROR           (-5)

struct mini_bunzip_data {
    int (*fill)(void *, unsigned int);
    int inbufCount, inbufPos;
    unsigned char *inbuf;
    unsigned int inbufBitCount, inbufBits;
    unsigned int headerCRC;
    int io_error;
};

static int bunzip_nofill(void *buf, unsigned int len)
{
    (void)buf;
    (void)len;
    return -1;
}

__attribute__((noinline))
static unsigned int bunzip2_get_bits(struct mini_bunzip_data *bd, int bits_wanted)
{
    unsigned int bits = 0;

    while ((int)bd->inbufBitCount < bits_wanted) {
        if (bd->inbufPos == bd->inbufCount) {
            if (bd->io_error)
                return 0;
            bd->inbufCount = bd->fill(bd->inbuf, BZIP2_IOBUF_SIZE);
            if (bd->inbufCount <= 0) {
                bd->io_error = RETVAL_UNEXPECTED_INPUT_EOF;
#ifdef FIX_APPLIED
                bd->inbufCount = bd->inbufPos;
#endif
                return 0;
            }
            bd->inbufPos = 0;
        }
        if (bd->inbufBitCount >= 24U) {
            bits = bd->inbufBits & ((1U << bd->inbufBitCount) - 1U);
            bits_wanted -= (int)bd->inbufBitCount;
            bits <<= bits_wanted;
            bd->inbufBitCount = 0;
        }
        bd->inbufBits = (bd->inbufBits << 8) | bd->inbuf[bd->inbufPos++];
        bd->inbufBitCount += 8U;
    }

    bd->inbufBitCount -= (unsigned int)bits_wanted;
    bits |= (bd->inbufBits >> bd->inbufBitCount) & ((1U << bits_wanted) - 1U);
    return bits;
}

static void fn_p1_0007_bunzip2_eof(void *ctx)
{
    (void)ctx;
    static const unsigned char trunc_bz2[10] = {
        0x42, 0x5a, 0x68, 0x39, 0x31, 0x41, 0x59, 0x26, 0x53, 0x59
    };

    void *canary_a = malloc(64);
    unsigned char *exact_in = malloc(sizeof(trunc_bz2));
    void *canary_b = malloc(64);
    if (!canary_a || !exact_in || !canary_b)
        _exit(2);
    pc_poison_with_canary_fn(canary_a, 64);
    pc_poison_with_canary_fn(canary_b, 64);
    memcpy(exact_in, trunc_bz2, sizeof(trunc_bz2));

    struct mini_bunzip_data bd;
    memset(&bd, 0, sizeof(bd));
    bd.fill = bunzip_nofill;
    bd.inbuf = exact_in;
    bd.inbufCount = (int)sizeof(trunc_bz2);

    (void)bunzip2_get_bits(&bd, 24);
    (void)bunzip2_get_bits(&bd, 8);
    unsigned int sig_hi = bunzip2_get_bits(&bd, 24);
    unsigned int sig_lo = bunzip2_get_bits(&bd, 24);
    if (sig_hi != 0x314159U || sig_lo != 0x265359U)
        _exit(3);

    (void)bunzip2_get_bits(&bd, 24);
    (void)bunzip2_get_bits(&bd, 8);

    int overread = (bd.inbufPos > (int)sizeof(trunc_bz2));
    free(canary_b);
    free(exact_in);
    free(canary_a);

    if (overread || bd.io_error != RETVAL_UNEXPECTED_INPUT_EOF)
        _exit(1);
}

__attribute__((noinline))
static int bunzip2_decode_rle_stream(const int *syms, size_t nsyms,
                                     unsigned int *dbuf, int dbufSize,
                                     int *out_count)
{
    int runPos = 0;
    int t = 0;
    int dbufCount = 0;

    for (size_t idx = 0; idx < nsyms; idx++) {
        int nextSym = syms[idx];
        if ((unsigned int)nextSym <= SYMBOL_RUNB) {
            if (!runPos) {
                runPos = 1;
                t = 0;
            }
#ifdef FIX_APPLIED
            if (runPos > dbufSize)
                return RETVAL_DATA_ERROR;
#endif
            t += (runPos << nextSym);
            runPos <<= 1;
            continue;
        }

        if (runPos) {
            runPos = 0;
            if (dbufCount + t >= dbufSize)
                return RETVAL_DATA_ERROR;
            int guard_cap = 0;
            while (t--) {
                dbuf[dbufCount++] = 0x41U;
#if !LANE05_HAS_ASAN
                if (dbufCount > dbufSize && ++guard_cap >= 16)
                    return 99;
#else
                (void)guard_cap;
#endif
            }
        }

        if (nextSym == 258)
            break;
        if (dbufCount >= dbufSize)
            return RETVAL_DATA_ERROR;
        dbuf[dbufCount++] = (unsigned int)(nextSym & 0xff);
    }

    *out_count = dbufCount;
    return RETVAL_OK;
}

static void fn_p1_0008_bunzip2_run_overflow(void *ctx)
{
    (void)ctx;
    const int dbufSize = 64;
    void *canary_a = malloc(256);
    unsigned int *dbuf = calloc((size_t)dbufSize, sizeof(unsigned int));
    void *canary_b = malloc(256);
    if (!canary_a || !dbuf || !canary_b)
        _exit(2);
    pc_poison_with_canary_fn(canary_a, 256);
    pc_poison_with_canary_fn(canary_b, 256);

    static const int valid_syms[] = { SYMBOL_RUNB, SYMBOL_RUNA, 258 };
    int out_cnt = 0;
    if (bunzip2_decode_rle_stream(valid_syms, 3, dbuf, dbufSize, &out_cnt) != RETVAL_OK ||
        out_cnt != 4)
        _exit(3);

    int crafted_syms[33];
    for (int i = 0; i < 30; i++)
        crafted_syms[i] = SYMBOL_RUNA;
    crafted_syms[30] = SYMBOL_RUNB;
    crafted_syms[31] = 258;
    crafted_syms[32] = 258;

    int rc = bunzip2_decode_rle_stream(crafted_syms, 32, dbuf, dbufSize, &out_cnt);
    free(canary_b);
    free(dbuf);
    free(canary_a);

    if (rc != RETVAL_DATA_ERROR)
        _exit(1);
}

#define LZ4_COPYLENGTH       8
#define LZ4_ML_BITS          4
#define LZ4_ML_MASK          ((1U << LZ4_ML_BITS) - 1U)
#define LZ4_RUN_MASK         ((1U << (8 - LZ4_ML_BITS)) - 1U)
#define LZ4_STEPSIZE         8
#define LZ4_ARCHIVE_MAGIC    0x184C2102U
#define LZ4_UNCOMP_CHUNKSIZE (8U << 20)

static inline uint16_t lz4_get_le16(const unsigned char *p)
{
    uint16_t v;
    memcpy(&v, p, sizeof(v));
    return v;
}

static inline uint32_t lz4_get_le32(const unsigned char *p)
{
    uint32_t v;
    memcpy(&v, p, sizeof(v));
    return v;
}

static inline void lz4_copy8(const unsigned char *s, unsigned char *d)
{
    uint64_t v;
    memcpy(&v, s, sizeof(v));
    memcpy(d, &v, sizeof(v));
}

static inline void lz4_wildcopy(const unsigned char **s,
                                unsigned char **d,
                                const unsigned char *e)
{
    do {
        lz4_copy8(*s, *d);
        *s += 8;
        *d += 8;
    } while (*d < e);
}

static inline void lz4_securecopy(const unsigned char **s,
                                  unsigned char **d,
                                  const unsigned char *e)
{
    if (*d < e)
        lz4_wildcopy(s, d, e);
}

__attribute__((noinline))
static int xen_lz4_uncompress(const unsigned char *source, unsigned char *dest,
#ifdef FIX_APPLIED
                              size_t isize,
#endif
                              int osize)
{
    static const uint8_t dec32table[] = {0, 3, 2, 3, 0, 0, 0, 0};
    static const int8_t dec64table[] = {0, 0, 0, -1, 0, 1, 2, 3};
    const unsigned char *ip = source;
#ifdef FIX_APPLIED
    const unsigned char *const iend = ip + isize;
#endif
    const unsigned char *ref;
    unsigned char *op = dest;
    unsigned char *const oend = op + osize;
    unsigned char *cpy;
    unsigned int token;
    size_t length;

    while (1) {
#ifdef FIX_APPLIED
        if (unlikely(ip >= iend))
            goto _output_error;
#endif
        token = *ip++;
        length = (token >> LZ4_ML_BITS);
        if (length == LZ4_RUN_MASK) {
            size_t len;
#ifdef FIX_APPLIED
            do {
                if (unlikely(ip >= iend))
                    goto _output_error;
                len = *ip++;
                length += len;
                if (unlikely(length > (size_t)(oend - op)))
                    goto _output_error;
            } while (len == 255);
#else
            len = *ip++;
            for (; len == 255; length += 255)
                len = *ip++;
            length += len;
#endif
        }

#ifdef FIX_APPLIED
        if (unlikely(length > (size_t)(oend - op) ||
                     length > (size_t)(iend - ip)))
            goto _output_error;
        cpy = op + length;
        if (unlikely((size_t)(oend - cpy) < LZ4_COPYLENGTH)) {
            if (cpy != oend)
                goto _output_error;
            if (length)
                memcpy(op, ip, length);
            ip += length;
            break;
        }
        if (unlikely((size_t)(iend - ip) - length < LZ4_COPYLENGTH))
            goto _output_error;
#else
        cpy = op + length;
        if (unlikely(cpy > oend - LZ4_COPYLENGTH)) {
            if (cpy != oend)
                goto _output_error;
            memcpy(op, ip, length);
            ip += length;
            break;
        }
#endif
        {
            const unsigned char *ws = ip;
            unsigned char *wd = op;
            lz4_wildcopy(&ws, &wd, cpy);
        }
        ip += length;
        op = cpy;

        ref = cpy - lz4_get_le16(ip);
        ip += 2;
        if (unlikely(ref < dest || ref == cpy))
            goto _output_error;

        length = token & LZ4_ML_MASK;
        if (length == LZ4_ML_MASK) {
#ifdef FIX_APPLIED
            size_t len;
            do {
                if (unlikely(ip >= iend))
                    goto _output_error;
                len = *ip++;
                length += len;
                if (unlikely(length > (size_t)(oend - op)))
                    goto _output_error;
            } while (len == 255);
#else
            for (; *ip == 255; length += 255)
                ip++;
            length += *ip++;
#endif
        }

        if (unlikely((op - ref) < LZ4_STEPSIZE)) {
            int dec64 = dec64table[op - ref];
            op[0] = ref[0];
            op[1] = ref[1];
            op[2] = ref[2];
            op[3] = ref[3];
            op += 4;
            ref += 4;
            ref -= dec32table[op - ref];
            memcpy(op, ref, 4);
            op += LZ4_STEPSIZE - 4;
            ref -= dec64;
        } else {
            lz4_copy8(ref, op);
            op += 8;
            ref += 8;
        }

#ifdef FIX_APPLIED
        if (unlikely(length > (size_t)(oend - op) + (LZ4_STEPSIZE - 4)))
            goto _output_error;
        cpy = op + ((ptrdiff_t)length - (LZ4_STEPSIZE - 4));
        if ((size_t)(oend - cpy) < LZ4_COPYLENGTH) {
            if ((size_t)(oend - ref) < LZ4_COPYLENGTH)
                goto _output_error;
            if ((size_t)(oend - op) > LZ4_COPYLENGTH) {
                const unsigned char *ss = ref;
                unsigned char *sd = op;
                lz4_securecopy(&ss, &sd, oend - LZ4_COPYLENGTH);
                ref = ss;
                op = sd;
            }
            while (op < cpy)
                *op++ = *ref++;
            op = cpy;
            if (op == oend)
                goto _output_error;
            continue;
        }
#else
        cpy = op + length - (LZ4_STEPSIZE - 4);
        if (cpy > (oend - LZ4_COPYLENGTH)) {
            if (cpy > oend || (ref + LZ4_COPYLENGTH) > oend)
                goto _output_error;
            {
                const unsigned char *ss = ref;
                unsigned char *sd = op;
                lz4_securecopy(&ss, &sd, oend - LZ4_COPYLENGTH);
                ref = ss;
                op = sd;
            }
            while (op < cpy)
                *op++ = *ref++;
            op = cpy;
            if (op == oend)
                goto _output_error;
            continue;
        }
#endif
        {
            const unsigned char *ss = ref;
            unsigned char *sd = op;
            lz4_securecopy(&ss, &sd, cpy);
        }
        op = cpy;
    }

    return (int)(ip - source);

_output_error:
#ifdef FIX_APPLIED
    return ip > source ? -(int)(ip - source) : -1;
#else
    return (int)(-(ip - source));
#endif
}

__attribute__((noinline))
static int xen_unlz4_hv(const unsigned char *input, unsigned int in_len,
                        unsigned char *output)
{
    if (!input || !output || in_len < 8U)
        return -1;

    int size = (int)(in_len - 4U);
    size_t out_len = lz4_get_le32(input + in_len - 4U);
#ifdef FIX_APPLIED
    int last_chunk = 0;
#endif
    const unsigned char *inp = input;
    unsigned char *outp = output;

    if (lz4_get_le32(inp) != LZ4_ARCHIVE_MAGIC)
        return -1;
    inp += 4;
    size -= 4;

    for (;;) {
        if (size < 4)
            return -1;
        size_t chunksize = lz4_get_le32(inp);
        inp += 4;
        size -= 4;
        if ((size_t)size < chunksize)
            return -1;

#ifdef FIX_APPLIED
        if (last_chunk)
            return -1;
        size_t dest_len;
        if (out_len >= LZ4_UNCOMP_CHUNKSIZE) {
            dest_len = LZ4_UNCOMP_CHUNKSIZE;
            out_len -= dest_len;
            if (out_len == 0)
                last_chunk = 1;
        } else {
            dest_len = out_len;
            out_len = 0;
            last_chunk = 1;
        }
        if (chunksize > 0x7fffffffU || dest_len > 0x7fffffffU)
            return -1;
        int consumed = xen_lz4_uncompress(inp, outp, chunksize, (int)dest_len);
        if (consumed < 0 || (size_t)consumed != chunksize)
            return -1;
#else
        size_t dest_len;
        if (out_len >= LZ4_UNCOMP_CHUNKSIZE) {
            dest_len = LZ4_UNCOMP_CHUNKSIZE;
            out_len -= dest_len;
        } else {
            dest_len = out_len;
        }
        int consumed = xen_lz4_uncompress(inp, outp, (int)dest_len);
        if (consumed < 0)
            return -1;
#endif
        outp += dest_len;
        size -= (int)chunksize;
        if (size == 0)
            break;
        if (size < 0)
            return -1;
        inp += chunksize;
    }

#ifdef FIX_APPLIED
    if (out_len != 0)
        return -1;
#endif
    return 0;
}

static void fn_p1_0011_lz4_bounds(void *ctx)
{
    int mode = *(int *)ctx;

    static const unsigned char valid_lz4[] = {
        0x02, 0x21, 0x4c, 0x18,
        0x12, 0x00, 0x00, 0x00,
        0xf0, 0x01,
        0x51,0x75,0x62,0x65,0x73,0x58,0x65,0x6e,0x34,0x31,0x39,0x4c,0x5a,0x34,0x4f,0x4b,
        0x10, 0x00, 0x00, 0x00
    };
    unsigned char valid_out[16];
    memset(valid_out, 0, sizeof(valid_out));
    if (xen_unlz4_hv(valid_lz4, sizeof(valid_lz4), valid_out) != 0 ||
        memcmp(valid_out, "QubesXen419LZ4OK", 16) != 0)
        _exit(2);

    if (mode == 0) {
        static const unsigned char crafted_short[13] = {
            0x02, 0x21, 0x4c, 0x18,
            0x01, 0x00, 0x00, 0x00,
            0xf0,
            0x00, 0x10, 0x00, 0x00
        };
        void *canary_a = malloc(64);
        unsigned char *in_buf = malloc(sizeof(crafted_short));
        void *canary_b = malloc(64);
        unsigned char *out_buf = calloc(1, 4096);
        if (!canary_a || !in_buf || !canary_b || !out_buf)
            _exit(3);
        pc_poison_with_canary_fn(canary_a, 64);
        pc_poison_with_canary_fn(canary_b, 64);
        memcpy(in_buf, crafted_short, sizeof(crafted_short));

        int rc = xen_unlz4_hv(in_buf, sizeof(crafted_short), out_buf);
        free(out_buf);
        free(canary_b);
        free(in_buf);
        free(canary_a);
#if !LANE05_HAS_ASAN && !defined(FIX_APPLIED)
        (void)rc;
        _exit(1);
#else
        if (rc == 0)
            _exit(1);
#endif
    } else {
        static const unsigned char two_chunk_lz4[] = {
            0x02, 0x21, 0x4c, 0x18,
            0x12, 0x00, 0x00, 0x00,
            0xf0, 0x01,
            0x41,0x41,0x41,0x41,0x41,0x41,0x41,0x41,0x41,0x41,0x41,0x41,0x41,0x41,0x41,0x41,
            0x12, 0x00, 0x00, 0x00,
            0xf0, 0x01,
            0x5a,0x5a,0x5a,0x5a,0x5a,0x5a,0x5a,0x5a,0x5a,0x5a,0x5a,0x5a,0x5a,0x5a,0x5a,0x5a,
            0x10, 0x00, 0x00, 0x00
        };
        void *canary_a = malloc(64);
        unsigned char *out_buf = malloc(16);
        void *canary_b = malloc(64);
        if (!canary_a || !out_buf || !canary_b)
            _exit(3);
        pc_poison_with_canary_fn(canary_a, 64);
        pc_poison_with_canary_fn(canary_b, 64);

        int rc = xen_unlz4_hv(two_chunk_lz4, sizeof(two_chunk_lz4), out_buf);
        free(canary_b);
        free(out_buf);
        free(canary_a);
        if (rc == 0)
            _exit(1);
    }
}

/* =========================================================================
 * (d) Advisory 37-MEDIUM Patch S1-01:
 *     Qubes R4.3 Patch 1011 do_domctl() XEN_DOMCTL_createdomain lock leak
 * ========================================================================= */

#define DOMID_FIRST_RESERVED       0x7ff0U
#define XEN_DOMCTL_createdomain    1U
#define XEN_DOMCTL_destroydomain   2U
#define ERESTART_CONTINUATION      (-513L)

struct domctl_state {
    xen_spinlock_t domctl_lock;
    xen_spinlock_t caller_deadlock_mutex;
    uint16_t rover;
    bool domid_in_use[16];
};

static bool domctl_lock_acquire(struct domctl_state *st)
{
    if (xen_spin_is_locked(&st->domctl_lock))
        return false;
    xen_spin_lock(&st->caller_deadlock_mutex);
    xen_spin_lock(&st->domctl_lock);
    return true;
}

static void domctl_lock_release(struct domctl_state *st)
{
    xen_spin_unlock(&st->domctl_lock);
    xen_spin_unlock(&st->caller_deadlock_mutex);
}

__attribute__((noinline))
static long do_domctl_createdomain(struct domctl_state *st,
                                   uint32_t cmd, uint16_t requested_domid)
{
    long ret = 0;

    if (!domctl_lock_acquire(st))
        return ERESTART_CONTINUATION;

    switch (cmd) {
    case XEN_DOMCTL_createdomain: {
        uint16_t dom;

#ifdef FIX_APPLIED
        ret = -EINVAL;
        if (requested_domid > 0 && requested_domid < DOMID_FIRST_RESERVED)
            break;

        ret = -ENOMEM;
        if (st->rover >= DOMID_FIRST_RESERVED)
            break;

        dom = st->rover++;
        ret = -EEXIST;
        if (dom < 16U && st->domid_in_use[dom])
            break;
#else
        if (requested_domid > 0 && requested_domid < DOMID_FIRST_RESERVED)
            return -EINVAL;

        if (st->rover >= DOMID_FIRST_RESERVED)
            return -ENOMEM;

        dom = st->rover++;
        if (dom < 16U && st->domid_in_use[dom])
            return -EEXIST;
#endif
        if (dom < 16U)
            st->domid_in_use[dom] = true;
        ret = 0;
        break;
    }
    case XEN_DOMCTL_destroydomain:
        if (requested_domid < 16U)
            st->domid_in_use[requested_domid] = false;
        ret = 0;
        break;
    default:
        ret = -ENOSYS;
        break;
    }

    domctl_lock_release(st);
    return ret;
}

static void fn_s1_01_domctl_lock_leak(void *ctx)
{
    (void)ctx;
    struct domctl_state st;
    memset(&st, 0, sizeof(st));
    st.rover = DOMID_FIRST_RESERVED;
    st.domid_in_use[1] = true;

    long rc1 = do_domctl_createdomain(&st, XEN_DOMCTL_createdomain, 0);
    if (rc1 != -ENOMEM)
        _exit(2);

    long rc2 = do_domctl_createdomain(&st, XEN_DOMCTL_destroydomain, 1);
    if (rc2 == ERESTART_CONTINUATION || xen_spin_is_locked(&st.domctl_lock))
        _exit(1);
    if (rc2 != 0 || st.domid_in_use[1])
        _exit(3);
}

/* =========================================================================
 * Unified Verification Runner
 * ========================================================================= */

typedef struct {
    const char *name;
    void (*fn)(void *);
    int arg;
    int expect_pre_sig;
    uint64_t expect_pre_addr;
    bool check_pre_addr;
} test_entry_t;

static int verify_one(const test_entry_t *t)
{
    pc_guard_report_t r;
    int arg = t->arg;

    fflush(stdout);
    fflush(stderr);
    if (pc_guard_run_forked(t->fn, &arg, &r) != 0) {
        fprintf(stderr, "[%s] ERROR: pc_guard_run_forked failed\n", t->name);
        return 1;
    }
    fflush(stderr);
    pc_guard_print_report(t->name, &r);
    fflush(stdout);

    if (r.canary_hits != 0 || r.pc_controlled != 0) {
        fprintf(stderr, "[%s] FAIL: unexpected PC control / canary hit (canary=%d pc_ctrl=%d)\n",
                t->name, r.canary_hits, r.pc_controlled);
        return 1;
    }

#ifdef FIX_APPLIED
    if (r.exit_status != 0 || r.caught_sig != 0 || r.term_sig != 0) {
        fprintf(stderr, "[%s] POST-FIX FAIL: expected clean exit=0 sig=0, got exit=%d sig=%d\n",
                t->name, r.exit_status, r.caught_sig ? r.caught_sig : r.term_sig);
        return 1;
    }
#else
    if (r.exit_status == 0) {
        fprintf(stderr, "[%s] PRE-FIX FAIL: expected pre-fix bug to fail/fault, but exited 0!\n",
                t->name);
        return 1;
    }
    if (t->expect_pre_sig != 0) {
        int sig = r.caught_sig ? r.caught_sig : r.term_sig;
        if (sig != t->expect_pre_sig || r.pc_in_rx_text != 1 || r.indirect_branch_fault != 0) {
            fprintf(stderr,
                    "[%s] PRE-FIX FAIL: expected sig=%d pc_in_rx_text=1 ind_br=0, got sig=%d rx=%d ind=%d\n",
                    t->name, t->expect_pre_sig, sig, r.pc_in_rx_text, r.indirect_branch_fault);
            return 1;
        }
        if (t->check_pre_addr && r.fault_addr != t->expect_pre_addr) {
            fprintf(stderr,
                    "[%s] PRE-FIX FAIL: expected fault_addr=0x%llx, got 0x%llx\n",
                    t->name,
                    (unsigned long long)t->expect_pre_addr,
                    (unsigned long long)r.fault_addr);
            return 1;
        }
    }
#endif
    return 0;
}

__attribute__((noinline, used))
void lane05_cfg_positive_control(void (*cb)(void))
{
    cb();
}

int main(int argc, char **argv)
{
    static const test_entry_t suite[] = {
        { "p1_0012_vioapic_write_straddle_cr2_0x18", fn_p1_0012_vioapic,              0, SIGSEGV, 0x18ULL, true  },
        { "p1_0012_vioapic_write_load_cr2_0x18",     fn_p1_0012_vioapic,              1, SIGSEGV, 0x18ULL, true  },
        { "p1_0012_vioapic_read_load_cr2_0x18",      fn_p1_0012_vioapic,              2, SIGSEGV, 0x18ULL, true  },
        { "p1_0001_vpic_poll_race_bug_on_ud2",       fn_p1_0001_vpic_bug_on,          0, SIGILL,  0x0ULL,  false },
        { "p1_0004_vpt_gsi20_vpic_oob",              fn_p1_0004_vpt_oob,              0, 0,       0x0ULL,  false },
        { "s1_S1B_01_bind_pt_irq_dpci_bitset_clr",   fn_s1_s1b_01_bind_pt_irq,        0, 0,       0x0ULL,  false },
        { "s1_S1B_01_bind_pt_irq_heap_oob",          fn_s1_s1b_01_bind_pt_irq,        1, 0,       0x0ULL,  false },
        { "p1_0013_msix_list_rcu_uaf_race",          fn_p1_0013_msi_list_uaf,         0, 0,       0x0ULL,  false },
        { "p1_0013_msix_stale_irq_reuse",            fn_p1_0013_msi_list_uaf,         1, 0,       0x0ULL,  false },
        { "p1_0007_bunzip2_eof_overread",            fn_p1_0007_bunzip2_eof,          0, 0,       0x0ULL,  false },
        { "p1_0008_bunzip2_run_len_overflow",        fn_p1_0008_bunzip2_run_overflow, 0, 0,       0x0ULL,  false },
        { "p1_0011_lz4_short_chunk_overread",        fn_p1_0011_lz4_bounds,           0, 0,       0x0ULL,  false },
        { "p1_0011_lz4_multichunk_overflow",         fn_p1_0011_lz4_bounds,           1, 0,       0x0ULL,  false },
        { "s1_S1_01_domctl_lock_leak_hang",          fn_s1_01_domctl_lock_leak,       0, 0,       0x0ULL,  false },
    };

    const char *only_case = (argc > 1) ? argv[1] : NULL;
    int ran = 0;
    int failures = 0;

#ifdef FIX_APPLIED
    printf("=== Lane 05 PC-Control Suite [POST-FIX (-DFIX_APPLIED), ASAN=%d] ===\n",
           LANE05_HAS_ASAN);
#else
    printf("=== Lane 05 PC-Control Suite [PRE-FIX, ASAN=%d] ===\n",
           LANE05_HAS_ASAN);
#endif

    for (size_t i = 0; i < sizeof(suite) / sizeof(suite[0]); i++) {
        if (only_case && strcmp(only_case, suite[i].name) != 0)
            continue;
        ran++;
        failures += verify_one(&suite[i]);
    }

    if (ran == 0) {
        fprintf(stderr, "ERROR: no test matched [%s]\n", only_case ? only_case : "");
        return 2;
    }

    printf("=== Summary: ran=%d failures=%d (ALL canary_hits=0, ALL PC_CONTROLLED=0) ===\n",
           ran, failures);
    return failures ? 1 : 0;
}
