#ifndef QUBES_PC_GUARD_H
#define QUBES_PC_GUARD_H

/*
 * Defensive Program Counter (PC / RIP / EIP) Invariance & Fault-Site Verifier.
 *
 * Non-weaponized QA helper: contains zero shellcode, zero ROP gadgets, and zero
 * offensive payloads.
 *  - T1 fix: always checks /proc/self/maps for actual r-xp permissions (never
 *    trusting [__executable_start, __etext), which includes the non-executable
 *    r--p ELF header PT_LOAD), and treats SEGV_ACCERR instruction-fetch faults
 *    (fault_addr == fault_pc) as PC_CONTROLLED = 1.
 *  - T3 fix: adds pc_unknown = 1 when msg_valid == 0 on a non-zero/signaled exit
 *    with canary_hits == 0, printing msg_valid=%d pc_unknown=%d PC_CONTROLLED=UNKNOWN.
 *  - T9 fix: uses __attribute__((weak)) globals so multi-TU binaries share a
 *    single MAP_SHARED canary counter across all translation units.
 */

#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif

#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/resource.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <ucontext.h>
#include <unistd.h>

extern char __executable_start[];
extern char __etext[];

#define PC_SENTINEL_CANONICAL_64    ((uint64_t)0x00005a5a5a5a5a50ULL)
#define PC_SENTINEL_NONCANONICAL_64 ((uint64_t)0x5a5a5a5a5a5a5a5aULL)
#define PC_SENTINEL_ADDR_32         ((uint32_t)0x5a5a5a50U)

typedef struct {
    uint32_t magic;
    int caught_sig;
    int si_code_val;
    uint64_t fault_pc;
    uint64_t fault_addr;
    uint64_t text_start;
    uint64_t text_end;
    int pc_in_rx_text;
    int indirect_branch_fault;
    int canary_hits;
    int pc_controlled;
} pc_child_msg_t;

typedef struct {
    int msg_valid;
    int pc_unknown;
    int exit_status;
    int term_sig;
    int caught_sig;
    int si_code_val;
    uint64_t fault_pc;
    uint64_t fault_addr;
    uint64_t text_start;
    uint64_t text_end;
    int pc_in_rx_text;
    int indirect_branch_fault;
    int canary_hits;
    int pc_controlled;
} pc_guard_report_t;

__attribute__((weak)) atomic_int g_pc_canary_local_fallback = 0;
__attribute__((weak)) atomic_int *g_pc_canary_shared_ptr = &g_pc_canary_local_fallback;
__attribute__((weak)) int g_pc_pipe_wfd = -1;
__attribute__((weak)) int g_pc_atexit_registered = 0;
__attribute__((weak)) unsigned char g_pc_altstack[65536];

__attribute__((noinline, used))
static void pc_canary_observer(void) {
    atomic_fetch_add(g_pc_canary_shared_ptr, 1);
}

static inline void pc_canary_reset(void) {
    atomic_store(g_pc_canary_shared_ptr, 0);
}

static inline int pc_canary_hits(void) {
    return atomic_load(g_pc_canary_shared_ptr);
}

static inline void pc_poison_with_canary_fn(void *buf, size_t len) {
    uintptr_t fn = (uintptr_t)&pc_canary_observer;
    unsigned char *p = (unsigned char *)buf;
    size_t i = 0;
    for (; i + sizeof(uintptr_t) <= len; i += sizeof(uintptr_t)) {
        memcpy(p + i, &fn, sizeof(uintptr_t));
    }
    for (; i < len; i++) {
        p[i] = 0x5a;
    }
}

static inline void pc_poison_with_sentinel(void *buf, size_t len) {
    uintptr_t pat = (sizeof(uintptr_t) == 8)
                        ? (uintptr_t)PC_SENTINEL_CANONICAL_64
                        : (uintptr_t)PC_SENTINEL_ADDR_32;
    unsigned char *p = (unsigned char *)buf;
    size_t i = 0;
    for (; i + sizeof(uintptr_t) <= len; i += sizeof(uintptr_t)) {
        memcpy(p + i, &pat, sizeof(uintptr_t));
    }
    for (; i < len; i++) {
        p[i] = 0x5a;
    }
}

static inline uint64_t pc_extract_ip(const ucontext_t *uc) {
#if defined(__x86_64__)
    return (uint64_t)uc->uc_mcontext.gregs[REG_RIP];
#elif defined(__i386__)
    return (uint64_t)(uint32_t)uc->uc_mcontext.gregs[REG_EIP];
#elif defined(__aarch64__)
    return (uint64_t)uc->uc_mcontext.pc;
#else
    (void)uc;
    return 0;
#endif
}

static inline int pc_addr_in_any_rx_mapping(uint64_t pc) {
    int fd;
    char buf[4096];
    ssize_t n;
    char line[512];
    size_t lpos = 0;

#if defined(__x86_64__)
    if ((pc >> 48) != 0 && (pc >> 48) != 0xffff) {
        return 0;
    }
#endif
    if (pc == PC_SENTINEL_CANONICAL_64 || pc == PC_SENTINEL_NONCANONICAL_64 ||
        pc == PC_SENTINEL_ADDR_32 || pc == 0x4141414141414141ULL ||
        pc == 0x41414141ULL || pc < 0x1000ULL) {
        return 0;
    }

    fd = open("/proc/self/maps", O_RDONLY);
    if (fd < 0) {
        return 0;
    }
    while ((n = read(fd, buf, sizeof(buf))) > 0) {
        for (ssize_t i = 0; i < n; i++) {
            if (buf[i] == '\n') {
                line[lpos] = '\0';
                uint64_t lo = 0, hi = 0;
                size_t j = 0;
                while (j < lpos) {
                    char c = line[j];
                    if (c >= '0' && c <= '9') lo = (lo << 4) | (uint64_t)(c - '0');
                    else if (c >= 'a' && c <= 'f') lo = (lo << 4) | (uint64_t)(c - 'a' + 10);
                    else break;
                    j++;
                }
                if (j < lpos && line[j] == '-') {
                    j++;
                    while (j < lpos) {
                        char c = line[j];
                        if (c >= '0' && c <= '9') hi = (hi << 4) | (uint64_t)(c - '0');
                        else if (c >= 'a' && c <= 'f') hi = (hi << 4) | (uint64_t)(c - 'a' + 10);
                        else break;
                        j++;
                    }
                }
                if (j + 4 < lpos && line[j] == ' ') {
                    const char *perms = &line[j + 1];
                    if (perms[0] == 'r' && perms[1] == '-' && perms[2] == 'x') {
                        if (pc >= lo && pc < hi) {
                            close(fd);
                            return 1;
                        }
                    }
                }
                lpos = 0;
            } else if (lpos + 1 < sizeof(line)) {
                line[lpos++] = buf[i];
            }
        }
    }
    close(fd);
    return 0;
}

static inline int pc_is_x86_prefix_byte(uint8_t b) {
    if (b == 0x26 || b == 0x2e || b == 0x36 || b == 0x3e ||
        b == 0x64 || b == 0x65 || b == 0x66 || b == 0x67 ||
        b == 0xf0 || b == 0xf2 || b == 0xf3) {
        return 1;
    }
#if defined(__x86_64__)
    if (b >= 0x40 && b <= 0x4f) {
        return 1;
    }
#endif
    return 0;
}

static inline int pc_is_x86_indirect_branch_or_ret(uint64_t fault_pc, int pc_in_rx) {
#if defined(__x86_64__) || defined(__i386__)
    if (!pc_in_rx || fault_pc < 0x1000ULL) {
        return 0;
    }
    const uint8_t *p = (const uint8_t *)(uintptr_t)fault_pc;
    size_t idx = 0;
    while (idx < 14 && pc_is_x86_prefix_byte(p[idx])) {
        idx++;
    }
    uint8_t op = p[idx];
    if (op == 0xc3 || op == 0xc2 || op == 0xcb || op == 0xca || op == 0xc9) {
        return 1;
    }
    if (op == 0xff) {
        uint8_t modrm = p[idx + 1];
        uint8_t reg_op = (modrm >> 3) & 0x7;
        if (reg_op == 2 || reg_op == 3 || reg_op == 4 || reg_op == 5) {
            return 1;
        }
    }
#else
    (void)fault_pc;
    (void)pc_in_rx;
#endif
    return 0;
}

static inline void pc_guard_write_clean_msg(void) {
    if (g_pc_pipe_wfd < 0) {
        return;
    }
    pc_child_msg_t msg;
    memset(&msg, 0, sizeof(msg));
    msg.magic = 0x50434744U;
    msg.caught_sig = 0;
    msg.fault_pc = (uint64_t)(uintptr_t)&pc_guard_write_clean_msg;
    msg.text_start = (uint64_t)(uintptr_t)__executable_start;
    msg.text_end = (uint64_t)(uintptr_t)__etext;
    msg.pc_in_rx_text = 1;
    msg.canary_hits = pc_canary_hits();
    msg.pc_controlled = (msg.canary_hits > 0) ? 1 : 0;
    ssize_t unused = write(g_pc_pipe_wfd, &msg, sizeof(msg));
    (void)unused;
    close(g_pc_pipe_wfd);
    g_pc_pipe_wfd = -1;
}

static inline void pc_guard_sighandler(int sig, siginfo_t *info, void *uap) {
    pc_child_msg_t msg;
    memset(&msg, 0, sizeof(msg));
    msg.magic = 0x50434744U;
    msg.caught_sig = sig;
    msg.si_code_val = info ? info->si_code : 0;
    msg.fault_pc = uap ? pc_extract_ip((const ucontext_t *)uap) : 0;
    msg.fault_addr = info ? (uint64_t)(uintptr_t)info->si_addr : 0;
    msg.text_start = (uint64_t)(uintptr_t)__executable_start;
    msg.text_end = (uint64_t)(uintptr_t)__etext;
    msg.pc_in_rx_text = pc_addr_in_any_rx_mapping(msg.fault_pc);
    /* Instruction-fetch fault on non-executable mapping (fault_addr == fault_pc on SIGSEGV) */
    if (sig == SIGSEGV && msg.fault_pc != 0 && msg.fault_addr == msg.fault_pc) {
        msg.pc_in_rx_text = 0;
    }
    if (sig == SIGSEGV || sig == SIGBUS) {
        msg.indirect_branch_fault =
            pc_is_x86_indirect_branch_or_ret(msg.fault_pc, msg.pc_in_rx_text);
    }
    msg.canary_hits = pc_canary_hits();
    msg.pc_controlled =
        (msg.canary_hits > 0 || !msg.pc_in_rx_text || msg.indirect_branch_fault) ? 1 : 0;

    if (g_pc_pipe_wfd >= 0) {
        ssize_t unused = write(g_pc_pipe_wfd, &msg, sizeof(msg));
        (void)unused;
        close(g_pc_pipe_wfd);
        g_pc_pipe_wfd = -1;
    }
    _exit(128 + sig);
}

static inline int pc_guard_install_handlers(int pipe_wfd) {
    stack_t ss;
    struct sigaction sa;
    const int sigs[] = {SIGSEGV, SIGBUS, SIGILL, SIGFPE, SIGABRT, SIGTRAP, SIGSYS};

    g_pc_pipe_wfd = pipe_wfd;
    if (!g_pc_atexit_registered) {
        if (atexit(pc_guard_write_clean_msg) == 0) {
            g_pc_atexit_registered = 1;
        }
    }

    memset(&ss, 0, sizeof(ss));
    ss.ss_sp = g_pc_altstack;
    ss.ss_size = sizeof(g_pc_altstack);
    ss.ss_flags = 0;
    if (sigaltstack(&ss, NULL) != 0) {
        return -1;
    }

    memset(&sa, 0, sizeof(sa));
    sa.sa_sigaction = pc_guard_sighandler;
    sigemptyset(&sa.sa_mask);
    sa.sa_flags = SA_SIGINFO | SA_ONSTACK | SA_RESETHAND;

    for (size_t i = 0; i < sizeof(sigs) / sizeof(sigs[0]); i++) {
        if (sigaction(sigs[i], &sa, NULL) != 0) {
            return -1;
        }
    }
    return 0;
}

static inline int pc_guard_run_forked(void (*fn)(void *), void *ctx, pc_guard_report_t *out) {
    int pfd[2];
    pid_t pid;

    if (!out) {
        return -1;
    }
    memset(out, 0, sizeof(*out));
    out->text_start = (uint64_t)(uintptr_t)__executable_start;
    out->text_end = (uint64_t)(uintptr_t)__etext;

    void *shared_mem = mmap(NULL, 4096, PROT_READ | PROT_WRITE,
                            MAP_SHARED | MAP_ANONYMOUS, -1, 0);
    if (shared_mem == MAP_FAILED) {
        return -1;
    }
    atomic_int *prev_ptr = g_pc_canary_shared_ptr;
    g_pc_canary_shared_ptr = (atomic_int *)shared_mem;
    atomic_init(g_pc_canary_shared_ptr, 0);

    if (pipe(pfd) != 0) {
        g_pc_canary_shared_ptr = prev_ptr;
        munmap(shared_mem, 4096);
        return -1;
    }

    fflush(NULL);
    pid = fork();
    if (pid < 0) {
        close(pfd[0]);
        close(pfd[1]);
        g_pc_canary_shared_ptr = prev_ptr;
        munmap(shared_mem, 4096);
        return -1;
    }

    if (pid == 0) {
        struct rlimit rl = {0, 0};
        setrlimit(RLIMIT_CORE, &rl);
        close(pfd[0]);
        if (pc_guard_install_handlers(pfd[1]) != 0) {
            _exit(126);
        }
        fn(ctx);
        pc_guard_write_clean_msg();
        _exit(0);
    }

    close(pfd[1]);
    pc_child_msg_t msg;
    memset(&msg, 0, sizeof(msg));
    ssize_t got = read(pfd[0], &msg, sizeof(msg));
    close(pfd[0]);

    int wstatus = 0;
    int wait_rc = waitpid(pid, &wstatus, 0);
    int shared_hits = atomic_load(g_pc_canary_shared_ptr);
    g_pc_canary_shared_ptr = prev_ptr;
    munmap(shared_mem, 4096);

    if (wait_rc < 0) {
        return -1;
    }

    if (WIFEXITED(wstatus)) {
        out->exit_status = WEXITSTATUS(wstatus);
    } else if (WIFSIGNALED(wstatus)) {
        out->term_sig = WTERMSIG(wstatus);
        out->exit_status = 128 + out->term_sig;
    }

    if (got == (ssize_t)sizeof(msg) && msg.magic == 0x50434744U) {
        out->msg_valid = 1;
        out->pc_unknown = 0;
        out->caught_sig = msg.caught_sig;
        out->si_code_val = msg.si_code_val;
        out->fault_pc = msg.fault_pc;
        out->fault_addr = msg.fault_addr;
        out->pc_in_rx_text = msg.pc_in_rx_text;
        out->indirect_branch_fault = msg.indirect_branch_fault;
        out->canary_hits = (shared_hits > msg.canary_hits) ? shared_hits : msg.canary_hits;
        out->pc_controlled =
            (out->canary_hits > 0 || !out->pc_in_rx_text || out->indirect_branch_fault) ? 1 : 0;
    } else {
        out->msg_valid = 0;
        out->canary_hits = shared_hits;
        out->pc_in_rx_text = (out->exit_status == 0 && out->term_sig == 0) ? 1 : 0;
        out->pc_controlled = (out->canary_hits > 0) ? 1 : 0;
        out->pc_unknown = (!out->pc_controlled && (out->exit_status != 0 || out->term_sig != 0)) ? 1 : 0;
    }
    return 0;
}

static inline void pc_guard_print_report(const char *label, const pc_guard_report_t *r) {
    const char *ctrl_str = r->pc_controlled ? "1" : (r->pc_unknown ? "UNKNOWN" : "0");
    printf("[%s] exit=%d sig=%d pc=0x%llx addr=0x%llx pc_in_rx_text=%d ind_br_fault=%d canary_hits=%d msg_valid=%d pc_unknown=%d PC_CONTROLLED=%s\n",
           label,
           r->exit_status,
           r->caught_sig ? r->caught_sig : r->term_sig,
           (unsigned long long)r->fault_pc,
           (unsigned long long)r->fault_addr,
           r->pc_in_rx_text,
           r->indirect_branch_fault,
           r->canary_hits,
           r->msg_valid,
           r->pc_unknown,
           ctrl_str);
}

#endif /* QUBES_PC_GUARD_H */
