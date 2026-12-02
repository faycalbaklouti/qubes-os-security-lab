/*
 * Direct unit test against the REAL Xen 4.19.6 x86_emulate/decode.c and
 * x86_emulate/x86_emulate.c verifying:
 *   1. XEN-419-W22-02: x86_decode_insn() with addr_size==0 hits BUG() at decode.c:1125
 *      and succeeds when addr_size==64 & cpu_policy!=NULL.
 *   2. XEN-419-W22-04: x86_emulate() on VEX/EVEX vcvtps2ph bypasses ops->get_fpu==NULL
 *      and fails to call ops->get_fpu pre-fix; calls get_fpu(ymm/zmm) & rejects NULL post-fix.
 */
#include "x86-emulate.h"
#include <sys/mman.h>
#include <sys/wait.h>
#include <unistd.h>

static uint8_t cur_insn[16];
static unsigned int cur_insn_len;
static uint8_t mem_buf[64];
static int get_fpu_calls;
static enum x86_emulate_fpu_type last_fpu_type;

static int test_insn_fetch(unsigned long offset, void *p_data,
                           unsigned int bytes, struct x86_emulate_ctxt *ctxt)
{
    (void)ctxt;
    if ( offset + bytes > cur_insn_len )
        return X86EMUL_EXCEPTION;
    memcpy(p_data, cur_insn + offset, bytes);
    return X86EMUL_OKAY;
}

static int test_read(enum x86_segment seg, unsigned long offset, void *p_data,
                     unsigned int bytes, struct x86_emulate_ctxt *ctxt)
{
    (void)seg; (void)ctxt;
    if ( offset + bytes > sizeof(mem_buf) )
        return X86EMUL_EXCEPTION;
    memcpy(p_data, mem_buf + offset, bytes);
    return X86EMUL_OKAY;
}

static int test_write(enum x86_segment seg, unsigned long offset, void *p_data,
                      unsigned int bytes, struct x86_emulate_ctxt *ctxt)
{
    (void)seg; (void)ctxt;
    if ( offset + bytes > sizeof(mem_buf) )
        return X86EMUL_EXCEPTION;
    memcpy(mem_buf + offset, p_data, bytes);
    return X86EMUL_OKAY;
}

static int test_read_cr(unsigned int reg, unsigned long *val,
                        struct x86_emulate_ctxt *ctxt)
{
    (void)ctxt;
    if ( reg == 0 ) { *val = X86_CR0_PE | X86_CR0_MP | X86_CR0_ET | X86_CR0_NE | X86_CR0_WP | X86_CR0_PG; return X86EMUL_OKAY; }
    if ( reg == 4 ) { *val = X86_CR4_OSFXSR | X86_CR4_OSXMMEXCPT | X86_CR4_OSXSAVE; return X86EMUL_OKAY; }
    return X86EMUL_UNHANDLEABLE;
}

static int test_read_xcr(unsigned int reg, uint64_t *val,
                         struct x86_emulate_ctxt *ctxt)
{
    (void)ctxt;
    if ( reg == 0 )
    {
        *val = X86_XCR0_X87 | X86_XCR0_SSE | X86_XCR0_YMM |
               X86_XCR0_OPMASK | X86_XCR0_ZMM | X86_XCR0_HI_ZMM;
        return X86EMUL_OKAY;
    }
    return X86EMUL_UNHANDLEABLE;
}

static int test_get_fpu(enum x86_emulate_fpu_type type,
                        struct x86_emulate_ctxt *ctxt)
{
    (void)ctxt;
    get_fpu_calls++;
    last_fpu_type = type;
    return X86EMUL_OKAY;
}

static void test_put_fpu(struct x86_emulate_ctxt *ctxt,
                         enum x86_emulate_fpu_type backout,
                         const struct x86_emul_fpu_aux *aux)
{
    (void)ctxt; (void)backout; (void)aux;
}

int main(void)
{
    emul_test_init();

    /* ---- Test 1 (XEN-419-W22-02): Real xen/arch/x86/x86_emulate/decode.c ---- */
    pid_t pid = fork();
    assert(pid >= 0);
    if ( pid == 0 )
    {
        struct cpu_user_regs regs = { .rip = 0 };
        struct x86_emulate_ctxt ctxt = {
            .regs = &regs,
            .lma = true,
            .addr_size = 0,       /* Uninitialized in pv_emulate_sw_interrupt! */
            .cpu_policy = NULL,   /* Uninitialized in pv_emulate_sw_interrupt! */
        };
        cur_insn[0] = 0x62; /* EVEX / BOUND */
        cur_insn[1] = 0x00;
        cur_insn_len = 2;
        (void)x86_decode_insn(&ctxt, test_insn_fetch);
        _exit(0);
    }
    int status = 0;
    assert(waitpid(pid, &status, 0) == pid);
    printf("REAL decode.c (addr_size=0, 0x62 0x00): signaled=%d sig=%d (expected SIGABRT=6 from decode.c:1125 BUG())\n",
           WIFSIGNALED(status), WIFSIGNALED(status) ? WTERMSIG(status) : 0);
    assert(WIFSIGNALED(status) && WTERMSIG(status) == 6);

    /* With addr_size=64 & cpu_policy=&cp (post-fix pv_emulate_sw_interrupt): */
    {
        struct cpu_user_regs regs = { .rip = 0 };
        struct x86_emulate_ctxt ctxt = {
            .regs = &regs,
            .lma = true,
            .addr_size = 64,
            .cpu_policy = &cp,
        };
        cur_insn[0] = 0xcd; /* INT $0x30 */
        cur_insn[1] = 0x30;
        cur_insn_len = 2;
        struct x86_emulate_state *st = x86_decode_insn(&ctxt, test_insn_fetch);
        assert(st != NULL && (uintptr_t)st > 4096);
        assert(ctxt.opcode == 0xcd);
        assert(x86_insn_length(st, &ctxt) == 2);
        printf("REAL decode.c (addr_size=64, INT $0x30): PASS (opcode=0x%x, len=%u)\n",
               ctxt.opcode, x86_insn_length(st, &ctxt));
    }

    /* ---- Test 2 (XEN-419-W22-04): Real xen/arch/x86/x86_emulate/x86_emulate.c ---- */
    /* VEX.128.66.0F3A.W0 1D 00 00 => vcvtps2ph $0, %xmm0, (%rax) */
    const uint8_t vex_vcvtps2ph[]  = { 0xc4, 0xe3, 0x79, 0x1d, 0x00, 0x00 };
    /* EVEX.512.66.0F3A.W0 1D 00 00 => vcvtps2ph $0, %zmm0, (%rax) */
    const uint8_t evex_vcvtps2ph[] = { 0x62, 0xf3, 0x7d, 0x48, 0x1d, 0x00, 0x00 };

    const struct x86_emulate_ops ptwr_like_ops = {
        .insn_fetch = test_insn_fetch,
        .read       = test_read,
        .write      = test_write,
        .get_fpu    = NULL, /* Mirrors ptwr_emulate_ops / hvm_ro_emulate_ops_mmio */
    };
    const struct x86_emulate_ops hvm_like_ops = {
        .insn_fetch = test_insn_fetch,
        .read       = test_read,
        .write      = test_write,
        .read_cr    = test_read_cr,
        .read_xcr   = test_read_xcr,
        .get_fpu    = test_get_fpu,
        .put_fpu    = test_put_fpu,
    };

    struct cpu_user_regs regs;
    struct x86_emulate_ctxt ctxt;

    /* 2a: VEX vcvtps2ph with ops.get_fpu == NULL */
    memset(&regs, 0, sizeof(regs));
    memset(&ctxt, 0, sizeof(ctxt));
    ctxt.regs = &regs; ctxt.cpu_policy = &cp; ctxt.addr_size = 64; ctxt.sp_size = 64; ctxt.lma = true;
    memcpy(cur_insn, vex_vcvtps2ph, sizeof(vex_vcvtps2ph));
    cur_insn_len = sizeof(vex_vcvtps2ph);
    int rc_vex_null = x86_emulate(&ctxt, &ptwr_like_ops);

    /* 2b: VEX vcvtps2ph with spy ops.get_fpu */
    memset(&regs, 0, sizeof(regs));
    memset(&ctxt, 0, sizeof(ctxt));
    ctxt.regs = &regs; ctxt.cpu_policy = &cp; ctxt.addr_size = 64; ctxt.sp_size = 64; ctxt.lma = true;
    get_fpu_calls = 0; last_fpu_type = X86EMUL_FPU_none;
    int rc_vex_hvm = x86_emulate(&ctxt, &hvm_like_ops);
    int vex_fpu_calls = get_fpu_calls;
    enum x86_emulate_fpu_type vex_fpu_type = last_fpu_type;

    /* 2c: EVEX vcvtps2ph with ops.get_fpu == NULL */
    memset(&regs, 0, sizeof(regs));
    memset(&ctxt, 0, sizeof(ctxt));
    ctxt.regs = &regs; ctxt.cpu_policy = &cp; ctxt.addr_size = 64; ctxt.sp_size = 64; ctxt.lma = true;
    memcpy(cur_insn, evex_vcvtps2ph, sizeof(evex_vcvtps2ph));
    cur_insn_len = sizeof(evex_vcvtps2ph);
    int rc_evex_null = x86_emulate(&ctxt, &ptwr_like_ops);

    /* 2d: EVEX vcvtps2ph with spy ops.get_fpu */
    memset(&regs, 0, sizeof(regs));
    memset(&ctxt, 0, sizeof(ctxt));
    ctxt.regs = &regs; ctxt.cpu_policy = &cp; ctxt.addr_size = 64; ctxt.sp_size = 64; ctxt.lma = true;
    get_fpu_calls = 0; last_fpu_type = X86EMUL_FPU_none;
    int rc_evex_hvm = x86_emulate(&ctxt, &hvm_like_ops);
    int evex_fpu_calls = get_fpu_calls;
    enum x86_emulate_fpu_type evex_fpu_type = last_fpu_type;

    printf("REAL x86_emulate.c VEX  vcvtps2ph: null_get_fpu_rc=%d, hvm_rc=%d, get_fpu_calls=%d, fpu_type=%d\n",
           rc_vex_null, rc_vex_hvm, vex_fpu_calls, vex_fpu_type);
    printf("REAL x86_emulate.c EVEX vcvtps2ph: null_get_fpu_rc=%d, hvm_rc=%d, get_fpu_calls=%d, fpu_type=%d\n",
           rc_evex_null, rc_evex_hvm, evex_fpu_calls, evex_fpu_type);

#ifdef EXPECT_PATCHED
    assert(rc_vex_null  == X86EMUL_UNHANDLEABLE);
    assert(rc_vex_hvm   == X86EMUL_OKAY && vex_fpu_calls == 1 && vex_fpu_type == X86EMUL_FPU_ymm);
    assert(rc_evex_null == X86EMUL_UNHANDLEABLE);
    assert(rc_evex_hvm  == X86EMUL_OKAY && evex_fpu_calls == 1 && evex_fpu_type == X86EMUL_FPU_zmm);
    printf("REAL Xen x86_emulate.c POST-FIX ASSERTIONS: ALL PASSED!\n");
#else
    assert(rc_vex_null  == X86EMUL_OKAY); /* BUG: bypassed ops->get_fpu == NULL! */
    assert(rc_vex_hvm   == X86EMUL_OKAY && vex_fpu_calls == 0); /* BUG: never called get_fpu()! */
    assert(rc_evex_null == X86EMUL_OKAY); /* BUG: bypassed ops->get_fpu == NULL! */
    assert(rc_evex_hvm  == X86EMUL_OKAY && evex_fpu_calls == 0); /* BUG: never called get_fpu()! */
    printf("REAL Xen x86_emulate.c PRE-FIX BUGS CONFIRMED (BOTH VEX & EVEX bypassed get_fpu!)!\n");
#endif
    return 0;
}
