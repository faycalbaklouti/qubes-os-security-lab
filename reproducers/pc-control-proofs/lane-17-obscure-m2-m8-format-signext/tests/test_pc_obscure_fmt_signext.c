#ifdef FIX_APPLIED
#define IS_FIX_APPLIED 1
#else
#define IS_FIX_APPLIED 0
#endif
/*
 * Lane 17c (lane-17-obscure-m2-m8-format-signext):
 * Defensive Program Counter (PC / RIP) Invariance Proof Harness for:
 *   M2 — C Variadic Format-String (%n) Sinks, -Werror=format-security
 *        Compile-Time Enforcement, & glibc _FORTIFY_SOURCE=3 Writable-%n
 *        SIGABRT Containment Across Audited Qubes OS C Components.
 *   M8 — Negative 32-to-64-Bit Sign-Extension (movslq Under-Indexing Toward
 *        .got / Vtables), INT32_MIN / 0x80000000 / 0xffffffff / 4294967299
 *        Integer Wraparound, & malloc(0) Isolation Across Audited Paths:
 *          - xen-pciback negative config offset (-0xff0, -0x1000, INT32_MIN)
 *          - usbip stub_rx negative transfer_buffer_length (p2/0003)
 *          - usbip_common unsigned-to-signed actual_length & ISO mul (11329c)
 *          - Xen x86/vpt pt_irq_vector IO-APIC GSI >= 16 indexing vpic[] (p1/0004)
 *          - qrexec-agent parse_socket_ident("SOCKET4294967299") wrap (p5)
 *          - qrexec-daemon policy_pending[i] OOB index & ident bounds (11331a)
 *          - qubes-guid parse_cmdline_prop -p LP64 nelements*4 & malloc(0) (11330a)
 *          - gui-agent handle_clipboard_data 0xffffffff+1 -> 0 & neg read_data (11330b)
 *          - qubes-linux-utils gptfixer tiny sectors & LBA inversion (p5)
 *
 * Strictly non-weaponized: zero shellcode, zero ROP chains, zero offensive payloads.
 */

#ifdef _FORTIFY_SOURCE
#undef _FORTIFY_SOURCE
#endif
#if defined(__OPTIMIZE__) && __OPTIMIZE__ > 0 && !defined(__SANITIZE_ADDRESS__)
#if defined(__has_feature)
#if !__has_feature(address_sanitizer)
#define _FORTIFY_SOURCE 3
#endif
#else
#define _FORTIFY_SOURCE 3
#endif
#endif

#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif

#include "../../common/pc_guard.h"

#include <assert.h>
#include <inttypes.h>
#include <limits.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>

extern int __dprintf_chk(int fd, int flag, const char *fmt, ...)
    __attribute__((format(printf, 3, 4)));

/*
 * Surrounding .data arena poisoned with &pc_canary_observer before and after
 * every modeled global/static table so any hypothetical negative movslq or
 * positive array OOB index that dispatched a function pointer would fire
 * pc_canary_observer() immediately (canary_hits > 0 -> PC_CONTROLLED = 1).
 */
typedef struct {
    uintptr_t guard_before[64];
    char scratch_ident[32];
    uintptr_t guard_mid1[32];
    int target_counter;
    uintptr_t guard_mid2[32];
    struct {
        int pid;
        int response_sent;
        char ident[32];
    } policy_pending[8];
    uintptr_t guard_after[64];
} poisoned_data_arena_t;

static poisoned_data_arena_t g_arena;

static void reset_poisoned_data_arena(void) {
    pc_poison_with_canary_fn(&g_arena, sizeof(g_arena));
    g_arena.target_counter = 0x12345678;
}

static void assert_canary_guards_untouched(const uintptr_t *buf, size_t count) {
    uintptr_t expected = (uintptr_t)&pc_canary_observer;
    for (size_t i = 0; i < count; i++) {
        if (buf[i] != expected) {
            abort();
        }
    }
}

/* =========================================================================
 * Qubes OS Variadic Logging Wrappers with __attribute__((format(printf,...)))
 * ========================================================================= */

static char g_last_log_buf[256];

__attribute__((noinline, format(printf, 6, 7)))
static void qubes_qrexec_log_model(int level, int errnoval, const char *file,
                                   int line, const char *func,
                                   const char *fmt, ...) {
    (void)level;
    (void)errnoval;
    char body[160];
    va_list ap;
    va_start(ap, fmt);
    (void)vsnprintf(body, sizeof(body), fmt, ap);
    va_end(ap);
    (void)snprintf(g_last_log_buf, sizeof(g_last_log_buf), "%s:%d:%s: %s",
                   file, line, func, body);
}

__attribute__((noinline, format(printf, 1, 2)))
static void qubes_pacat_log_model(const char *fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    (void)vsnprintf(g_last_log_buf, sizeof(g_last_log_buf), fmt, ap);
    va_end(ap);
}

__attribute__((noinline, format(printf, 1, 2)))
static void qubes_gptfix_vlog_model(const char *fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    (void)vsnprintf(g_last_log_buf, sizeof(g_last_log_buf), fmt, ap);
    va_end(ap);
}

#ifdef FMT_SECURITY_COMPILE_FAIL_TEST
/*
 * Negative compile-time gate invoked by run_test.py with:
 *   -Wformat -Wformat-security -Werror=format-security -DFMT_SECURITY_COMPILE_FAIL_TEST
 * Must be rejected at compile time by both GCC and Clang.
 */
void trigger_compile_time_format_security_error(const char *untrusted_wire_msg) {
    qubes_qrexec_log_model(1, 0, __FILE__, __LINE__, __func__, untrusted_wire_msg);
    qubes_pacat_log_model(untrusted_wire_msg);
}
#endif

/* =========================================================================
 * CASE 01 (M2): glibc _FORTIFY_SOURCE=3 writable-%n SIGABRT containment vs
 *               Qubes literal "%s" format string pass-through.
 * ========================================================================= */
__attribute__((noinline, used))
int model_01_m2_fortify3_percent_n(const char *untrusted_input) {
    reset_poisoned_data_arena();

    uintptr_t *heap_before = (uintptr_t *)malloc(64 * sizeof(uintptr_t));
    char *writable_fmt = (char *)malloc(64);
    uintptr_t *heap_after = (uintptr_t *)malloc(64 * sizeof(uintptr_t));
    if (!heap_before || !writable_fmt || !heap_after) {
        abort();
    }
    pc_poison_with_canary_fn(heap_before, 64 * sizeof(uintptr_t));
    pc_poison_with_canary_fn(heap_after, 64 * sizeof(uintptr_t));

    int devnull = open("/dev/null", O_WRONLY);
    if (devnull < 0) {
        abort();
    }

#ifndef FIX_APPLIED
    /*
     * Hypothetical writable format buffer containing "%n": glibc's fortified
     * __dprintf_chk(..., flag=2, ...) (_FORTIFY_SOURCE=3) checks whether the
     * format string resides in a read-only ELF segment and immediately aborts
     * with "*** %n in writable segment detected ***" (SIGABRT) BEFORE writing
     * through the %n pointer.
     */
    snprintf(writable_fmt, 64, "%s", untrusted_input);
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wformat-security"
    __dprintf_chk(devnull, 2, writable_fmt, &g_arena.target_counter);
#pragma GCC diagnostic pop
#else
    /*
     * Actual pattern across all 9 audited Qubes OS C repositories (84 tracked
     * .c files, 0 untrusted non-literal format strings): untrusted strings are
     * formatted strictly via compile-time literal "%s" / "%.*s".
     */
    snprintf(writable_fmt, 64, "%s", untrusted_input);
    __dprintf_chk(devnull, 2, "%s", writable_fmt);
    if (strcmp(writable_fmt, untrusted_input) != 0) {
        abort();
    }
    if (g_arena.target_counter != 0x12345678) {
        abort();
    }
#endif

    close(devnull);
    assert_canary_guards_untouched(heap_before, 64);
    assert_canary_guards_untouched(heap_after, 64);
    assert_canary_guards_untouched(g_arena.guard_before, 64);
    assert_canary_guards_untouched(g_arena.guard_mid1, 32);
    assert_canary_guards_untouched(g_arena.guard_mid2, 32);
    free(heap_after);
    free(writable_fmt);
    free(heap_before);
    return 0;
}

static void run_case_01(void *ctx) {
    const char *payload = (const char *)ctx;
    (void)model_01_m2_fortify3_percent_n(payload);
}

/* =========================================================================
 * CASE 02 (M2 + 11331a): Qubes variadic log wrappers literal enforcement &
 *                        bounded "%.*s" formatting of 32-byte non-NUL ident.
 * ========================================================================= */
__attribute__((noinline, used))
int model_02_m2_qubes_log_wrappers(volatile size_t ident_fill_len) {
    reset_poisoned_data_arena();

#if defined(__SANITIZE_ADDRESS__)
    char *heap_ident = (char *)malloc(32);
    if (!heap_ident) {
        abort();
    }
#else
    char *heap_ident = (char *)malloc(40);
    if (!heap_ident) {
        abort();
    }
    memcpy(heap_ident + 32, "ZZZZZZZ", 8); /* non-NUL adjacent bytes for non-ASan over-read check */
#endif
    /* Fill all 32 bytes without a NUL terminator using "%n%n..." tokens */
    for (size_t i = 0; i < ident_fill_len && i < 32; i++) {
        heap_ident[i] = (i & 1) ? 'n' : '%';
    }

    qubes_pacat_log_model("Got event '%s', properties '%s'", "%n%n%p%x", "%s%n");
    qubes_gptfix_vlog_model("gptfix check '%s'", "%n%n%999999s");

#ifndef FIX_APPLIED
    /*
     * Pre-fix send_service_refused / logging with "%s" on an unterminated
     * 32-byte ident buffer over-reads past heap_ident[31] as inert data bytes
     * (caught by ASan on 32B malloc, or exact ident-suffix > 32B check natively),
     * while NEVER interpreting "%n".
     */
    qubes_qrexec_log_model(1, 0, "qrexec-daemon.c", 820, "send_service_refused",
                           "Cannot send MSG_SERVICE_REFUSED for %s", heap_ident);
    {
        const char *pfx = "Cannot send MSG_SERVICE_REFUSED for ";
        const char *pos = strstr(g_last_log_buf, pfx);
        if (pos && strlen(pos + strlen(pfx)) > 32U) {
            free(heap_ident);
            abort();
        }
    }
#else
    /*
     * Post-fix (11331a): bounded "%.*s" with (int)sizeof(ident) never reads
     * past byte 31 and renders "%n%n..." purely as literal characters.
     */
    qubes_qrexec_log_model(1, 0, "qrexec-daemon.c", 820, "send_service_refused",
                           "Cannot send MSG_SERVICE_REFUSED for %.*s: vchan is NULL",
                           32, heap_ident);
    if (strstr(g_last_log_buf, "%n%n") == NULL) {
        free(heap_ident);
        abort();
    }
    if (g_arena.target_counter != 0x12345678) {
        free(heap_ident);
        abort();
    }
#endif

    free(heap_ident);
    assert_canary_guards_untouched(g_arena.guard_before, 64);
    assert_canary_guards_untouched(g_arena.guard_after, 64);
    return 0;
}

static void run_case_02(void *ctx) {
    volatile size_t n = *(volatile size_t *)ctx;
    (void)model_02_m2_qubes_log_wrappers(n);
}

/* =========================================================================
 * CASE 03 (M8 — S3-02): xen-pciback negative config space offset (-0xff0,
 * -0x1000, INT32_MIN, -1). Proves:
 *   1. Every virtual config_field has field_start >= 0, so for ANY negative
 *      offset (offset < 0, size in {1,2,4}), req_end = offset + size <= 0 <=
 *      field_start: the filter comparison skips conf_space_read vtable dispatch
 *      100% of the time (0 indirect calls executed even with all vtable
 *      callbacks set to &pc_canary_observer!).
 *   2. Pre-fix MMCONFIG movslq under-indexes ecam_base + (intptr_t)offset as a
 *      pure 32-bit MMIO data load (0 canary calls when reading through
 *      &pc_canary_observer-poisoned memory at -0xff0/-0x1000, and deterministic
 *      page fault at INT32_MIN).
 *   3. Post-fix (-DFIX_APPLIED) valid_request rejects all negative and >4096-size
 *      offsets with -EINVAL (-22).
 * ========================================================================= */
#define PCI_CFG_SPACE_EXP_SIZE_MODEL 4096

typedef struct {
    unsigned int offset;
    unsigned int size;
    void (*vtable_read_cb)(void);
} pciback_field_t;

__attribute__((noinline))
static int pciback_conf_space_field_dispatch(const pciback_field_t *f, uint32_t *out_val) {
    /* If a negative offset EVER matched a virtual config_field, this callback
     * (&pc_canary_observer) would execute and set PC_CONTROLLED = 1. */
    f->vtable_read_cb();
    *out_val = 0;
    return 0;
}

static inline int pciback_valid_request(int offset, int size) {
#ifndef FIX_APPLIED
    if ((size == 1 || size == 2 || size == 4) && (offset % size) == 0)
        return 1;
    return 0;
#else
    if ((size == 1 || size == 2 || size == 4) && (offset % size) == 0 &&
        offset >= 0 && offset <= PCI_CFG_SPACE_EXP_SIZE_MODEL - size)
        return 1;
    return 0;
#endif
}

__attribute__((noinline, used))
int model_03_m8_pciback_neg_offset(volatile int req_offset, volatile int req_size,
                                   uint8_t *ecam_base, uint32_t *out_val) {
    static const pciback_field_t fields[4] = {
        {0x04, 2, pc_canary_observer}, /* PCI_COMMAND */
        {0x10, 4, pc_canary_observer}, /* PCI_BASE_ADDRESS_0 */
        {0x30, 4, pc_canary_observer}, /* PCI_ROM_ADDRESS */
        {0x40, 4, pc_canary_observer}, /* Power Management cap */
    };

    int offset = req_offset;
    int size = req_size;
    if (!pciback_valid_request(offset, size)) {
        return -EINVAL;
    }

    /* Raw MMCONFIG read: ecam_base + (intptr_t)offset compiles to movslq */
    intptr_t signed_off = (intptr_t)offset;
    uint32_t raw_val = 0;
    memcpy(&raw_val, ecam_base + signed_off, (size_t)size);

    /* Virtual field filter loop (mirrors xen_pcibk_config_read 0x5fb7..0x5fee) */
    int req_end = offset + size;
    for (size_t i = 0; i < 4; i++) {
        int field_start = (int)fields[i].offset;
        int field_end = field_start + (int)fields[i].size;
        if (offset < field_end && field_start < req_end) {
            uint32_t tmp = 0;
            pciback_conf_space_field_dispatch(&fields[i], &tmp);
            raw_val = tmp;
        }
    }

    *out_val = raw_val;
    return 0;
}

static void run_case_03(void *ctx) {
    (void)ctx;
    /*
     * Map 2 contiguous pages:
     *   page 0 [map .. map+0x1000): poisoned with &pc_canary_observer
     *   page 1 [map+0x1000 .. map+0x2000): simulated 4 KiB ECAM config space
     */
    uint8_t *map = (uint8_t *)mmap(NULL, 8192, PROT_READ | PROT_WRITE,
                                   MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (map == MAP_FAILED) {
        abort();
    }
    pc_poison_with_canary_fn(map, 4096);
    memset(map + 4096, 0xa5, 4096);
    uint8_t *ecam_base = map + 4096;
    uint32_t val = 0;

    const int neg_aligned_offsets[] = {-0xff0, -0x1000, -4};
    for (size_t i = 0; i < 3; i++) {
        int rc = model_03_m8_pciback_neg_offset(neg_aligned_offsets[i], 4, ecam_base, &val);
#ifdef FIX_APPLIED
        if (rc != -EINVAL) {
            abort();
        }
#else
        /* Pre-fix: -0xff0 and -0x1000 read raw data from the &pc_canary_observer
         * poisoned page without ever invoking a vtable callback! */
        if (rc != 0 || pc_canary_hits() != 0) {
            abort();
        }
#endif
    }

    /* Unaligned or out-of-range offsets including -1, 0x1000, 0x7fffffff,
     * (int)0x80000000U (INT32_MIN), (int)0xffffffffU (-1) */
    if (model_03_m8_pciback_neg_offset(-1, 4, ecam_base, &val) != -EINVAL) {
        abort();
    }
    if (model_03_m8_pciback_neg_offset((int)0xffffffffU, 4, ecam_base, &val) != -EINVAL) {
        abort();
    }
    if (model_03_m8_pciback_neg_offset(0x7fffffff, 4, ecam_base, &val) != -EINVAL) {
        abort();
    }

#ifdef FIX_APPLIED
    if (model_03_m8_pciback_neg_offset(INT32_MIN, 4, ecam_base, &val) != -EINVAL) {
        abort();
    }
    if (model_03_m8_pciback_neg_offset((int)0x80000000U, 4, ecam_base, &val) != -EINVAL) {
        abort();
    }
    if (model_03_m8_pciback_neg_offset(0x1000, 4, ecam_base, &val) != -EINVAL) {
        abort();
    }
    /* Valid non-vtable config offset 0x00 (Vendor/Device ID) succeeds cleanly */
    if (model_03_m8_pciback_neg_offset(0x00, 4, ecam_base, &val) != 0 ||
        val != 0xa5a5a5a5U) {
        abort();
    }
#else
    /* Pre-fix: INT32_MIN (-0x80000000) passes valid_request(INT32_MIN, 4),
     * skips all vtable entries, and faults on pure data read at ecam_base - 2 GiB */
    (void)model_03_m8_pciback_neg_offset(INT32_MIN, 4, ecam_base, &val);
#endif

    munmap(map, 8192);
}

/* =========================================================================
 * CASE 04 (M8 — p2/0003): usbip stub_rx negative transfer_buffer_length
 * sign-extended (movslq) to 64-bit unsigned long long buf_len.
 * ========================================================================= */
#define KMALLOC_MAX_SIZE_MODEL (4ULL * 1024ULL * 1024ULL)

__attribute__((noinline, used))
int model_04_m8_usbip_stub_rx_buflen(volatile int32_t wire_transfer_buffer_length) {
    reset_poisoned_data_arena();

    int32_t len_s32 = wire_transfer_buffer_length;
#ifdef FIX_APPLIED
    if (len_s32 < 0) {
        return -EINVAL; /* SDEV_EVENT_ERROR_TCP */
    }
#endif

    /* Pre-fix: signed 32-bit wire field is sign-extended to u64 buf_len */
    unsigned long long buf_len = (unsigned long long)(long long)len_s32;
    if (buf_len == 0) {
        return 0; /* zero-length transfer buffer skipped safely */
    }

    if (buf_len > KMALLOC_MAX_SIZE_MODEL) {
#ifndef FIX_APPLIED
        /* Kernel page allocator WARN_ON_ONCE(order > MAX_PAGE_ORDER) ud2 trap */
        __builtin_trap();
#else
        return -ENOMEM;
#endif
    }

    uint8_t *buf = (uint8_t *)calloc(1, (size_t)buf_len);
    if (!buf) {
        return -ENOMEM;
    }
    free(buf);
    return 0;
}

static void run_case_04(void *ctx) {
    (void)ctx;
    /* Verify zero length works safely in both modes */
    if (model_04_m8_usbip_stub_rx_buflen(0) != 0) {
        abort();
    }
    if (model_04_m8_usbip_stub_rx_buflen(512) != 0) {
        abort();
    }

    const int32_t neg_inputs[] = {INT32_MIN, -0x1000, -0xff0, -1};
    for (size_t i = 0; i < 4; i++) {
        int rc = model_04_m8_usbip_stub_rx_buflen(neg_inputs[i]);
        if (rc != -EINVAL && rc != -ENOMEM) {
            abort();
        }
    }
}

/* =========================================================================
 * CASE 05 (M8 — 11329c): usbip_common usbip_recv_xbuff unsigned actual_length
 * (0x80000000U / 0xffffffffU) narrowed to signed int & usbip_recv_iso np*size.
 * ========================================================================= */
__attribute__((noinline, used))
int model_05_m8_usbip_actual_length(volatile uint32_t wire_actual_len,
                                    volatile uint32_t transfer_buf_len,
                                    volatile int wire_iso_np) {
    uint32_t act = wire_actual_len;
    uint32_t cap = transfer_buf_len;
    int np = wire_iso_np;
    const int iso_desc_size = 16;

#ifndef FIX_APPLIED
    (void)cap;
    /* Pre-fix usbip_recv_iso: int size = np * sizeof(*iso) overflows signed int
     * for np = 0x10000001 (or produces negative size for np < 0). */
    int iso_alloc_size = np * iso_desc_size;
    /* Pre-fix usbip_recv_xbuff: u32 actual_length narrowed to signed int BEFORE
     * bounds check: 0x80000000U -> INT32_MIN, 0xffffffffU -> -1! */
    int xbuff_size = (int)act;
    if (xbuff_size < 0 || iso_alloc_size < 0) {
        abort();
    }
    return 0;
#else
    if (np < 0) {
        return -EPIPE;
    }
    int iso_alloc_size = 0;
    if (__builtin_mul_overflow(np, iso_desc_size, &iso_alloc_size)) {
        return -EPIPE;
    }
    if (act > cap || act > (uint32_t)INT_MAX) {
        return -EPIPE;
    }
    int xbuff_size = (int)act;
    if (xbuff_size == 0) {
        return 0;
    }
    return 0;
#endif
}

static void run_case_05(void *ctx) {
    (void)ctx;
    /* Valid completion */
    if (model_05_m8_usbip_actual_length(256U, 1024U, 4) != 0) {
        abort();
    }
    if (model_05_m8_usbip_actual_length(0U, 1024U, 0) != 0) {
        abort();
    }
    /* Extreme boundary integers: 0x80000000U, 0xffffffffU, np=-1, np=0x10000001 */
    if (model_05_m8_usbip_actual_length(0x80000000U, 1024U, 0x10000001) != -EPIPE) {
        abort();
    }
    if (model_05_m8_usbip_actual_length(0xffffffffU, 1024U, -1) != -EPIPE) {
        abort();
    }
    if (model_05_m8_usbip_actual_length(0x7fffffffU, 1024U, 1) != -EPIPE) {
        abort();
    }
}

/* =========================================================================
 * CASE 06 (M8 — p1/0004): Xen x86/vpt pt_irq_vector() IO-APIC GSI >= 16
 * indexing 2-element domain->arch.hvm.vpic[isa_irq >> 3] into adjacent
 * vioapic pointer (poisoned with &pc_canary_observer).
 * ========================================================================= */
#define PTSRC_ISA_MODEL    0
#define PTSRC_IOAPIC_MODEL 1
#define HVM_INTSRC_PIC     0

typedef struct {
    uint8_t irq_base;
    uint8_t imr;
    uint8_t irr;
    uint8_t isr;
} vpic_chip_model_t;

typedef struct {
    uintptr_t guard_before[16];
    vpic_chip_model_t vpic[2];
    void (*vioapic_adjacent_ptr)(void); /* Adjacent field in struct hvm_domain */
    uintptr_t guard_after[16];
} hvm_domain_vpt_model_t;

__attribute__((noinline, used))
int model_06_m8_xen_vpt_gsi_vpic(volatile uint8_t pt_irq, volatile int pt_source,
                                 volatile int intsrc) {
    hvm_domain_vpt_model_t hvm;
    pc_poison_with_canary_fn(&hvm, sizeof(hvm));
    hvm.vpic[0].irq_base = 0x20;
    hvm.vpic[1].irq_base = 0x28;
    hvm.vioapic_adjacent_ptr = &pc_canary_observer;

    unsigned int isa_irq = pt_irq;
    if (intsrc == HVM_INTSRC_PIC) {
        (void)pt_source;
#ifdef FIX_APPLIED
        if (pt_source != PTSRC_ISA_MODEL) {
            return -1;
        }
#endif
        /* Pre-fix: when pt_source == PTSRC_ioapic and pt_irq == 20..23,
         * isa_irq >> 3 == 2 reads 1 byte past vpic[2] (low byte of
         * vioapic_adjacent_ptr) as an integer vector — NEVER calling it! */
        unsigned int idx = isa_irq >> 3;
        int vec = (int)hvm.vpic[idx].irq_base + (int)(isa_irq & 7U);
#ifndef FIX_APPLIED
        if (idx >= 2U) {
            abort();
        }
#endif
        return vec;
    }
    return -1;
}

static void run_case_06(void *ctx) {
    (void)ctx;
    /* Valid ISA IRQ 0..15 */
    if (model_06_m8_xen_vpt_gsi_vpic(0, PTSRC_ISA_MODEL, HVM_INTSRC_PIC) != 0x20) {
        abort();
    }
    if (model_06_m8_xen_vpt_gsi_vpic(15, PTSRC_ISA_MODEL, HVM_INTSRC_PIC) != 0x2f) {
        abort();
    }
    /* Non-legacy HPET IO-APIC GSIs: 16, 20, 23, 47, 255 */
    const uint8_t ioapic_gsis[] = {20, 16, 23, 47, 255};
    for (size_t i = 0; i < sizeof(ioapic_gsis); i++) {
        if (model_06_m8_xen_vpt_gsi_vpic(ioapic_gsis[i], PTSRC_IOAPIC_MODEL, HVM_INTSRC_PIC) != -1) {
            abort();
        }
    }
}

/* =========================================================================
 * CASE 07 (M8 — p5): qrexec-agent handle_service_refused()
 * "SOCKET4294967299" 64-to-32-bit sscanf("%d") wraparound to fd 3 (ctrl_vchan)
 * & negative / empty ident EOF truthiness vs strict parse_socket_ident().
 * ========================================================================= */
#define MODEL_CTRL_VCHAN_FD 3
#define MODEL_TRIGGER_FD    4

#ifdef FIX_APPLIED
static int qrexec_parse_socket_ident_fixed(const char *ident) {
    if (strncmp(ident, "SOCKET", 6) != 0)
        return -1;
    const char *p = ident + 6;
    if (*p < '0' || *p > '9')
        return -1;
    long long val = 0;
    for (; *p != '\0'; p++) {
        if (*p < '0' || *p > '9')
            return -1;
        val = val * 10 + (*p - '0');
        if (val > INT_MAX)
            return -1;
    }
    int fd = (int)val;
    if (fd <= 2 || fd == MODEL_TRIGGER_FD || fd == MODEL_CTRL_VCHAN_FD)
        return -1;
    return fd;
}
#endif

__attribute__((noinline, used))
int model_07_m8_qrexec_socket_ident(const char *raw_ident_32) {
    reset_poisoned_data_arena();
    memcpy(g_arena.scratch_ident, raw_ident_32, 32);

#ifndef FIX_APPLIED
    int socket_fd = MODEL_CTRL_VCHAN_FD;
    /* Pre-fix: sscanf("SOCKET4294967299", "SOCKET%d", &socket_fd) wraps
     * 4294967299ULL (0x100000003) -> 3 (closing ctrl_vchan!), and empty ""
     * returns EOF (-1, non-zero truthy!) closing uninitialized socket_fd! */
    if (sscanf(g_arena.scratch_ident, "SOCKET%d", &socket_fd)) {
        if (socket_fd <= 2 || socket_fd == MODEL_CTRL_VCHAN_FD ||
            socket_fd == MODEL_TRIGGER_FD) {
            abort();
        }
        return socket_fd;
    }
    return -1;
#else
    g_arena.scratch_ident[sizeof(g_arena.scratch_ident) - 1] = '\0';
    int socket_fd = qrexec_parse_socket_ident_fixed(g_arena.scratch_ident);
    assert_canary_guards_untouched(g_arena.guard_before, 64);
    assert_canary_guards_untouched(g_arena.guard_mid1, 32);
    return socket_fd;
#endif
}

static void run_case_07(void *ctx) {
    (void)ctx;
    const char *bad_idents[] = {
        "SOCKET4294967299",   /* 0x100000003ULL -> wraps to fd 3 in sscanf! */
        "SOCKET2147483648",   /* 0x80000000U (> INT_MAX) */
        "SOCKET4294967295",   /* 0xffffffffU -> -1 */
        "SOCKET-2147483648",  /* INT32_MIN */
        "SOCKET-4096",        /* -0x1000 */
        "SOCKET-4080",        /* -0xff0 */
        "SOCKET-1",           /* -1 */
        "SOCKET0",            /* stdin */
        "SOCKET3",            /* ctrl_vchan */
        "SOCKET4",            /* trigger_fd */
        "SOCKET9garbage",
        "",                   /* sscanf returns EOF (-1, truthy!) */
    };
    for (size_t i = 0; i < sizeof(bad_idents) / sizeof(bad_idents[0]); i++) {
        char buf[32];
        memset(buf, 0, sizeof(buf));
        memcpy(buf, bad_idents[i], strlen(bad_idents[i]));
        if (model_07_m8_qrexec_socket_ident(buf) != -1) {
            abort();
        }
    }

    /* Non-NUL-terminated 32-byte buffer filled with "SOCKET999..." */
    char non_nul[32];
    memset(non_nul, '9', sizeof(non_nul));
    memcpy(non_nul, "SOCKET", 6);
    if (model_07_m8_qrexec_socket_ident(non_nul) != -1) {
        abort();
    }

    /* Legitimate accepted client socket fd 9 */
    char ok_buf[32];
    memset(ok_buf, 0, sizeof(ok_buf));
    memcpy(ok_buf, "SOCKET9", 7);
    if (model_07_m8_qrexec_socket_ident(ok_buf) != 9) {
        abort();
    }
}

/* =========================================================================
 * CASE 08 (M8 — 11331a): qrexec-daemon policy_pending[i] OOB read when
 * i == policy_pending_max + 1 == MAX_CLIENTS & uint32_t len boundary checks.
 * ========================================================================= */
#define MODEL_MAX_CLIENTS 8

#ifdef FIX_APPLIED
static bool qrexec_is_valid_connect_ident(const char *buf, uint32_t len) {
    if (len == 0 || len > 32U)
        return false;
    const char *nul = (const char *)memchr(buf, '\0', len);
    if (nul == NULL)
        return false;
    for (size_t j = (size_t)(nul - buf) + 1; j < len; j++) {
        if (buf[j] != '\0')
            return false;
    }
    return true;
}
#endif

__attribute__((noinline, used))
int model_08_m8_qrexec_policy_pending(const char *buf, volatile uint32_t wire_len,
                                      volatile int pending_max_in) {
    reset_poisoned_data_arena();
    int policy_pending_max = pending_max_in;
    for (int k = 0; k < MODEL_MAX_CLIENTS; k++) {
        g_arena.policy_pending[k].pid = 100 + k;
        g_arena.policy_pending[k].response_sent = 0;
        snprintf(g_arena.policy_pending[k].ident, 32, "SOCKET%d", 10 + k);
    }

    uint32_t len = wire_len;
#ifdef FIX_APPLIED
    if (!qrexec_is_valid_connect_ident(buf, len)) {
        return -EINVAL;
    }
#endif

    int i;
    for (i = 0; i <= policy_pending_max; i++) {
        if (g_arena.policy_pending[i].pid &&
            g_arena.policy_pending[i].response_sent == 0 &&
#ifdef FIX_APPLIED
            strcmp(g_arena.policy_pending[i].ident, buf) == 0
#else
            strncmp(g_arena.policy_pending[i].ident, buf, len <= 32U ? len : 32U) == 0
#endif
        ) {
            break;
        }
    }

    if (i > policy_pending_max) {
#ifndef FIX_APPLIED
        /* Pre-fix: reads out-of-bounds policy_pending[8].ident right into
         * g_arena.guard_after[] (poisoned with &pc_canary_observer) as a "%s"
         * data string — trips ASan/UBSan bounds check, 0 canary calls! */
        qubes_qrexec_log_model(1, 0, "qrexec-daemon.c", 611,
                               "handle_cmdline_body_from_client",
                               "Connection with ident %s not requested",
                               g_arena.policy_pending[i].ident);
        if (i >= MODEL_MAX_CLIENTS) {
            abort();
        }
#else
        qubes_qrexec_log_model(1, 0, "qrexec-daemon.c", 632,
                               "handle_cmdline_body_from_client",
                               "Connection with ident %s not requested", buf);
#endif
        return -ENOENT;
    }

    assert_canary_guards_untouched(g_arena.guard_after, 64);
    return 0;
}

static void run_case_08(void *ctx) {
    (void)ctx;
    /* Unmatched ident when table is full (policy_pending_max == 7 -> i == 8) */
    const char *unknown = "SOCKET99";
    if (model_08_m8_qrexec_policy_pending(unknown, 9U, MODEL_MAX_CLIENTS - 1) != -ENOENT) {
        abort();
    }
    /* Boundary wire lengths: 0, 0x7fffffff, 0x80000000U, 0xffffffffU */
    if (model_08_m8_qrexec_policy_pending(unknown, 0U, 2) != -EINVAL) {
        abort();
    }
    if (model_08_m8_qrexec_policy_pending(unknown, 0x7fffffffU, 2) != -EINVAL) {
        abort();
    }
    if (model_08_m8_qrexec_policy_pending(unknown, 0x80000000U, 2) != -EINVAL) {
        abort();
    }
    if (model_08_m8_qrexec_policy_pending(unknown, 0xffffffffU, 2) != -EINVAL) {
        abort();
    }
    /* Matched valid ident */
    if (model_08_m8_qrexec_policy_pending("SOCKET12", 9U, MODEL_MAX_CLIENTS - 1) != 0) {
        abort();
    }
}

/* =========================================================================
 * CASE 09 (M8 — 11330a): qubes-guid parse_cmdline_prop -p cardinal LP64
 * malloc(nelements * 4) vs sizeof(long) (8 bytes) & explicit malloc(0)
 * heap-canary isolation proof.
 * ========================================================================= */
__attribute__((noinline, used))
int model_09_m8_guid_nelements(const char *prop_csv, volatile size_t zero_alloc_sz) {
    uintptr_t *before_chunk = (uintptr_t *)malloc(32 * sizeof(uintptr_t));
    /* Explicit malloc(0) boundary probe surrounded by poisoned heap chunks */
    void *zero_chunk = malloc(zero_alloc_sz);
    uintptr_t *after_chunk = (uintptr_t *)malloc(32 * sizeof(uintptr_t));
    if (!before_chunk || !after_chunk) {
        abort();
    }
    pc_poison_with_canary_fn(before_chunk, 32 * sizeof(uintptr_t));
    pc_poison_with_canary_fn(after_chunk, 32 * sizeof(uintptr_t));

    char *copy = strdup(prop_csv);
    if (!copy) {
        abort();
    }

#ifdef FIX_APPLIED
    if (copy[0] == '\0' || copy[0] == ',') {
        free(copy);
        free(zero_chunk);
        free(after_chunk);
        free(before_chunk);
        return -EINVAL;
    }
#endif

    int nelements = 1;
    for (int i = 0; copy[i] != '\0'; i++) {
        if (copy[i] == ',') {
#ifdef FIX_APPLIED
            if (copy[i + 1] == ',' || copy[i + 1] == '\0') {
                free(copy);
                free(zero_chunk);
                free(after_chunk);
                free(before_chunk);
                return -EINVAL;
            }
#endif
            nelements++;
        }
    }

#ifndef FIX_APPLIED
    /* Pre-fix LP64 bug: allocates 4 bytes per element for 8-byte long array! */
    size_t alloc_bytes = (size_t)nelements * 4U;
#else
    size_t alloc_bytes = 0;
    if (__builtin_mul_overflow((size_t)nelements, sizeof(long), &alloc_bytes)) {
        free(copy);
        free(zero_chunk);
        free(after_chunk);
        free(before_chunk);
        return -ENOMEM;
    }
#endif

    long *value_c = (long *)malloc(alloc_bytes);
    if (!value_c) {
        abort();
    }

    int idx = 0;
    char *saveptr = NULL;
    for (char *tok = strtok_r(copy, ",", &saveptr); tok != NULL;
         tok = strtok_r(NULL, ",", &saveptr)) {
        char *endptr = NULL;
        errno = 0;
        unsigned long parsed = strtoul(tok, &endptr, 0);
        (void)endptr;
#ifdef FIX_APPLIED
        if (errno != 0 || endptr == tok || *endptr != '\0') {
            free(value_c);
            free(copy);
            free(zero_chunk);
            free(after_chunk);
            free(before_chunk);
            return -EINVAL;
        }
#endif
        value_c[idx++] = (long)parsed;
    }

#ifndef FIX_APPLIED
    if ((size_t)idx * sizeof(long) > alloc_bytes) {
        free(value_c);
        free(copy);
        free(zero_chunk);
        free(after_chunk);
        free(before_chunk);
        abort();
    }
#endif

    assert_canary_guards_untouched(before_chunk, 32);
    assert_canary_guards_untouched(after_chunk, 32);
    free(value_c);
    free(copy);
    free(zero_chunk);
    free(after_chunk);
    free(before_chunk);
    return 0;
}

static void run_case_09(void *ctx) {
    (void)ctx;
    if (model_09_m8_guid_nelements("1,2,3,4", 0) != 0) {
        abort();
    }
#ifdef FIX_APPLIED
    if (model_09_m8_guid_nelements("", 0) != -EINVAL) {
        abort();
    }
    if (model_09_m8_guid_nelements("1,,2", 0) != -EINVAL) {
        abort();
    }
    if (model_09_m8_guid_nelements("1,bad", 0) != -EINVAL) {
        abort();
    }
#endif
}

/* =========================================================================
 * CASE 10 (M8 — 11330b): qubes-gui-agent-linux handle_clipboard_data()
 * 32-bit unsigned wraparound (len = 0xffffffffU -> len + 1 == 0 -> malloc(0))
 * + read_data(int size) negative signed narrowing (-1, INT32_MIN).
 * ========================================================================= */
#define MAX_CLIPBOARD_BUFFER_SIZE_MODEL 65000U

static int gui_agent_read_data_model(char *buf, int size) {
#ifdef FIX_APPLIED
    if (size < 0) {
        return -EINVAL;
    }
#endif
    int written = 0;
    while (written < size) {
        buf[written] = 'A';
        written++;
    }
    return written;
}

__attribute__((noinline, used))
int model_10_m8_gui_agent_clipboard(volatile unsigned int wire_len,
                                    volatile int direct_rw_size) {
    (void)direct_rw_size;
    uintptr_t *before = (uintptr_t *)malloc(32 * sizeof(uintptr_t));
    uintptr_t *after = (uintptr_t *)malloc(32 * sizeof(uintptr_t));
    if (!before || !after) {
        abort();
    }
    pc_poison_with_canary_fn(before, 32 * sizeof(uintptr_t));
    pc_poison_with_canary_fn(after, 32 * sizeof(uintptr_t));

#ifdef FIX_APPLIED
    if (direct_rw_size < 0) {
        int r = gui_agent_read_data_model((char *)before, direct_rw_size);
        free(after);
        free(before);
        return r;
    }
    if (wire_len > MAX_CLIPBOARD_BUFFER_SIZE_MODEL + 1U) {
        free(after);
        free(before);
        return -EINVAL;
    }
    char *clip = (char *)malloc((size_t)wire_len + 1U);
#else
    /* Pre-fix: 32-bit unsigned addition wraps 0xffffffffU + 1U -> 0U -> malloc(0)! */
    unsigned int wrapped_alloc = wire_len + 1U;
    char *clip = (char *)malloc(wrapped_alloc);
#endif
    if (!clip) {
        free(after);
        free(before);
        return -ENOMEM;
    }

    /* Pre-fix: when wire_len == 0xffffffffU, (int)wire_len == -1, so
     * gui_agent_read_data_model() exits loop immediately (0 < -1 is false),
     * and clip[wire_len] = '\0' attempts a 1-byte NUL store at clip + 4 GiB-1! */
    if (gui_agent_read_data_model(clip, (int)wire_len) < 0) {
        free(clip);
        free(after);
        free(before);
        return -EINVAL;
    }
    clip[wire_len] = '\0';

    assert_canary_guards_untouched(before, 32);
    assert_canary_guards_untouched(after, 32);
    free(clip);
    free(after);
    free(before);
    return 0;
}

static void run_case_10(void *ctx) {
    (void)ctx;
    /* Valid zero and normal clipboard lengths */
    if (model_10_m8_gui_agent_clipboard(0U, 0) != 0) {
        abort();
    }
    if (model_10_m8_gui_agent_clipboard(128U, 0) != 0) {
        abort();
    }
    /* Extreme boundary integers: 0xffffffffU (+1 -> 0 wrap!), 0x80000000U, 0x7fffffffU */
    if (model_10_m8_gui_agent_clipboard(0xffffffffU, 0) != -EINVAL) {
        abort();
    }
    if (model_10_m8_gui_agent_clipboard(0x80000000U, 0) != -EINVAL) {
        abort();
    }
    if (model_10_m8_gui_agent_clipboard(0x7fffffffU, 0) != -EINVAL) {
        abort();
    }
    /* Negative read_data/write_data sizes: INT32_MIN, -0x1000, -0xff0, -1 */
    const int neg_sizes[] = {INT32_MIN, -0x1000, -0xff0, -1};
    for (size_t i = 0; i < 4; i++) {
        if (model_10_m8_gui_agent_clipboard(16U, neg_sizes[i]) != -EINVAL) {
            abort();
        }
    }
}

/* =========================================================================
 * CASE 11 (M8 — p5): qubes-linux-utils gptfixer tiny device sectors (< 6,
 * sectors >> 3 -> 0) & inverted partition entry StartingLBA > EndingLBA
 * (e.g. 4294967299ULL / SIZE_MAX > EndingLBA).
 * ========================================================================= */
__attribute__((noinline, used))
int model_11_m8_gptfixer_lba(volatile uint64_t sectors,
                             volatile uint32_t sector_size,
                             volatile uint64_t starting_lba,
                             volatile uint64_t ending_lba) {
    reset_poisoned_data_arena();

#ifdef FIX_APPLIED
    if (sectors < 6ULL) {
        return -EINVAL;
    }
#else
    assert(sectors >= 6ULL);
#endif

    uint64_t first_usable = 2ULL;
    uint64_t last_usable = sectors - 3ULL;

    if (starting_lba < first_usable || ending_lba > last_usable) {
        return -EINVAL;
    }
#ifdef FIX_APPLIED
    if (starting_lba > ending_lba) {
        return -EINVAL;
    }
    uint64_t old_sectors = (sector_size == 4096U) ? (sectors << 3) : (sectors >> 3);
    if (old_sectors < 6ULL) {
        return -EINVAL;
    }
#else
    /* Pre-fix: inverted partition entry (starting_lba > ending_lba) passes
     * both endpoint checks when first_usable <= ending_lba < starting_lba <= last_usable
     * and later trips assert(first_start_byte_offset < last_end_byte_offset)! */
    uint64_t start_byte = starting_lba * (uint64_t)sector_size;
    uint64_t end_byte = (ending_lba + 1ULL) * (uint64_t)sector_size;
    assert(start_byte < end_byte);
#endif

    assert_canary_guards_untouched(g_arena.guard_before, 64);
    return 0;
}

static void run_case_11(void *ctx) {
    (void)ctx;
    /* Valid 4096-sector disk with partition [34..2047] */
    if (model_11_m8_gptfixer_lba(4096ULL, 512U, 34ULL, 2047ULL) != 0) {
        abort();
    }
    /* Tiny sector counts (0, 4) and 512->4096 conversion (16 >> 3 == 2 < 6) */
    if (model_11_m8_gptfixer_lba(4ULL, 512U, 2ULL, 2ULL) != -EINVAL) {
        abort();
    }
    if (model_11_m8_gptfixer_lba(0ULL, 512U, 2ULL, 2ULL) != -EINVAL) {
        abort();
    }
    if (model_11_m8_gptfixer_lba(16ULL, 512U, 2ULL, 10ULL) != -EINVAL) {
        abort();
    }
    /* Inverted LBA ranges including 4294967299ULL > 100ULL and SIZE_MAX */
    if (model_11_m8_gptfixer_lba(5000000000ULL, 512U, 4294967299ULL, 100ULL) != -EINVAL) {
        abort();
    }
    if (model_11_m8_gptfixer_lba(5000000000ULL, 512U, (uint64_t)SIZE_MAX, 100ULL) != -EINVAL) {
        abort();
    }
}

/* =========================================================================
 * Main Runner: executes all 11 M2 & M8 cases inside pc_guard_run_forked()
 * ========================================================================= */
typedef struct {
    const char *label;
    void (*fn)(void *);
    void *ctx;
} test_entry_t;

int main(void) {
    const char *fmt_payload = "%n%n%n%s%x%p";
    volatile size_t ident_len = 32;

    const test_entry_t tests[] = {
        {"case_01_m2_fortify3_writable_percent_n",    run_case_01, (void *)fmt_payload},
        {"case_02_m2_qubes_log_wrappers_bounds",      run_case_02, (void *)&ident_len},
        {"case_03_m8_pciback_negative_cfg_offset",    run_case_03, NULL},
        {"case_04_m8_usbip_stub_rx_neg_buflen",       run_case_04, NULL},
        {"case_05_m8_usbip_actual_length_signext",    run_case_05, NULL},
        {"case_06_m8_xen_vpt_gsi_vpic_oob",           run_case_06, NULL},
        {"case_07_m8_qrexec_parse_socket_ident_wrap", run_case_07, NULL},
        {"case_08_m8_qrexec_policy_pending_index",    run_case_08, NULL},
        {"case_09_m8_guid_nelements_and_malloc0",     run_case_09, NULL},
        {"case_10_m8_gui_agent_clipboard_u32_wrap",   run_case_10, NULL},
        {"case_11_m8_gptfixer_lba_wrap_and_sectors",  run_case_11, NULL},
    };

    int failures = 0;
    for (size_t i = 0; i < sizeof(tests) / sizeof(tests[0]); i++) {
        pc_guard_report_t rep;
        if (pc_guard_run_forked(tests[i].fn, tests[i].ctx, &rep) != 0) {
            fprintf(stderr, "ERROR: pc_guard_run_forked failed on %s\n", tests[i].label);
            return 2;
        }
        pc_guard_print_report(tests[i].label, &rep);

        if (rep.pc_controlled != 0 || rep.canary_hits != 0 ||
            ((rep.msg_valid || IS_FIX_APPLIED) && rep.pc_in_rx_text != 1) || rep.indirect_branch_fault != 0) {
            fprintf(stderr, "FATAL: PC invariance violated in %s!\n", tests[i].label);
            failures++;
        }
#ifdef FIX_APPLIED
        if (rep.exit_status != 0) {
            fprintf(stderr, "FAIL: post-fix case %s exited %d\n",
                    tests[i].label, rep.exit_status);
            failures++;
        }
#else
        if (rep.exit_status == 0) {
            fprintf(stderr, "FAIL: pre-fix case %s unexpectedly exited 0\n",
                    tests[i].label);
            failures++;
        }
#endif
    }

    return failures ? 1 : 0;
}
