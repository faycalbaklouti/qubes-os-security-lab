/*
 * Defensive ASan/UBSan C regression model for XEN-419-W22-02:
 * Uninitialized addr_size & cpu_policy in pv_emulate_sw_interrupt() causing
 * 32-bit RIP truncation in pv_emul_virt_to_linear() + unconditional BUG()
 * at x86_emulate/decode.c:1125 when def_ad_bytes == 0.
 *
 * Build pre-fix:  gcc -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -DVULNERABLE model_02_pv_sw_int_bug.c -o model_02_vuln
 * Build post-fix: gcc -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -DPATCHED    model_02_pv_sw_int_bug.c -o model_02_fixed
 */
#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define X86EMUL_OKAY      0
#define X86EMUL_EXCEPTION 1

#define _SEGMENT_L    (1U << 21)
#define _SEGMENT_DB   (1U << 22)
#define _SEGMENT_S    (1U << 12)
#define _SEGMENT_P    (1U << 15)
#define _SEGMENT_CODE (1U << 11)

#define BUG() do { \
    fprintf(stderr, "Xen BUG at decode.c:1125 (def_ad_bytes=%u)\n", def_ad_bytes); \
    abort(); \
} while (0)

struct cpu_policy {
    uint32_t x86_vendor;
};

struct cpu_user_regs {
    uint64_t rip;
    uint16_t cs;
    uint32_t error_code;
};

struct x86_emulate_ctxt {
    struct cpu_user_regs *regs;
    const struct cpu_policy *cpu_policy;
    unsigned int addr_size;
    bool lma;
    unsigned int opcode;
};

struct priv_op_ctxt {
    struct x86_emulate_ctxt ctxt;
    struct {
        unsigned long base;
        unsigned long limit;
    } cs;
};

/* Modeled guest virtual address space with two mapped pages:
 *  - 0x100400000 (high 64-bit RIP): contains INT $0x30 (0xcd, 0x30)
 *  - 0x000400000 (32-bit truncated alias): contains EVEX/BOUND prefix (0x62, 0x00)
 */
static const uint8_t high_page[16] = { 0xcd, 0x30 };
static const uint8_t low_page[16]  = { 0x62, 0x00 };

static int copy_from_guest_pv_model(void *dst, unsigned long addr, unsigned int bytes)
{
    if ( addr >= 0x100400000UL && addr + bytes <= 0x100400010UL )
    {
        memcpy(dst, high_page + (addr - 0x100400000UL), bytes);
        return 0;
    }
    if ( addr >= 0x000400000UL && addr + bytes <= 0x000400010UL )
    {
        memcpy(dst, low_page + (addr - 0x000400000UL), bytes);
        return 0;
    }
    return (int)bytes;
}

/* Exact model of xen/arch/x86/pv/emulate.c:pv_emul_read_descriptor() for 64-bit CS. */
static int pv_emul_read_descriptor(unsigned int sel, unsigned long *base,
                                   unsigned long *limit, unsigned int *ar,
                                   bool insn_fetch)
{
    (void)sel;
    *ar = _SEGMENT_S | _SEGMENT_P | _SEGMENT_CODE | _SEGMENT_L;
    if ( insn_fetch && (*ar & _SEGMENT_L) )
    {
        *base = 0UL;
        *limit = ~0UL;
        return 1;
    }
    return 0;
}

/* Exact model of xen/arch/x86/pv/emul-priv-op.c:584 pv_emul_virt_to_linear(). */
static int pv_emul_virt_to_linear(unsigned long base, unsigned long offset,
                                  unsigned int bytes, unsigned long limit,
                                  struct x86_emulate_ctxt *ctxt,
                                  unsigned long *addr)
{
    int rc = X86EMUL_OKAY;
    *addr = base + offset;

    if ( ctxt->addr_size < 64 )
    {
        if ( limit < bytes - 1 || offset > limit - bytes + 1 )
            rc = X86EMUL_EXCEPTION;
        *addr = (uint32_t)*addr;
    }
    return rc;
}

static int insn_fetch(unsigned long offset, void *p_data, unsigned int bytes,
                      struct x86_emulate_ctxt *ctxt)
{
    const struct priv_op_ctxt *poc = (const struct priv_op_ctxt *)ctxt;
    unsigned long addr;
    int rc = pv_emul_virt_to_linear(poc->cs.base, offset, bytes,
                                    poc->cs.limit, ctxt, &addr);
    if ( rc != X86EMUL_OKAY )
        return rc;
    if ( copy_from_guest_pv_model(p_data, addr, bytes) != 0 )
        return X86EMUL_EXCEPTION;
    return X86EMUL_OKAY;
}

/* Exact model of xen/arch/x86/x86_emulate/decode.c:1023-1135. */
static int x86emul_decode_model(struct x86_emulate_ctxt *ctxt, unsigned int *len_out)
{
    unsigned int def_ad_bytes = ctxt->addr_size / 8;
    unsigned long ip = ctxt->regs->rip;
    uint8_t b = 0, modrm = 0;

    if ( insn_fetch(ip++, &b, 1, ctxt) != X86EMUL_OKAY )
        return X86EMUL_EXCEPTION;

    ctxt->opcode = b;

    if ( b == 0x62 || (b & ~1) == 0xc4 )
    {
        /* Has ModRM in opcode_table. */
        if ( insn_fetch(ip++, &modrm, 1, ctxt) != X86EMUL_OKAY )
            return X86EMUL_EXCEPTION;
        switch ( def_ad_bytes )
        {
        default:
            BUG(); /* decode.c:1125 */
        case 2:
        case 4:
        case 8:
            break;
        }
    }
    else if ( b == 0xcd ) /* INT $imm8 */
    {
        uint8_t imm8 = 0;
        if ( insn_fetch(ip++, &imm8, 1, ctxt) != X86EMUL_OKAY )
            return X86EMUL_EXCEPTION;
    }

    *len_out = (unsigned int)(ip - ctxt->regs->rip);
    return X86EMUL_OKAY;
}

static bool sw_int_injected = false;
static uint8_t injected_vec = 0;

static void pv_emulate_sw_interrupt(struct cpu_user_regs *regs,
                                    const struct cpu_policy *policy)
{
    struct priv_op_ctxt ctxt = {
        .ctxt.regs = regs,
        .ctxt.lma = true,
    };
    uint8_t vector = (uint8_t)(regs->error_code >> 3);
    unsigned int len = 0, ar = 0;

#ifdef PATCHED
    ctxt.ctxt.cpu_policy = policy;
#else
    (void)policy;
#endif

    if ( !pv_emul_read_descriptor(regs->cs, &ctxt.cs.base,
                                  &ctxt.cs.limit, &ar, 1) ||
         !(ar & _SEGMENT_S) ||
         !(ar & _SEGMENT_P) ||
         !(ar & _SEGMENT_CODE) )
        return;

#ifdef PATCHED
    ctxt.ctxt.addr_size = (ar & _SEGMENT_L) ? 64 : (ar & _SEGMENT_DB) ? 32 : 16;
#endif

    if ( x86emul_decode_model(&ctxt.ctxt, &len) != X86EMUL_OKAY )
        return;

    if ( ctxt.ctxt.opcode != 0xcd )
        return;

    assert(ctxt.ctxt.cpu_policy != NULL);
    regs->rip += len;
    sw_int_injected = true;
    injected_vec = vector;
}

int main(void)
{
    struct cpu_policy policy = { .x86_vendor = 1 };
    struct cpu_user_regs regs = {
        .rip = 0x100400000UL,
        .cs = 0x33,
        .error_code = (0x30U << 3) | 2U, /* X86_XEC_IDT */
    };

    pv_emulate_sw_interrupt(&regs, &policy);
    assert(sw_int_injected && injected_vec == 0x30);
    assert(regs.rip == 0x100400002UL);
    printf("model_02_pv_sw_int_bug: PASS (decoded INT $0x30 at 0x100400000, new RIP=0x%lx)\n",
           (unsigned long)regs.rip);
    return 0;
}
