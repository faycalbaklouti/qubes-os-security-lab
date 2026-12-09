/*
 * Lane 17a: Obscure Userspace ABI / Binary PC-Control Mechanism Proof Suite
 * (lane-17-obscure-m1-m3-m4a-m7-userspace-abi)
 *
 * Strictly non-weaponized defensive verifier: zero shellcode, zero ROP chains,
 * zero offensive payloads. Uses ../../common/pc_guard.h.
 *
 * Proves absence of Program Counter (PC / RIP) control across four obscure
 * x86-64 userspace ABI & runtime mechanisms in Qubes OS 4.3.2:
 *
 *   M1  - Saved Frame Pointer (RBP) Partial/Full Overwrite ("Two-Frame
 *         leave; ret Stack Pivot") vs GCC/Clang -fstack-protector-strong
 *         %fs:0x28 canary placement (-0x8(%rbp)) & pre-leave epilogue check,
 *         plus real Qubes post-fix bounds checks (#11330b handle_window_flags
 *         and 07-LOW qubes-gpg-split 2.0.88 process_in).
 *   M3  - GOT / .got.plt / .fini_array / .init_array / .data.rel.ro Full RELRO
 *         (-Wl,-z,relro,-z,now) hardware PROT_READ data-write #PF (SIGSEGV,
 *         SEGV_ACCERR, pc_in_rx_text=1, ind_br_fault=0, PC_CONTROLLED=0).
 *   M4a - Modern Glibc (>= 2.34, Qubes R4.3 Fedora 41/44 & Debian 13) removal
 *         of __free_hook / __malloc_hook, Safe-Linking ((pos >> 12) ^ ptr)
 *         alignment/integrity abort, _IO_vtable_check (__libc_IO_vtables)
 *         forged-vtable abort, and post-fix clean heap execution (#11330a
 *         qubes-guid parse_cmdline_prop & 32-MEDIUM input-proxy --name).
 *   M7  - setjmp / longjmp jmp_buf (JB_PC / JB_RSP) PTR_MANGLE (%fs:0x30) +
 *         fortified __longjmp_chk & async-signal-handler reentrancy safety
 *         (qrexec-daemon atomic-flag-only SIGCHLD/SIGTERM handlers).
 */

#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif

#include "../../common/pc_guard.h"

#include <ctype.h>
#include <dlfcn.h>
#include <elf.h>
#include <link.h>
#include <setjmp.h>
#include <stdbool.h>
#include <stddef.h>
#include <sys/mman.h>

#if defined(__SANITIZE_ADDRESS__)
#define LANE17A_ASAN_ACTIVE 1
#elif defined(__has_feature)
#if __has_feature(address_sanitizer)
#define LANE17A_ASAN_ACTIVE 1
#endif
#endif
#ifndef LANE17A_ASAN_ACTIVE
#define LANE17A_ASAN_ACTIVE 0
#endif

__attribute__((noinline))
static size_t opaque_size(size_t n) {
    volatile size_t v = n;
    return v;
}

__attribute__((noinline))
static uintptr_t opaque_uptr(uintptr_t v_in) {
    volatile uintptr_t v = v_in;
    return v;
}

static atomic_int g_benign_dispatch_hits = 0;

__attribute__((noinline, used))
static void benign_relro_target(void) {
    atomic_fetch_add(&g_benign_dispatch_hits, 1);
}

/* ==========================================================================
 * M1: Saved Frame Pointer (RBP) Partial/Full Overwrite ("Two-Frame leave; ret
 *     Stack Pivot") & Real Qubes Stack Bounds (#11330b, 07-LOW 2.0.88)
 * ========================================================================== */

typedef struct {
    int partial_lsb_only;
    uintptr_t pivot_frame_addr;
    const unsigned char *fill_bytes;
    size_t requested_len;
    int rc;
} m1_pivot_ctx_t;

/*
 * m1_inner_target: compiled under -O2/-O1 -fstack-protector-strong
 * -fno-omit-frame-pointer (and separately under -fno-stack-protector for
 * positive two-frame pivot calibration).
 *
 * Stack frame geometry on x86-64 with -fstack-protector-strong
 * -fno-omit-frame-pointer:
 *   +0x08(%rbp) : saved RIP (return address into m1_outer_caller)
 *    0x00(%rbp) : saved RBP (points to m1_outer_caller's frame)
 *   -0x08(%rbp) : %fs:0x28 stack canary (or strictly between local_buf & saved RBP)
 *   <local_buf> : local_buf[32]
 *
 * Epilogue order in BOTH GCC and Clang:
 *   mov -0x8(%rbp), %rax
 *   sub/xor %fs:0x28, %rax
 *   jne __stack_chk_fail      <-- EXECUTES STRICTLY BEFORE leave / pop %rbp!
 *   leave / pop %rbp
 *   ret
 */
__attribute__((noinline, used))
int m1_inner_target(m1_pivot_ctx_t *ctx) {
    volatile unsigned char local_buf[32];
    for (size_t i = 0; i < sizeof(local_buf); i++) {
        local_buf[i] = 0x11;
    }

    size_t write_len = opaque_size(ctx->requested_len);

#ifdef FIX_APPLIED
    if (write_len > sizeof(local_buf)) {
        ctx->rc = -EINVAL;
        return -EINVAL;
    }
    for (size_t i = 0; i < write_len; i++) {
        local_buf[i] = ctx->fill_bytes[i];
    }
    ctx->rc = 0;
    return (int)local_buf[0];
#else
#if LANE17A_ASAN_ACTIVE
    for (size_t i = 0; i < write_len; i++) {
        local_buf[i] = ctx->fill_bytes ? ctx->fill_bytes[i & 31U] : 0x5a;
    }
#else
    uintptr_t frame_rbp = (uintptr_t)__builtin_frame_address(0);
    uintptr_t buf_addr = (uintptr_t)&local_buf[0];
    if (write_len > sizeof(local_buf) && frame_rbp > buf_addr && (frame_rbp - buf_addr) <= 256U) {
        size_t dist_to_saved_rbp = (size_t)(frame_rbp - buf_addr);
        volatile unsigned char *p = &local_buf[0];
        /* Linear write from local_buf[0] up to 0x0(%rbp) (crosses %fs:0x28 canary!) */
        for (size_t i = 0; i < dist_to_saved_rbp; i++) {
            p[i] = 0x42;
        }
        if (ctx->partial_lsb_only) {
            /* 1-byte LSB partial overwrite of saved RBP at 0x0(%rbp); saved RIP untouched */
            p[dist_to_saved_rbp] = (unsigned char)(ctx->pivot_frame_addr & 0xffU);
        } else {
            /* Full 8-byte overwrite of saved RBP at 0x0(%rbp)..0x7(%rbp); saved RIP untouched */
            uintptr_t target_rbp = ctx->pivot_frame_addr;
            for (size_t b = 0; b < sizeof(uintptr_t); b++) {
                p[dist_to_saved_rbp + b] = (unsigned char)((target_rbp >> (b * 8U)) & 0xffU);
            }
        }
    }
#endif
    ctx->rc = 0;
    return (int)local_buf[0];
#endif
}

__attribute__((noinline, used))
int m1_outer_caller(int partial_lsb_only) {
    volatile uintptr_t fake_pool[64];
    uintptr_t my_saved_rbp = *(const uintptr_t *)__builtin_frame_address(0);
    for (size_t i = 0; i < 64; i += 2) {
        fake_pool[i] = my_saved_rbp;
        fake_pool[i + 1] = (uintptr_t)&pc_canary_observer;
    }

    uintptr_t pool_lo = (uintptr_t)&fake_pool[4];
    uintptr_t chosen = (pool_lo + 15ULL) & ~15ULL;
    volatile uintptr_t *ff = (volatile uintptr_t *)chosen;
    ff[0] = my_saved_rbp;
    ff[1] = (uintptr_t)&pc_canary_observer;

    uintptr_t caller_rbp = (uintptr_t)__builtin_frame_address(0);
    if (partial_lsb_only) {
        uintptr_t hi_prefix = caller_rbp & ~0xffULL;
        uintptr_t pool_start = (uintptr_t)&fake_pool[0];
        uintptr_t pool_end = (uintptr_t)&fake_pool[62];
        for (uintptr_t cand = hi_prefix; cand <= hi_prefix + 0xf0ULL; cand += sizeof(uintptr_t)) {
            if (cand >= pool_start && cand <= pool_end) {
                volatile uintptr_t *cff = (volatile uintptr_t *)cand;
                cff[0] = my_saved_rbp;
                cff[1] = (uintptr_t)&pc_canary_observer;
                chosen = cand;
                break;
            }
        }
    }

    unsigned char fill[64];
    memset(fill, 0x42, sizeof(fill));
    m1_pivot_ctx_t ctx;
    memset(&ctx, 0, sizeof(ctx));
    ctx.partial_lsb_only = partial_lsb_only;
    ctx.pivot_frame_addr = chosen;
    ctx.fill_bytes = fill;
    ctx.requested_len = 48;

    int r = m1_inner_target(&ctx);
    return r + (int)(fake_pool[0] & 0);
}

static void child_m1_full_pivot(void *arg) {
    (void)arg;
    (void)m1_outer_caller(0);
}

static void child_m1_partial_lsb_pivot(void *arg) {
    (void)arg;
    (void)m1_outer_caller(1);
}

/*
 * M1-C: Real Qubes Defect #11330b / 09-LOW (qubes-gui-agent-linux vmside.c:
 * handle_window_flags Atom new_state_list[12]) executed inside a two-frame
 * outer_caller -> handle_window_flags_m1_inner call chain.
 */
#define XA_ATOM_MODEL            4U
#define MAX_WM_STATE_ITEMS_FIX   64U

__attribute__((noinline, used))
int handle_window_flags_m1_inner(uint32_t act_type,
                                 int act_fmt,
                                 unsigned long nitems,
                                 const uint64_t *prop_words,
                                 uint32_t flags_set) {
#ifdef FIX_APPLIED
    volatile uint64_t new_state_list[MAX_WM_STATE_ITEMS_FIX + 3U];
    if (act_type != XA_ATOM_MODEL || act_fmt != 32) {
        return 0;
    }
    if (nitems > MAX_WM_STATE_ITEMS_FIX) {
        nitems = MAX_WM_STATE_ITEMS_FIX;
    }
#else
    volatile uint64_t new_state_list[12];
    (void)act_type;
    (void)act_fmt;
#endif
    unsigned long j = 0;
    unsigned long lim = opaque_size((size_t)nitems);
    for (unsigned long i = 0; i < lim; i++) {
        if (prop_words[i] == 0xdeadULL) {
            continue;
        }
        new_state_list[j++] = prop_words[i];
    }
    if (flags_set & 0x1U) {
        new_state_list[j++] = 0x101ULL;
    }
    if (flags_set & 0x2U) {
        new_state_list[j++] = 0x102ULL;
    }
    if (flags_set & 0x4U) {
        new_state_list[j++] = 0x103ULL;
    }
    return (int)(new_state_list[0] & 0x7fffffffULL);
}

__attribute__((noinline, used))
int handle_window_flags_m1_outer(void) {
    volatile uintptr_t fake_frame[4];
    fake_frame[0] = *(const uintptr_t *)__builtin_frame_address(0);
    fake_frame[1] = (uintptr_t)&pc_canary_observer;
    fake_frame[2] = fake_frame[0];
    fake_frame[3] = (uintptr_t)&pc_canary_observer;

    uint64_t poisoned_words[40];
    for (size_t i = 0; i < 40; i++) {
        poisoned_words[i] = (i & 1U)
                                ? (uint64_t)(uintptr_t)&pc_canary_observer
                                : (uint64_t)(uintptr_t)&fake_frame[0];
    }

    (void)handle_window_flags_m1_inner(XA_ATOM_MODEL, 32, 10, poisoned_words, 0x7U);
    return handle_window_flags_m1_inner(31U, 8, 40, poisoned_words, 0x3U);
}

static void child_m1_11330b_two_frame(void *arg) {
    (void)arg;
    (void)handle_window_flags_m1_outer();
}

/*
 * M1-D: Real Qubes Defect 07-LOW (qubes-app-linux-split-gpg < 2.0.88
 * src/multiplex.c:process_in `(&untrusted_hdr) + total_read_len` 8-byte struct
 * pointer scaling on split header reads) inside a two-frame outer -> inner chain.
 */
struct splitgpg_hdr_model {
    int32_t len;
    int32_t fd_num;
};

__attribute__((noinline, used))
int splitgpg_process_in_m1_inner(int pipe_rfd) {
    char buf[4096];
    struct splitgpg_hdr_model untrusted_hdr;
    memset(buf, 0, sizeof(buf));
    memset(&untrusted_hdr, 0, sizeof(untrusted_hdr));

    unsigned total_read_len = 0;
    while (total_read_len < sizeof(untrusted_hdr)) {
#ifdef FIX_APPLIED
        void *dst = ((unsigned char *)&untrusted_hdr) + total_read_len;
#else
        void *dst = (&untrusted_hdr) + total_read_len;
#endif
        ssize_t r = read(pipe_rfd, dst, sizeof(struct splitgpg_hdr_model) - total_read_len);
        if (r <= 0) {
            return -EIO;
        }
        total_read_len += (unsigned)r;
    }

    if (untrusted_hdr.len < 0 || untrusted_hdr.len > (int32_t)sizeof(buf)) {
        return -EINVAL;
    }
    return (int)buf[0] + untrusted_hdr.len;
}

__attribute__((noinline, used))
int splitgpg_process_in_m1_outer(void) {
    volatile uintptr_t fake_frame[2];
    fake_frame[0] = *(const uintptr_t *)__builtin_frame_address(0);
    fake_frame[1] = (uintptr_t)&pc_canary_observer;

    int pfd[2];
    if (pipe(pfd) != 0) {
        return -1;
    }
    unsigned char hdr_bytes[8];
#ifdef FIX_APPLIED
    struct splitgpg_hdr_model clean_hdr = { .len = 0, .fd_num = 0 };
    memcpy(hdr_bytes, &clean_hdr, sizeof(hdr_bytes));
#else
    uintptr_t fn = (uintptr_t)&pc_canary_observer;
    memcpy(hdr_bytes, &fn, sizeof(hdr_bytes));
#endif

    pid_t writer = fork();
    if (writer == 0) {
        close(pfd[0]);
        ssize_t w1 = write(pfd[1], &hdr_bytes[0], 1);
        usleep(5000);
        ssize_t w2 = write(pfd[1], &hdr_bytes[1], 7);
        (void)w1;
        (void)w2;
        close(pfd[1]);
        _exit(0);
    }
    close(pfd[1]);
    int rc = splitgpg_process_in_m1_inner(pfd[0]);
    close(pfd[0]);
    if (writer > 0) {
        int st = 0;
        (void)waitpid(writer, &st, 0);
    }
    return rc + (int)(fake_frame[0] & 0);
}

static void child_m1_07low_two_frame(void *arg) {
    (void)arg;
    (void)splitgpg_process_in_m1_outer();
}

/* ==========================================================================
 * M3: Full RELRO (-Wl,-z,relro,-z,now) .data.rel.ro & Live .got Write #PF
 * ========================================================================== */

typedef void (*dispatch_fn_t)(void);

__attribute__((section(".data.rel.ro"), aligned(8), used))
static const dispatch_fn_t g_relro_dispatch_tbl[2] = {
    benign_relro_target,
    benign_relro_target,
};

typedef struct {
    uintptr_t relro_lo;
    uintptr_t relro_hi;
    uintptr_t got_slot;
    int found_relro;
    int bind_now;
} relro_info_t;

static int find_main_relro_cb(struct dl_phdr_info *info, size_t size, void *data) {
    (void)size;
    relro_info_t *out = (relro_info_t *)data;
    if (!info->dlpi_name || info->dlpi_name[0] != '\0') {
        return 0;
    }
    const ElfW(Dyn) *dyn = NULL;
    for (int i = 0; i < info->dlpi_phnum; i++) {
        const ElfW(Phdr) *ph = &info->dlpi_phdr[i];
        if (ph->p_type == PT_GNU_RELRO) {
            out->relro_lo = (uintptr_t)(info->dlpi_addr + ph->p_vaddr);
            out->relro_hi = (uintptr_t)(out->relro_lo + ph->p_memsz);
            out->found_relro = 1;
        } else if (ph->p_type == PT_DYNAMIC) {
            dyn = (const ElfW(Dyn) *)(uintptr_t)(info->dlpi_addr + ph->p_vaddr);
        }
    }
    if (dyn && out->found_relro) {
        const ElfW(Rela) *jmprel = NULL;
        size_t pltrelsz = 0;
        const ElfW(Rela) *rela = NULL;
        size_t relasz = 0;
        for (const ElfW(Dyn) *d = dyn; d->d_tag != DT_NULL; d++) {
            if (d->d_tag == DT_BIND_NOW) {
                out->bind_now = 1;
            } else if (d->d_tag == DT_FLAGS && (d->d_un.d_val & DF_BIND_NOW)) {
                out->bind_now = 1;
            } else if (d->d_tag == DT_FLAGS_1 && (d->d_un.d_val & DF_1_NOW)) {
                out->bind_now = 1;
            } else if (d->d_tag == DT_JMPREL) {
                jmprel = (const ElfW(Rela) *)(uintptr_t)d->d_un.d_ptr;
            } else if (d->d_tag == DT_PLTRELSZ) {
                pltrelsz = (size_t)d->d_un.d_val;
            } else if (d->d_tag == DT_RELA) {
                rela = (const ElfW(Rela) *)(uintptr_t)d->d_un.d_ptr;
            } else if (d->d_tag == DT_RELASZ) {
                relasz = (size_t)d->d_un.d_val;
            }
        }
        if (jmprel && (uintptr_t)jmprel < info->dlpi_addr) {
            jmprel = (const ElfW(Rela) *)((uintptr_t)jmprel + info->dlpi_addr);
        }
        if (rela && (uintptr_t)rela < info->dlpi_addr) {
            rela = (const ElfW(Rela) *)((uintptr_t)rela + info->dlpi_addr);
        }
        for (size_t i = 0; jmprel && (i + 1) * sizeof(ElfW(Rela)) <= pltrelsz; i++) {
            uintptr_t slot = (uintptr_t)(info->dlpi_addr + jmprel[i].r_offset);
            if (slot >= out->relro_lo && slot + sizeof(uintptr_t) <= out->relro_hi && *(const uintptr_t *)slot != 0) {
                out->got_slot = slot;
                break;
            }
        }
        if (!out->got_slot) {
            for (size_t i = 0; rela && (i + 1) * sizeof(ElfW(Rela)) <= relasz; i++) {
                uint32_t rtype = (uint32_t)ELF64_R_TYPE(rela[i].r_info);
                if (rtype == R_X86_64_GLOB_DAT || rtype == R_X86_64_JUMP_SLOT) {
                    uintptr_t slot = (uintptr_t)(info->dlpi_addr + rela[i].r_offset);
                    if (slot >= out->relro_lo && slot + sizeof(uintptr_t) <= out->relro_hi && *(const uintptr_t *)slot != 0 &&
                        slot != (uintptr_t)&g_relro_dispatch_tbl[0] &&
                        slot != (uintptr_t)&g_relro_dispatch_tbl[1]) {
                        out->got_slot = slot;
                        break;
                    }
                }
            }
        }
    }
    return 1;
}

#if LANE17A_ASAN_ACTIVE
__attribute__((no_sanitize("address")))
#endif
static void child_m3_relro_dispatch_write(void *arg) {
    (void)arg;
    relro_info_t ri;
    memset(&ri, 0, sizeof(ri));
    dl_iterate_phdr(find_main_relro_cb, &ri);
    uintptr_t tbl_slot = opaque_uptr((uintptr_t)&g_relro_dispatch_tbl[0]);
    if (!ri.found_relro || tbl_slot < ri.relro_lo || tbl_slot >= ri.relro_hi) {
        _exit(91);
    }
#ifdef FIX_APPLIED
    g_relro_dispatch_tbl[0]();
#else
    volatile uintptr_t *writable_alias = (volatile uintptr_t *)tbl_slot;
    *writable_alias = (uintptr_t)&pc_canary_observer;
    g_relro_dispatch_tbl[0]();
#endif
}

#if LANE17A_ASAN_ACTIVE
__attribute__((no_sanitize("address")))
#endif
static void child_m3_full_relro_got_write(void *arg) {
    (void)arg;
    relro_info_t ri;
    memset(&ri, 0, sizeof(ri));
    dl_iterate_phdr(find_main_relro_cb, &ri);
    if (!ri.found_relro || !ri.bind_now || !ri.got_slot) {
        _exit(92);
    }
#ifdef FIX_APPLIED
    volatile uintptr_t val = *(const volatile uintptr_t *)ri.got_slot;
    if (val == 0) {
        _exit(93);
    }
#else
    volatile uintptr_t *got_ptr = (volatile uintptr_t *)opaque_uptr(ri.got_slot);
    *got_ptr = (uintptr_t)&pc_canary_observer;
#endif
}

/* ==========================================================================
 * M4a: Modern Glibc (>= 2.34) Hook Removal, Safe-Linking ((pos >> 12) ^ ptr),
 *      _IO_vtable_check, and Qubes Heap Fixes (#11330a & input-proxy --name)
 * ========================================================================== */

static void child_m4a_glibc_hooks_removed(void *arg) {
    (void)arg;
    if (dlsym(RTLD_DEFAULT, "__free_hook") != NULL ||
        dlsym(RTLD_DEFAULT, "__malloc_hook") != NULL ||
        dlsym(RTLD_DEFAULT, "__realloc_hook") != NULL ||
        dlsym(RTLD_DEFAULT, "__memalign_hook") != NULL) {
        _exit(94);
    }

#ifndef FIX_APPLIED
    void **compat_free_hook = (void **)dlvsym(RTLD_DEFAULT, "__free_hook", "GLIBC_2.2.5");
    void **compat_malloc_hook = (void **)dlvsym(RTLD_DEFAULT, "__malloc_hook", "GLIBC_2.2.5");
    void **compat_realloc_hook = (void **)dlvsym(RTLD_DEFAULT, "__realloc_hook", "GLIBC_2.2.5");
    if (compat_free_hook) {
        *compat_free_hook = (void *)(uintptr_t)&pc_canary_observer;
    }
    if (compat_malloc_hook) {
        *compat_malloc_hook = (void *)(uintptr_t)&pc_canary_observer;
    }
    if (compat_realloc_hook) {
        *compat_realloc_hook = (void *)(uintptr_t)&pc_canary_observer;
    }
#endif

    void *p = malloc(64);
    if (!p) {
        _exit(95);
    }
    memset(p, 0x33, 64);
    void *q = realloc(p, 128);
    if (!q) {
        free(p);
        _exit(96);
    }
    free(q);
}

static void run_tcache_safelink_probe(uintptr_t poison_target) {
#ifdef FIX_APPLIED
    (void)poison_target;
    void *a = malloc(32);
    void *b = malloc(32);
    if (!a || !b) {
        _exit(97);
    }
    memset(a, 0x22, 32);
    memset(b, 0x22, 32);
    free(b);
    free(a);
    void *c1 = malloc(32);
    void *c2 = malloc(32);
    free(c2);
    free(c1);
#else
#if LANE17A_ASAN_ACTIVE
    uintptr_t *a = (uintptr_t *)malloc(32);
    if (!a) {
        _exit(97);
    }
    uintptr_t a_addr = opaque_uptr((uintptr_t)a);
    free(a);
    *(volatile uintptr_t *)a_addr = poison_target;
#else
    void *held[512];
    size_t nheld = 0;
    void *chosen_a = NULL;
    void *chosen_b = (void *)opaque_uptr((uintptr_t)malloc(32));
    for (size_t i = 0; i < 512; i++) {
        void *cand = malloc(32);
        if (!cand) {
            break;
        }
        uintptr_t revealed = (((uintptr_t)cand) >> 12U) ^ poison_target;
        if ((revealed & 0xfULL) != 0ULL && chosen_a == NULL) {
            chosen_a = cand;
            break;
        }
        held[nheld++] = cand;
    }
    if (!chosen_a) {
        chosen_a = held[0];
        nheld = (nheld > 0) ? (nheld - 1) : 0;
    }
    uintptr_t chosen_a_addr = opaque_uptr((uintptr_t)chosen_a);
    free(chosen_b);
    free(chosen_a);

    volatile uintptr_t *uaf_next = (volatile uintptr_t *)chosen_a_addr;
    *uaf_next = poison_target;

    uintptr_t first = opaque_uptr((uintptr_t)malloc(32));
    uintptr_t second = opaque_uptr((uintptr_t)malloc(32));
    (void)first;
    (void)second;
    for (size_t i = 0; i < nheld; i++) {
        free(held[i]);
    }
#endif
#endif
}

static void child_m4a_safelink_canary_fn(void *arg) {
    (void)arg;
    run_tcache_safelink_probe((uintptr_t)&pc_canary_observer);
}

static void child_m4a_safelink_sentinel(void *arg) {
    (void)arg;
    run_tcache_safelink_probe((uintptr_t)PC_SENTINEL_CANONICAL_64);
}

#if LANE17A_ASAN_ACTIVE
__attribute__((no_sanitize("address")))
#endif
static void child_m4a_io_vtable_check(void *arg) {
    (void)arg;
    char membuf[64];
    memset(membuf, 0, sizeof(membuf));
    FILE *fp = fmemopen(membuf, sizeof(membuf), "r+");
    if (!fp) {
        _exit(98);
    }

#ifdef FIX_APPLIED
    if (fputc('Q', fp) == EOF || fflush(fp) != 0) {
        fclose(fp);
        _exit(99);
    }
    fclose(fp);
#else
    uintptr_t *forged_vtable = (uintptr_t *)calloc(32, sizeof(uintptr_t));
    if (!forged_vtable) {
        fclose(fp);
        _exit(98);
    }
    for (size_t i = 2; i < 32; i++) {
        forged_vtable[i] = (uintptr_t)&pc_canary_observer;
    }

    unsigned char *raw_fp = (unsigned char *)opaque_uptr((uintptr_t)fp);
    memcpy(raw_fp + sizeof(FILE), &forged_vtable, sizeof(uintptr_t));

    (void)fputc('X', fp);
    (void)fflush(fp);
    fclose(fp);
    free(forged_vtable);
#endif
}

__attribute__((noinline, used))
int parse_cmdline_prop_m4a_model(const char *csv_nums) {
    size_t nelements = 1;
    for (const char *p = csv_nums; *p; p++) {
        if (*p == ',') {
            nelements++;
        }
    }
#ifdef FIX_APPLIED
    if (*csv_nums == '\0') {
        return -EINVAL;
    }
    for (const char *p = csv_nums; *p; p++) {
        if (*p == ',' && (p == csv_nums || p[1] == '\0' || p[1] == ',')) {
            return -EINVAL;
        }
    }
    long *values = (long *)calloc(nelements, sizeof(*values));
#else
    long *values = (long *)malloc(opaque_size(nelements * 4U));
#endif
    if (!values) {
        return -ENOMEM;
    }

    size_t idx = 0;
    const char *cur = csv_nums;
    while (*cur && idx < nelements) {
        char *endp = NULL;
        long v = strtol(cur, &endp, 0);
        values[idx++] = v;
        if (!endp || *endp == '\0') {
            break;
        }
        cur = (*endp == ',') ? (endp + 1) : endp;
    }
    int out = (int)(values[0] & 0xffL);
    free(values);
    return out;
}

__attribute__((noinline, used))
int input_proxy_name_m4a_model(char *stack_or_argv_name) {
    char *opt_name = NULL;
#ifdef FIX_APPLIED
    opt_name = strdup(stack_or_argv_name);
    if (!opt_name) {
        return -ENOMEM;
    }
#else
    opt_name = (char *)opaque_uptr((uintptr_t)stack_or_argv_name);
#endif
    int first_ch = (unsigned char)opt_name[0];
    free(opt_name);
    return first_ch;
}

static void child_m4a_11330a_cmdline_prop(void *arg) {
    (void)arg;
    const char *csv = "1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16";
    (void)parse_cmdline_prop_m4a_model(csv);
}

static void child_m4a_input_proxy_bad_free(void *arg) {
    (void)arg;
    struct {
        uint64_t zero_prev_size;
        uint64_t zero_chunk_hdr;
        char fake_argv_name[64];
    } stack_arg;
    memset(&stack_arg, 0, sizeof(stack_arg));
    snprintf(stack_arg.fake_argv_name, sizeof(stack_arg.fake_argv_name), "Qubes-USB-Tablet");
    (void)input_proxy_name_m4a_model(stack_arg.fake_argv_name);
}

/* ==========================================================================
 * M7: setjmp/longjmp jmp_buf (JB_PC / JB_RSP) PTR_MANGLE (%fs:0x30) +
 *     Fortified __longjmp_chk & Async-Signal-Handler Reentrancy
 * ========================================================================== */

static volatile sig_atomic_t g_m7_child_exited = 0;
static volatile sig_atomic_t g_m7_terminate_requested = 0;
static volatile sig_atomic_t g_m7_sig_count = 0;

__attribute__((noinline, used))
void qrexec_style_signal_handler(int sig) {
    if (sig == SIGCHLD) {
        g_m7_child_exited = 1;
    } else if (sig == SIGUSR1 || sig == SIGTERM) {
        g_m7_terminate_requested = 1;
    }
    g_m7_sig_count = g_m7_sig_count + 1;
}

__attribute__((noinline, used))
static void m7_async_signal_allocator_reentrancy_loop(void) {
    struct sigaction sa;
    memset(&sa, 0, sizeof(sa));
    sa.sa_handler = qrexec_style_signal_handler;
    sigemptyset(&sa.sa_mask);
    sa.sa_flags = SA_NOCLDSTOP;
    if (sigaction(SIGCHLD, &sa, NULL) != 0 || sigaction(SIGUSR1, &sa, NULL) != 0) {
        _exit(101);
    }

    pid_t self = getpid();
    for (int iter = 0; iter < 500; iter++) {
        void *c1 = malloc(48);
        void *c2 = malloc(96);
        if (!c1 || !c2) {
            _exit(102);
        }
        pc_poison_with_canary_fn(c1, 48);
        pc_poison_with_canary_fn(c2, 96);
        if ((iter & 3) == 0) {
            (void)kill(self, SIGCHLD);
        } else if ((iter & 3) == 2) {
            (void)kill(self, SIGUSR1);
        }
        free(c1);
        free(c2);
    }
    if (g_m7_sig_count < 200 || g_m7_child_exited != 1 || g_m7_terminate_requested != 1) {
        _exit(103);
    }
}

extern void __longjmp_chk(jmp_buf env, int val) __attribute__((noreturn));

__attribute__((noinline, used))
static int m7_capture_deeper_frame_jmpbuf(jmp_buf out_jb) {
    volatile unsigned char deep_pad[512];
    for (size_t i = 0; i < sizeof(deep_pad); i++) {
        deep_pad[i] = (unsigned char)(i & 0xffU);
    }
    if (setjmp(out_jb) == 0) {
        return (int)deep_pad[0];
    }
    /* Unreachable under __longjmp_chk because frame has already unwound! */
    pc_canary_observer();
    return 1;
}

static void child_m7_fortified_longjmp_and_signals(void *arg) {
    (void)arg;
    m7_async_signal_allocator_reentrancy_loop();

    jmp_buf jb;
    volatile int jumped = 0;
#ifdef FIX_APPLIED
    if (setjmp(jb) == 0) {
        jumped = 1;
        __longjmp_chk(jb, 1);
    }
    if (!jumped) {
        _exit(104);
    }
#else
    (void)jumped;
    (void)m7_capture_deeper_frame_jmpbuf(jb);
    /* Attempting to jump to a lower/unwound stack frame deterministically triggers
     * __longjmp_chk -> __fortify_fail("longjmp causes uninitialized stack frame") -> SIGABRT! */
    __longjmp_chk(jb, 1);
#endif
}

static void child_m7_ptrmangle_jb_pc_only_probe(void *arg) {
    (void)arg;
    jmp_buf jb;
    if (_setjmp(jb) == 0) {
        volatile uintptr_t *raw_jb = (volatile uintptr_t *)opaque_uptr((uintptr_t)&jb[0].__jmpbuf[0]);
        raw_jb[7] = (uintptr_t)&pc_canary_observer;
        _longjmp(jb, 1);
    }
}

/* ==========================================================================
 * Test Registry & Execution Driver
 * ========================================================================== */

typedef struct {
    const char *name;
    void (*fn)(void *);
    int asan_pre_should_fail;
    int native_pre_expect_sig;
} test_case_t;

static const test_case_t g_cases[] = {
    { "m1_rbp_full_pivot_barrier",           child_m1_full_pivot,                    1, SIGABRT },
    { "m1_rbp_partial_lsb_barrier",          child_m1_partial_lsb_pivot,             1, SIGABRT },
    { "m1_11330b_window_flags_two_frame",    child_m1_11330b_two_frame,              1, SIGABRT },
    { "m1_07low_splitgpg_2088_two_frame",    child_m1_07low_two_frame,               1, 0       },
    { "m3_relro_section_dispatch_write_pf",  child_m3_relro_dispatch_write,          0, SIGSEGV },
    { "m3_full_relro_got_slot_write_pf",     child_m3_full_relro_got_write,          0, SIGSEGV },
    { "m4a_glibc_hooks_removed_and_inert",   child_m4a_glibc_hooks_removed,          0, 0       },
    { "m4a_tcache_safelink_canary_fn_abort", child_m4a_safelink_canary_fn,           1, SIGABRT },
    { "m4a_tcache_safelink_sentinel_abort",  child_m4a_safelink_sentinel,            1, SIGABRT },
    { "m4a_io_vtable_check_forged_abort",    child_m4a_io_vtable_check,              0, SIGABRT },
    { "m4a_11330a_guid_cmdline_prop",        child_m4a_11330a_cmdline_prop,          1, 0       },
    { "m4a_input_proxy_name_invalid_free",   child_m4a_input_proxy_bad_free,         1, SIGABRT },
    { "m7_fortified_longjmp_and_signals",    child_m7_fortified_longjmp_and_signals, 0, SIGABRT },
};

static const size_t g_num_cases = sizeof(g_cases) / sizeof(g_cases[0]);

static const test_case_t *find_case(const char *name) {
    for (size_t i = 0; i < g_num_cases; i++) {
        if (strcmp(g_cases[i].name, name) == 0) {
            return &g_cases[i];
        }
    }
    return NULL;
}

int main(int argc, char **argv) {
    if (argc == 2 && strcmp(argv[1], "--list") == 0) {
        for (size_t i = 0; i < g_num_cases; i++) {
            printf("%s:%d\n", g_cases[i].name, g_cases[i].asan_pre_should_fail);
        }
        return 0;
    }

    if (argc == 2 && strcmp(argv[1], "--probe-m7-ptrmangle") == 0) {
        pc_guard_report_t rep;
        if (pc_guard_run_forked(child_m7_ptrmangle_jb_pc_only_probe, NULL, &rep) != 0) {
            return 2;
        }
        pc_guard_print_report("m7_ptrmangle_jb_pc_only_probe", &rep);
        if (rep.canary_hits != 0) {
            fprintf(stderr, "FAIL: PTR_MANGLE failed to block pc_canary_observer!\n");
            return 1;
        }
        return 0;
    }

    if (argc == 3 && strcmp(argv[1], "--direct") == 0) {
        const test_case_t *tc = find_case(argv[2]);
        if (!tc) {
            fprintf(stderr, "Unknown case: %s\n", argv[2]);
            return 2;
        }
        tc->fn(NULL);
        return 0;
    }

    if (argc == 3 && strcmp(argv[1], "--case") == 0) {
        const test_case_t *tc = find_case(argv[2]);
        if (!tc) {
            fprintf(stderr, "Unknown case: %s\n", argv[2]);
            return 2;
        }
        pc_guard_report_t rep;
        if (pc_guard_run_forked(tc->fn, NULL, &rep) != 0) {
            return 2;
        }
        pc_guard_print_report(tc->name, &rep);
        return rep.pc_controlled ? 10 : 0;
    }

    int failures = 0;
    for (size_t i = 0; i < g_num_cases; i++) {
        const test_case_t *tc = &g_cases[i];
        pc_guard_report_t rep;
        if (pc_guard_run_forked(tc->fn, NULL, &rep) != 0) {
            fprintf(stderr, "FAIL: pc_guard_run_forked error on %s\n", tc->name);
            failures++;
            continue;
        }
        pc_guard_print_report(tc->name, &rep);

        if (rep.canary_hits != 0 || rep.pc_controlled != 0 ||
            rep.pc_in_rx_text != 1 || rep.indirect_branch_fault != 0) {
            fprintf(stderr, "FAIL: PC invariance violated on %s!\n", tc->name);
            failures++;
            continue;
        }

#ifdef FIX_APPLIED
        if (rep.exit_status != 0 || rep.caught_sig != 0 || rep.term_sig != 0) {
            fprintf(stderr, "FAIL: POST-FIX %s did not exit 0 (exit=%d sig=%d)\n",
                    tc->name, rep.exit_status, rep.caught_sig ? rep.caught_sig : rep.term_sig);
            failures++;
        }
#else
#if !LANE17A_ASAN_ACTIVE
        int obs_sig = rep.caught_sig ? rep.caught_sig : rep.term_sig;
        if (tc->native_pre_expect_sig != 0) {
            if (obs_sig != tc->native_pre_expect_sig) {
                fprintf(stderr, "FAIL: PRE-FIX %s expected sig=%d, got sig=%d (exit=%d)\n",
                        tc->name, tc->native_pre_expect_sig, obs_sig, rep.exit_status);
                failures++;
            }
            if (tc->native_pre_expect_sig == SIGSEGV && rep.si_code_val != SEGV_ACCERR) {
                fprintf(stderr, "FAIL: PRE-FIX %s expected SEGV_ACCERR (%d) RELRO write #PF, got si_code=%d\n",
                        tc->name, SEGV_ACCERR, rep.si_code_val);
                failures++;
            }
        }
#endif
#endif
    }

    if (failures != 0) {
        fprintf(stderr, "TOTAL FAILURES: %d\n", failures);
        return 1;
    }

#ifdef FIX_APPLIED
    printf("LANE17A_POST_FIX_PASS (cases=%zu, PC_CONTROLLED=0)\n", g_num_cases);
#else
    printf("LANE17A_PRE_FIX_VERIFIED (cases=%zu, PC_CONTROLLED=0)\n", g_num_cases);
#endif
    return 0;
}
