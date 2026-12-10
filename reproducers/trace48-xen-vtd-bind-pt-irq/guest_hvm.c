#include <stdint.h>
#include <xen/xen.h>
#include <xen/sched.h>

#define SHARED_BASE 0x14000ULL
#define HCALL_PAGE  0x15000ULL

static inline void outb(uint8_t val, uint16_t port)
{
    __asm__ volatile ("outb %0, %1" :: "a"(val), "Nd"(port));
}

static inline long hcall2(unsigned int op, uint64_t a1, uint64_t a2)
{
    long ret;
    void *fn = (void *)(HCALL_PAGE + (uint64_t)op * 32ULL);
    __asm__ volatile (
        "call *%1"
        : "=a"(ret)
        : "r"(fn), "D"(a1), "S"(a2)
        : "rcx", "rdx", "r8", "r9", "r10", "r11", "memory"
    );
    return ret;
}

void _start(void) __attribute__((section(".text.start"), noreturn));
void _start(void)
{
    volatile uint64_t *res = (volatile uint64_t *)SHARED_BASE;
    res[0] = 1;
    outb(0x63, 0xa0);
    res[0] = 2;
    outb(0x63, 0xa0);
    res[0] = 3;

    static struct sched_shutdown sd;
    sd.reason = SHUTDOWN_poweroff;
    hcall2(__HYPERVISOR_sched_op, SCHEDOP_shutdown, (uint64_t)&sd);
    for (;;)
        __asm__ volatile ("hlt");
}
