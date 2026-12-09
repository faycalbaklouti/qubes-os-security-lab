#include "../../common/pc_guard.h"

#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/random.h>

#include <linux/types.h>
#include <linux/in6.h>
#include <linux/livepatch.h>
#include <linux/siphash.h>
#include <net/net_namespace.h>
#include <net/secure_seq.h>

/* Userspace kernel-API shims linked with unmodified pre-fix & post-fix module/tirdad.c */

static struct klp_patch *g_last_klp_patch = NULL;

int kshim_vprintk(const char *fmt, va_list ap) {
    char sink[512];
    return vsnprintf(sink, sizeof(sink), fmt, ap);
}

void kshim_get_random_bytes(void *buf, size_t len) {
    unsigned char *p = (unsigned char *)buf;
    size_t off = 0;
    while (off < len) {
        ssize_t n = getrandom(p + off, len - off, 0);
        if (n < 0) {
            if (errno == EINTR) {
                continue;
            }
            /* Deterministic non-zero CSPRNG fallback if getrandom blocked */
            for (; off < len; off++) {
                p[off] = (unsigned char)(0xA5U ^ (unsigned char)off);
            }
            return;
        }
        off += (size_t)n;
    }
}

int kshim_wait_for_random_bytes(void) {
    return 0;
}

int kshim_klp_enable_patch(struct klp_patch *patch) {
    g_last_klp_patch = patch;
    return 0;
}

/* Standard SipHash-2-4 implementation matching Linux lib/siphash.c */
#define ROTL64(x, b) (uint64_t)(((x) << (b)) | ((x) >> (64 - (b))))
#define SIPROUND \
    do { \
        v0 += v1; v1 = ROTL64(v1, 13); v1 ^= v0; v0 = ROTL64(v0, 32); \
        v2 += v3; v3 = ROTL64(v3, 16); v3 ^= v2; \
        v0 += v3; v3 = ROTL64(v3, 21); v3 ^= v0; \
        v2 += v1; v1 = ROTL64(v1, 17); v1 ^= v2; v2 = ROTL64(v2, 32); \
    } while (0)

u64 kshim_siphash(const void *data, size_t len, const siphash_key_t *key) {
    const uint8_t *in = (const uint8_t *)data;
    uint64_t k0 = key->key[0];
    uint64_t k1 = key->key[1];
    uint64_t v0 = 0x736f6d6570736575ULL ^ k0;
    uint64_t v1 = 0x646f72616e646f6dULL ^ k1;
    uint64_t v2 = 0x6c7967656e657261ULL ^ k0;
    uint64_t v3 = 0x7465646279746573ULL ^ k1;
    uint64_t b = ((uint64_t)len) << 56;
    size_t left = len & 7U;
    const uint8_t *end = in + (len - left);

    for (; in != end; in += 8) {
        uint64_t m = 0;
        memcpy(&m, in, sizeof(m));
        v3 ^= m;
        SIPROUND;
        SIPROUND;
        v0 ^= m;
    }

    switch (left) {
    case 7: b |= ((uint64_t)in[6]) << 48; /* fallthrough */
    case 6: b |= ((uint64_t)in[5]) << 40; /* fallthrough */
    case 5: b |= ((uint64_t)in[4]) << 32; /* fallthrough */
    case 4: b |= ((uint64_t)in[3]) << 24; /* fallthrough */
    case 3: b |= ((uint64_t)in[2]) << 16; /* fallthrough */
    case 2: b |= ((uint64_t)in[1]) << 8;  /* fallthrough */
    case 1: b |= ((uint64_t)in[0]); break;
    case 0: break;
    }

    v3 ^= b;
    SIPROUND;
    SIPROUND;
    v0 ^= b;
    v2 ^= 0xffULL;
    SIPROUND;
    SIPROUND;
    SIPROUND;
    SIPROUND;
    return v0 ^ v1 ^ v2 ^ v3;
}

u64 kshim_siphash_4u32(u32 first, u32 second, u32 third, u32 forth,
                       const siphash_key_t *key) {
    u32 buf[4] = {first, second, third, forth};
    return kshim_siphash(buf, sizeof(buf), key);
}

/* Pre-fix symbols compiled directly from unmodified upstream module/tirdad.c */
extern int pre_hook_init(void);
extern void pre_hook_exit(void);
extern u64 pre_secure_tcp_seq_and_ts_off_hooked(const struct net *net, __be32 saddr,
                                                __be32 daddr, __be16 sport, __be16 dport);
extern u64 pre_secure_tcpv6_seq_and_ts_off_hooked(const struct net *net,
                                                  const __be32 *saddr,
                                                  const __be32 *daddr,
                                                  __be16 sport, __be16 dport);

/* Post-fix symbols compiled directly from patched module/tirdad.c (6.18+ API) */
extern int post_hook_init(void);
extern void post_hook_exit(void);
extern union tcp_seq_and_ts_off
post_secure_tcp_seq_and_ts_off_hooked(const struct net *net, __be32 saddr,
                                      __be32 daddr, __be16 sport, __be16 dport);
extern union tcp_seq_and_ts_off
post_secure_tcpv6_seq_and_ts_off_hooked(const struct net *net,
                                        const __be32 *saddr,
                                        const __be32 *daddr,
                                        __be16 sport, __be16 dport);

/* Post-fix legacy branch symbols (TIRDAD_HAS_SEQ_AND_TS_OFF=0) */
extern int post_leg_hook_init(void);
extern void post_leg_hook_exit(void);
extern u32 post_leg_secure_tcp_seq_hooked(__be32 saddr, __be32 daddr,
                                          __be16 sport, __be16 dport);
extern u32 post_leg_secure_tcpv6_seq_hooked(const __be32 *saddr, const __be32 *daddr,
                                            __be16 sport, __be16 dport);

static void case_pc_guard_benign(void *ctx) {
    volatile int *v = (volatile int *)ctx;
    *v = 1234;
}

static void case_pc_guard_positive_canary(void *ctx) {
    (void)ctx;
    struct {
        void (*fn)(void);
    } slot;
    pc_poison_with_canary_fn(&slot, sizeof(slot));
    slot.fn();
}

static int verify_klp_patch_targets_rx(const struct klp_patch *p,
                                       const void *expected_v4,
                                       const void *expected_v6) {
    if (!p || !p->objs || !p->objs[0].funcs) {
        return 0;
    }
    const struct klp_func *f = p->objs[0].funcs;
    if (!f[0].new_func || !f[1].new_func || f[2].new_func != NULL) {
        return 0;
    }
    if (f[0].new_func != expected_v4 || f[1].new_func != expected_v6) {
        return 0;
    }
    if (!pc_addr_in_any_rx_mapping((uint64_t)(uintptr_t)f[0].new_func)) {
        return 0;
    }
    if (!pc_addr_in_any_rx_mapping((uint64_t)(uintptr_t)f[1].new_func)) {
        return 0;
    }
    return 1;
}

static void case_tirdad_pre_adversarial(void *ctx) {
    (void)ctx;
    g_last_klp_patch = NULL;
    if (pre_hook_init() != 0) {
        _exit(20);
    }
    if (!verify_klp_patch_targets_rx(
            g_last_klp_patch,
            (const void *)(uintptr_t)&pre_secure_tcp_seq_and_ts_off_hooked,
            (const void *)(uintptr_t)&pre_secure_tcpv6_seq_and_ts_off_hooked)) {
        _exit(21);
    }

    struct net net_on = {.ipv4 = {.sysctl_tcp_timestamps = 1}, .hash_mix = 0x5a5a5a50U};
    struct net net_off = {.ipv4 = {.sysctl_tcp_timestamps = 0}, .hash_mix = 0xdeadbeefU};

    __be32 v6_saddr[4];
    __be32 v6_daddr[4];
    /* Poison IPv6 128-bit address buffers directly with pc_canary_observer & sentinel */
    pc_poison_with_canary_fn(v6_saddr, sizeof(v6_saddr));
    pc_poison_with_sentinel(v6_daddr, sizeof(v6_daddr));

    int mismatches = 0;
    for (unsigned i = 0; i < 256; i++) {
        __be32 s4 = (__be32)(PC_SENTINEL_ADDR_32 ^ i);
        __be32 d4 = (__be32)(0x5a5a5a5aU ^ (i * 17U));
        __be16 sp = (__be16)(0x5a50U + (u16)i);
        __be16 dp = (__be16)(0x01bbU ^ (u16)i);

        union tcp_seq_and_ts_off a, b, c;
        a.hash64 = pre_secure_tcp_seq_and_ts_off_hooked(&net_on, s4, d4, sp, dp);
        b.hash64 = pre_secure_tcp_seq_and_ts_off_hooked(&net_on, s4, d4, sp, dp);
        if (a.ts_off != b.ts_off) {
            mismatches++;
        }
        c.hash64 = pre_secure_tcp_seq_and_ts_off_hooked(&net_off, s4, d4, sp, dp);
        if (c.ts_off != 0) {
            _exit(22);
        }

        union tcp_seq_and_ts_off v6a, v6b;
        v6a.hash64 = pre_secure_tcpv6_seq_and_ts_off_hooked(&net_on, v6_saddr, v6_daddr, sp, dp);
        v6b.hash64 = pre_secure_tcpv6_seq_and_ts_off_hooked(&net_on, v6_saddr, v6_daddr, sp, dp);
        if (v6a.ts_off != v6b.ts_off) {
            mismatches++;
        }
    }

    /* Pre-fix bug S8-TIR-02: random ts_off breaks stateless SYN-cookie timestamp check */
    if (mismatches == 0) {
        _exit(23);
    }

    pre_hook_exit();
}

static void case_tirdad_post_adversarial(void *ctx) {
    (void)ctx;
    g_last_klp_patch = NULL;
    if (post_hook_init() != 0) {
        _exit(30);
    }
    if (!verify_klp_patch_targets_rx(
            g_last_klp_patch,
            (const void *)(uintptr_t)&post_secure_tcp_seq_and_ts_off_hooked,
            (const void *)(uintptr_t)&post_secure_tcpv6_seq_and_ts_off_hooked)) {
        _exit(31);
    }

    struct net net_a = {.ipv4 = {.sysctl_tcp_timestamps = 1}, .hash_mix = 0x13572468U};
    struct net net_b = {.ipv4 = {.sysctl_tcp_timestamps = 1}, .hash_mix = 0x24681357U};
    struct net net_off = {.ipv4 = {.sysctl_tcp_timestamps = 0}, .hash_mix = 0x13572468U};

    /* 4-byte aligned (not 8-byte aligned) IPv6 buffers poisoned with canary function ptr */
    uint32_t raw_buf[12];
    pc_poison_with_canary_fn(raw_buf, sizeof(raw_buf));
    const __be32 *v6_saddr = (const __be32 *)&raw_buf[1];
    const __be32 *v6_daddr = (const __be32 *)&raw_buf[5];

    int seq_distinct = 0;
    int port_diff = 0;
    int netns_diff = 0;

    for (unsigned i = 0; i < 256; i++) {
        __be32 s4 = (__be32)((uint32_t)(uintptr_t)&pc_canary_observer ^ i);
        __be32 d4 = (__be32)(PC_SENTINEL_ADDR_32 ^ (i * 31U));
        __be16 sp = (__be16)(1024U + (u16)i);
        __be16 dp = (__be16)(443U);

        union tcp_seq_and_ts_off r1 =
            post_secure_tcp_seq_and_ts_off_hooked(&net_a, s4, d4, sp, dp);
        union tcp_seq_and_ts_off r2 =
            post_secure_tcp_seq_and_ts_off_hooked(&net_a, s4, d4, sp, dp);

        /* Post-fix invariant 1: ts_off MUST be deterministic per 4-tuple + netns */
        if (r1.ts_off != r2.ts_off) {
            _exit(32);
        }
        /* Post-fix invariant 2: ISN (seq) MUST remain freshly CSPRNG-random */
        if (r1.seq != r2.seq) {
            seq_distinct++;
        }

        /* Post-fix invariant 3: port change (CVE-2026-23247) & netns change alter ts_off */
        union tcp_seq_and_ts_off r_port =
            post_secure_tcp_seq_and_ts_off_hooked(&net_a, s4, d4, (__be16)(sp + 1U), dp);
        if (r_port.ts_off != r1.ts_off) {
            port_diff++;
        }
        union tcp_seq_and_ts_off r_ns =
            post_secure_tcp_seq_and_ts_off_hooked(&net_b, s4, d4, sp, dp);
        if (r_ns.ts_off != r1.ts_off) {
            netns_diff++;
        }

        /* Post-fix invariant 4: timestamps disabled -> ts_off == 0 */
        union tcp_seq_and_ts_off r_off =
            post_secure_tcp_seq_and_ts_off_hooked(&net_off, s4, d4, sp, dp);
        if (r_off.ts_off != 0) {
            _exit(33);
        }

        /* IPv6 determinism + CSPRNG seq + port/netns sensitivity */
        union tcp_seq_and_ts_off v6_1 =
            post_secure_tcpv6_seq_and_ts_off_hooked(&net_a, v6_saddr, v6_daddr, sp, dp);
        union tcp_seq_and_ts_off v6_2 =
            post_secure_tcpv6_seq_and_ts_off_hooked(&net_a, v6_saddr, v6_daddr, sp, dp);
        if (v6_1.ts_off != v6_2.ts_off) {
            _exit(34);
        }
        if (v6_1.seq != v6_2.seq) {
            seq_distinct++;
        }
        union tcp_seq_and_ts_off v6_port =
            post_secure_tcpv6_seq_and_ts_off_hooked(&net_a, v6_saddr, v6_daddr, sp, (__be16)(dp + 1U));
        if (v6_port.ts_off != v6_1.ts_off) {
            port_diff++;
        }
        union tcp_seq_and_ts_off v6_off =
            post_secure_tcpv6_seq_and_ts_off_hooked(&net_off, v6_saddr, v6_daddr, sp, dp);
        if (v6_off.ts_off != 0) {
            _exit(35);
        }
    }

    if (seq_distinct < 500 || port_diff < 500 || netns_diff < 250) {
        _exit(36);
    }

    post_hook_exit();
}

static void case_tirdad_post_legacy_adversarial(void *ctx) {
    (void)ctx;
    g_last_klp_patch = NULL;
    if (post_leg_hook_init() != 0) {
        _exit(40);
    }
    if (!verify_klp_patch_targets_rx(
            g_last_klp_patch,
            (const void *)(uintptr_t)&post_leg_secure_tcp_seq_hooked,
            (const void *)(uintptr_t)&post_leg_secure_tcpv6_seq_hooked)) {
        _exit(41);
    }

    __be32 v6_s[4];
    __be32 v6_d[4];
    pc_poison_with_canary_fn(v6_s, sizeof(v6_s));
    pc_poison_with_sentinel(v6_d, sizeof(v6_d));

    int distinct = 0;
    for (unsigned i = 0; i < 128; i++) {
        u32 a = post_leg_secure_tcp_seq_hooked(0x5a5a5a50U, 0xdeadbeefU, 1234, 80);
        u32 b = post_leg_secure_tcp_seq_hooked(0x5a5a5a50U, 0xdeadbeefU, 1234, 80);
        if (a != b) {
            distinct++;
        }
        u32 c = post_leg_secure_tcpv6_seq_hooked(v6_s, v6_d, 1234, 443);
        u32 d = post_leg_secure_tcpv6_seq_hooked(v6_s, v6_d, 1234, 443);
        if (c != d) {
            distinct++;
        }
    }
    if (distinct < 240) {
        _exit(42);
    }
    post_leg_hook_exit();
}

int main(void) {
    pc_guard_report_t rep;
    int scratch = 0;

    if (pc_guard_run_forked(case_pc_guard_benign, &scratch, &rep) != 0 ||
        rep.exit_status != 0 || rep.pc_controlled != 0) {
        fprintf(stderr, "FAIL: pc_guard benign calibration failed\n");
        return 1;
    }
    pc_guard_print_report("pc_guard_benign_calibration", &rep);

    if (pc_guard_run_forked(case_pc_guard_positive_canary, NULL, &rep) != 0 ||
        rep.pc_controlled != 1 || rep.canary_hits != 1) {
        fprintf(stderr, "FAIL: pc_guard positive canary calibration failed\n");
        return 2;
    }
    pc_guard_print_report("pc_guard_positive_canary_calibration", &rep);

    if (pc_guard_run_forked(case_tirdad_pre_adversarial, NULL, &rep) != 0 ||
        rep.exit_status != 0 || rep.pc_controlled != 0 ||
        rep.canary_hits != 0 || rep.pc_in_rx_text != 1 ||
        rep.indirect_branch_fault != 0) {
        pc_guard_print_report("tirdad_pre_v618_FAIL", &rep);
        fprintf(stderr, "FAIL: pre-fix tirdad violated PC invariance or exited %d\n",
                rep.exit_status);
        return 3;
    }
    pc_guard_print_report("tirdad_pre_v618_adversarial", &rep);

    if (pc_guard_run_forked(case_tirdad_post_adversarial, NULL, &rep) != 0 ||
        rep.exit_status != 0 || rep.pc_controlled != 0 ||
        rep.canary_hits != 0 || rep.pc_in_rx_text != 1 ||
        rep.indirect_branch_fault != 0) {
        pc_guard_print_report("tirdad_post_v618_FAIL", &rep);
        fprintf(stderr, "FAIL: post-fix tirdad violated PC invariance or SYN-cookie invariants (exit=%d)\n",
                rep.exit_status);
        return 4;
    }
    pc_guard_print_report("tirdad_post_v618_adversarial", &rep);

    if (pc_guard_run_forked(case_tirdad_post_legacy_adversarial, NULL, &rep) != 0 ||
        rep.exit_status != 0 || rep.pc_controlled != 0 ||
        rep.canary_hits != 0 || rep.pc_in_rx_text != 1 ||
        rep.indirect_branch_fault != 0) {
        pc_guard_print_report("tirdad_post_legacy_FAIL", &rep);
        fprintf(stderr, "FAIL: post-fix legacy tirdad failed (exit=%d)\n",
                rep.exit_status);
        return 5;
    }
    pc_guard_print_report("tirdad_post_legacy_adversarial", &rep);

    puts("TIRDAD_PC_PROOF_PASS: pre-fix & post-fix PC_CONTROLLED=0, klp_func targets in r-x .text, post-fix deterministic SYN-cookie ts_off + CSPRNG seq verified.");
    return 0;
}
