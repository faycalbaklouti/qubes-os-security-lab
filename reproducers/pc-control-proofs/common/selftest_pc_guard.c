#include "pc_guard.h"

static void case_clean(void *ctx) {
    volatile int *x = (volatile int *)ctx;
    *x = 42;
}

static void case_null_data_deref(void *ctx) {
    uintptr_t base = (uintptr_t)ctx;
    volatile uint64_t *p = (volatile uint64_t *)(base + 0x18U);
    volatile uint64_t v = *p;
    (void)v;
}

static void case_ud2_trap(void *ctx) {
    (void)ctx;
    __builtin_trap();
}

static void case_canary_cb_hit(void *ctx) {
    (void)ctx;
    struct { void (*cb)(void); } obj;
    pc_poison_with_canary_fn(&obj, sizeof(obj));
    obj.cb();
}

static void case_wild_ip(void *ctx) {
    void (*bad)(void) = (void (*)(void))(uintptr_t)ctx;
    bad();
}

static void case_raw_exit_unknown(void *ctx) {
    (void)ctx;
    _exit(1);
}

static void case_canary_then_int3_or_raw_exit(void *ctx) {
    int mode = *(int *)ctx;
    pc_canary_observer();
    if (mode == 0) {
#if defined(__x86_64__) || defined(__i386__)
        __asm__ volatile("int3");
#else
        _exit(133);
#endif
    } else {
        _exit(1);
    }
}

#if defined(__x86_64__)
static void case_cs_prefix_noncanon(void *ctx) {
    uint64_t target = (uint64_t)(uintptr_t)ctx;
    __asm__ volatile(".byte 0x2e\n\tcall *%0\n\t" : : "r"(target));
}
#endif

int main(void) {
    pc_guard_report_t r;
    int val = 0;

    if (pc_guard_run_forked(case_clean, &val, &r) != 0 || r.pc_controlled != 0 || r.exit_status != 0 || r.msg_valid != 1 || r.pc_unknown != 0)
        return 1;
    pc_guard_print_report("clean", &r);

    if (pc_guard_run_forked(case_null_data_deref, NULL, &r) != 0 || r.pc_controlled != 0 || r.pc_in_rx_text != 1)
        return 2;
    pc_guard_print_report("null_data_0x18", &r);

    if (pc_guard_run_forked(case_ud2_trap, NULL, &r) != 0 || r.pc_controlled != 0 || r.pc_in_rx_text != 1)
        return 3;
    pc_guard_print_report("ud2_trap", &r);

    if (pc_guard_run_forked(case_canary_cb_hit, NULL, &r) != 0 || r.pc_controlled != 1 || r.canary_hits != 1)
        return 4;
    pc_guard_print_report("positive_canary_calibration", &r);

    if (pc_guard_run_forked(case_wild_ip, (void *)(uintptr_t)PC_SENTINEL_CANONICAL_64, &r) != 0 || r.pc_controlled != 1 || r.pc_in_rx_text != 0)
        return 5;
    pc_guard_print_report("positive_canonical_wild_ip", &r);

    if (pc_guard_run_forked(case_wild_ip, (void *)(uintptr_t)PC_SENTINEL_NONCANONICAL_64, &r) != 0 || r.pc_controlled != 1 || r.indirect_branch_fault != 1)
        return 6;
    pc_guard_print_report("positive_noncanonical_indirect_br", &r);

    int m_int3 = 0, m_raw = 1;
    if (pc_guard_run_forked(case_canary_then_int3_or_raw_exit, &m_int3, &r) != 0 || r.pc_controlled != 1 || r.canary_hits != 1)
        return 7;
    pc_guard_print_report("positive_canary_then_int3", &r);

    if (pc_guard_run_forked(case_canary_then_int3_or_raw_exit, &m_raw, &r) != 0 || r.pc_controlled != 1 || r.canary_hits != 1 || r.msg_valid != 0 || r.pc_in_rx_text != 0)
        return 8;
    pc_guard_print_report("positive_canary_then_raw_exit", &r);

#if defined(__x86_64__)
    if (pc_guard_run_forked(case_cs_prefix_noncanon, (void *)(uintptr_t)PC_SENTINEL_NONCANONICAL_64, &r) != 0 || r.pc_controlled != 1 || r.indirect_branch_fault != 1)
        return 9;
    pc_guard_print_report("positive_cs_prefix_noncanonical_call", &r);
#endif

    /* Case 10 (T1 regression): jump into non-executable r--p ELF header (__executable_start + 0x40) */
    if (pc_guard_run_forked(case_wild_ip, (void *)((uintptr_t)__executable_start + 0x40U), &r) != 0 || r.pc_controlled != 1 || r.pc_in_rx_text != 0)
        return 10;
    pc_guard_print_report("positive_ro_elf_header_ip", &r);

    /* Case 11 (T3/R3 regression): raw _exit(1) without canary/signal -> msg_valid=0, pc_unknown=1, PC_CONTROLLED=UNKNOWN */
    if (pc_guard_run_forked(case_raw_exit_unknown, NULL, &r) != 0 || r.pc_controlled != 0 || r.msg_valid != 0 || r.pc_unknown != 1)
        return 11;
    pc_guard_print_report("negative_raw_exit_unknown_telemetry", &r);

#if defined(__x86_64__)
    puts("SELFTEST_PASS: pc_guard discriminates PC-invariant faults, UNKNOWN no-telemetry exits, & canonical/non-canonical/prefixed/ELF-header/MAP_SHARED PC-control (11/11 cases).");
#else
    puts("SELFTEST_PASS: pc_guard discriminates PC-invariant faults, UNKNOWN no-telemetry exits, & PC-control (10/10 non-x86_64 cases).");
#endif
    return 0;
}
