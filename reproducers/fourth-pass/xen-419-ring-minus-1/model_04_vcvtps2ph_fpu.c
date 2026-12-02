/*
 * Defensive ASan/UBSan C regression model for XEN-419-W22-04:
 * Missing get_fpu() in VEX/EVEX vcvtps2ph emulation (x86_emulate.c:7397-7490)
 * causing unhandled Ring -1 #NM fatal_trap() on stmxcsr when hardware CR0.TS == 1
 * and bypassing ops->get_fpu == NULL in ptwr_emulate_ops.
 *
 * Build pre-fix:  gcc -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -DVULNERABLE model_04_vcvtps2ph_fpu.c -o model_04_vuln
 * Build post-fix: gcc -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -DPATCHED    model_04_vcvtps2ph_fpu.c -o model_04_fixed
 */
#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define X86EMUL_OKAY         0
#define X86EMUL_UNHANDLEABLE 1
#define X86EMUL_EXCEPTION    2

#define X86_CR0_TS      (1UL << 3)
#define X86_CR4_OSXSAVE (1UL << 18)
#define X86_XCR0_SSE    (1ULL << 1)
#define X86_XCR0_YMM    (1ULL << 2)
#define X86_XCR0_OPMASK (1ULL << 5)
#define X86_XCR0_ZMM    (1ULL << 6)
#define X86_XCR0_HI_ZMM (1ULL << 7)

enum x86_emulate_fpu_type {
    X86EMUL_FPU_none,
    X86EMUL_FPU_ymm,
    X86EMUL_FPU_zmm,
};

struct hw_cpu_state {
    bool hw_cr0_ts;
    bool vcpu_fpu_dirtied;
    uint64_t guest_cr0;
    uint64_t guest_cr4;
    uint64_t guest_xcr0;
};

struct x86_emulate_ops {
    int (*get_fpu)(enum x86_emulate_fpu_type type, struct hw_cpu_state *cpu);
    int (*write)(void *buf, unsigned int bytes);
};

#ifdef PATCHED
static int x86emul_get_fpu(enum x86_emulate_fpu_type type,
                           struct hw_cpu_state *cpu,
                           const struct x86_emulate_ops *ops)
{
    if ( !ops->get_fpu )
        return X86EMUL_UNHANDLEABLE;

    if ( type == X86EMUL_FPU_zmm &&
         (!(cpu->guest_xcr0 & X86_XCR0_ZMM) ||
          !(cpu->guest_xcr0 & X86_XCR0_HI_ZMM) ||
          !(cpu->guest_xcr0 & X86_XCR0_OPMASK)) )
        return X86EMUL_UNHANDLEABLE;

    if ( !(cpu->guest_xcr0 & X86_XCR0_SSE) || !(cpu->guest_xcr0 & X86_XCR0_YMM) )
        return X86EMUL_UNHANDLEABLE;

    int rc = ops->get_fpu(type, cpu);
    if ( rc != X86EMUL_OKAY )
        return rc;

    if ( !(cpu->guest_cr4 & X86_CR4_OSXSAVE) )
        return X86EMUL_EXCEPTION;
    if ( cpu->guest_cr0 & X86_CR0_TS )
        return X86EMUL_EXCEPTION;

    return X86EMUL_OKAY;
}
#endif

static int hvmemul_get_fpu(enum x86_emulate_fpu_type type, struct hw_cpu_state *cpu)
{
    (void)type;
    if ( !cpu->vcpu_fpu_dirtied )
    {
        /* Models hvm_funcs.fpu_dirty_intercept() -> clts(). */
        cpu->hw_cr0_ts = false;
        cpu->vcpu_fpu_dirtied = true;
    }
    return X86EMUL_OKAY;
}

static int dummy_write(void *buf, unsigned int bytes)
{
    (void)buf;
    (void)bytes;
    return X86EMUL_OKAY;
}

/* Models Ring -1 stmxcsr in invoke_stub() pre-call asm (outside _ASM_EXTABLE). */
static uint32_t ring_minus1_stmxcsr(const struct hw_cpu_state *cpu)
{
    if ( cpu->hw_cr0_ts )
    {
        /* Models do_device_not_available() -> !guest_mode(regs) ->
         * extable_fixup() == false -> fatal_trap() -> HOST PANIC! */
        fprintf(stderr, "FATAL TRAP: vector = 7 (#NM device not available) in Ring -1 stmxcsr (CR0.TS=1)\n");
        abort();
    }
    return 0x1f80U;
}

static int emulate_vcvtps2ph(bool is_evex, struct hw_cpu_state *cpu,
                             const struct x86_emulate_ops *ops)
{
    uint8_t mmval[32] = { 0 };

    if ( !ops->write )
        return X86EMUL_UNHANDLEABLE;

    if ( is_evex )
    {
#ifdef PATCHED
        int rc = x86emul_get_fpu(X86EMUL_FPU_zmm, cpu, ops);
        if ( rc != X86EMUL_OKAY )
            return rc;
#endif
    }
    else
    {
#ifdef PATCHED
        int rc = x86emul_get_fpu(X86EMUL_FPU_ymm, cpu, ops);
        if ( rc != X86EMUL_OKAY )
            return rc;
#endif
    }

    /* x86_emulate.c:7472: invoke_stub("stmxcsr %[mxcsr]", ...) */
    uint32_t mxcsr = ring_minus1_stmxcsr(cpu);
    (void)mxcsr;

    return ops->write(mmval, 8);
}

int main(void)
{
    const struct x86_emulate_ops hvm_emulate_ops = {
        .get_fpu = hvmemul_get_fpu,
        .write   = dummy_write,
    };
    const struct x86_emulate_ops ptwr_emulate_ops = {
        .get_fpu = NULL, /* PV writable pagetable emulator forbids FPU/SIMD */
        .write   = dummy_write,
    };

    /* Scenario 4A: HVM lazy-FPU (AMD default / opt_eager_fpu=0), hw CR0.TS=1 */
    struct hw_cpu_state hvm_cpu = {
        .hw_cr0_ts = true,
        .vcpu_fpu_dirtied = false,
        .guest_cr0 = 0,
        .guest_cr4 = X86_CR4_OSXSAVE,
        .guest_xcr0 = X86_XCR0_SSE | X86_XCR0_YMM,
    };
    int rc_hvm = emulate_vcvtps2ph(false, &hvm_cpu, &hvm_emulate_ops);
    assert(rc_hvm == X86EMUL_OKAY);
    assert(hvm_cpu.vcpu_fpu_dirtied && !hvm_cpu.hw_cr0_ts);

    /* Scenario 4B: PV ptwr_emulate_ops (.get_fpu=NULL) with do_fpu_taskswitch(1) */
    struct hw_cpu_state pv_cpu = {
        .hw_cr0_ts = true,
        .vcpu_fpu_dirtied = true, /* even with opt_eager_fpu=1 */
        .guest_cr0 = X86_CR0_TS,
        .guest_cr4 = X86_CR4_OSXSAVE,
        .guest_xcr0 = X86_XCR0_SSE | X86_XCR0_YMM | X86_XCR0_OPMASK | X86_XCR0_ZMM | X86_XCR0_HI_ZMM,
    };
    int rc_pv_vex  = emulate_vcvtps2ph(false, &pv_cpu, &ptwr_emulate_ops);
    int rc_pv_evex = emulate_vcvtps2ph(true,  &pv_cpu, &ptwr_emulate_ops);
    assert(rc_pv_vex  == X86EMUL_UNHANDLEABLE);
    assert(rc_pv_evex == X86EMUL_UNHANDLEABLE);

    printf("model_04_vcvtps2ph_fpu: PASS (HVM cleared CR0.TS via get_fpu; PV ptwr cleanly rejected)\n");
    return 0;
}
