#include <stdint.h>
#include <xen/xen.h>
#include <xen/domctl.h>
#include <xen/hvm/dm_op.h>
#include <xen/sched.h>

#define SHARED_BASE 0x14000ULL
#define HCALL_PAGE  0x15000ULL

static inline long hcall4(unsigned int op, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4)
{
    long ret;
    void *fn = (void *)(HCALL_PAGE + (uint64_t)op * 32ULL);
    register uint64_t r10 __asm__("r10") = a4;
    __asm__ volatile (
        "call *%1"
        : "=a"(ret)
        : "r"(fn), "D"(a1), "S"(a2), "d"(a3), "r"(r10)
        : "rcx", "r8", "r9", "r11", "memory"
    );
    return ret;
}

void _start(void) __attribute__((section(".text.start"), noreturn));
void _start(void)
{
    volatile int64_t *res = (volatile int64_t *)SHARED_BASE;
    domid_t target = (domid_t)res[3];

    static struct xen_domctl domctl;
    __builtin_memset(&domctl, 0, sizeof(domctl));
    domctl.cmd = XEN_DOMCTL_bind_pt_irq;
    domctl.interface_version = XEN_DOMCTL_INTERFACE_VERSION;
    domctl.domain = target;
    domctl.u.bind_pt_irq.machine_irq = 11;
    domctl.u.bind_pt_irq.irq_type = PT_IRQ_TYPE_PCI;
    domctl.u.bind_pt_irq.u.pci.bus = 0;
    domctl.u.bind_pt_irq.u.pci.device = 127;
    domctl.u.bind_pt_irq.u.pci.intx = 3;

    int64_t rc_bind = hcall4(__HYPERVISOR_domctl, (uint64_t)&domctl, 0, 0, 0);
    res[1] = rc_bind;

    static struct xen_dm_op dmop;
    static struct xen_dm_op_buf buf;
    __builtin_memset(&dmop, 0, sizeof(dmop));
    dmop.op = XEN_DMOP_set_pci_link_route;
    dmop.u.set_pci_link_route.link = 2;
    dmop.u.set_pci_link_route.isa_irq = 11;
    set_xen_guest_handle(buf.h, &dmop);
    buf.size = sizeof(dmop);

    int64_t rc_dmop = hcall4(__HYPERVISOR_dm_op, (uint64_t)target, 1, (uint64_t)&buf, 0);
    res[0] = rc_dmop;
    res[2] = 1;

    static struct sched_shutdown sd;
    sd.reason = SHUTDOWN_poweroff;
    hcall4(__HYPERVISOR_sched_op, SCHEDOP_shutdown, (uint64_t)&sd, 0, 0);
    for (;;)
        __asm__ volatile ("hlt");
}
