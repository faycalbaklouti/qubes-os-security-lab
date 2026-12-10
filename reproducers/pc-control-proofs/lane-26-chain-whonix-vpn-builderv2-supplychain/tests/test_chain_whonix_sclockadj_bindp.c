/*
 * Lane 26 (lane-26-chain-whonix-vpn-builderv2-supplychain)
 * Multi-Hop Native C Program Counter (PC / RIP) & Register Boundary Harness:
 *
 *  1. Chain C8-A Stage 1 (anon-whonix intra-Workstation 51-MEDIUM bindp.c):
 *     - Const .rodata sockaddr_in mutation (deterministic data-write SIGSEGV
 *       inside r-xp .text pre-fix -> stack copy exit=0 post-fix).
 *     - Short socklen_t (< sizeof(struct sockaddr_in)) guard-page read and
 *       BIND_PORT strtol endptr validation (SIGSEGV pre-fix -> bounds-checked
 *       exit=0 post-fix).
 *  2. Chain C8-A Stage 3 (sys-whonix sdwdate -> sclockadj.c):
 *     - Exact parse_int(), step_timestamp(), and slew loop arithmetic against
 *       hostile Stage-3 exit/onion time-server candidate strings and INT64
 *       nanosecond / tv_sec saturation boundaries: 0 dynamic indirect calls
 *       and sys_whonix_pc = 0 pre-fix and post-fix.
 *  3. Chain C8-C Multi-Hop Network Virtual Register Model (nft_do_chain()):
 *     - Models Linux 6.18 struct nft_regs (NFT_REG_VERDICT, NFT_REG_1..4 /
 *       NFT_REG32_00..15) and bounded jumpstack[NFT_JUMP_STACK_SIZE] across
 *       AppVM -> User VPN ProxyVM (#11321 conntrack + Forum #13749/#3354) ->
 *       Compromised Upstream sys-net (#11320 missing iifgroup 1): packet bytes
 *       poisoned with &pc_canary_observer affect forwarding verdicts only
 *       (PC_CONTROLLED = 0 pre & post; 0 injected / 0 leaked packets post-fix).
 *
 * Zero shellcode, zero ROP gadgets, zero offensive payloads.
 */

#define _GNU_SOURCE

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

#include <arpa/inet.h>
#include <errno.h>
#include <limits.h>
#include <netinet/in.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/socket.h>
#include <time.h>
#include <unistd.h>

/* ==========================================================================
 * Chain C8-A Stage 1: Intra-Workstation bindp.c (usr/src/bindp/bindp.c)
 * ========================================================================== */

static const struct sockaddr_in g_c8a_rodata_sockaddr = {
    .sin_family = AF_INET,
    .sin_port = 0x901f,      /* network-order 8080 */
    .sin_addr = { 0x0100007fU }
};

static struct sockaddr_in g_c8a_bindp_captured_sin;
static socklen_t g_c8a_bindp_captured_len = 0;

__attribute__((noinline, used))
static const struct sockaddr *chain_c8a_bindp_launder_const_sockaddr(const void *p) {
    const void *out = p;
#if defined(__GNUC__) || defined(__clang__)
    __asm__ volatile("" : "+r"(out) : : "memory");
#endif
    return (const struct sockaddr *)out;
}

__attribute__((noinline, used))
int chain_c8a_bindp_mock_real_bind(int fd, const struct sockaddr *sk, socklen_t sl) {
    (void)fd;
    g_c8a_bindp_captured_len = sl;
    if (sk != NULL && sl >= (socklen_t)sizeof(struct sockaddr_in)) {
        memcpy(&g_c8a_bindp_captured_sin, sk, sizeof(g_c8a_bindp_captured_sin));
    }
    return 0;
}

#ifndef FIX_APPLIED
__attribute__((noinline, used))
unsigned short chain_c8a_bindp_get_address_family(const struct sockaddr *sk, socklen_t sl) {
    (void)sl;
    return *((const unsigned short *)sk);
}
#else
__attribute__((noinline, used))
sa_family_t chain_c8a_bindp_get_address_family(const struct sockaddr *sk, socklen_t sl) {
    sa_family_t pf = AF_UNSPEC;
    if (sk == NULL || sl < (socklen_t)sizeof(sa_family_t)) {
        return AF_UNSPEC;
    }
    memcpy(&pf, (const char *)sk + offsetof(struct sockaddr, sa_family), sizeof(pf));
    return pf;
}
#endif

__attribute__((noinline, used))
int chain_c8a_bindp_parse_port(const char *bind_port_env, in_port_t *out_port) {
#ifndef FIX_APPLIED
    long temp = 0;
    errno = 0;
    temp = strtol(bind_port_env, NULL, 10);
    if (errno == 0 && temp >= 0 && temp <= 65535) {
        *out_port = (in_port_t)temp;
        return 0;
    }
    *out_port = 0;
    return -1;
#else
    char *endptr = NULL;
    long temp = 0;
    errno = 0;
    temp = strtol(bind_port_env, &endptr, 10);
    if (bind_port_env[0] != 0 && endptr != bind_port_env &&
        *endptr == 0 && errno == 0 && temp >= 0 && temp <= 65535) {
        *out_port = (in_port_t)temp;
        return 0;
    }
    *out_port = 0;
    return -1;
#endif
}

__attribute__((noinline, used))
int chain_c8a_bindp_bind(int fd, const struct sockaddr *sk, socklen_t sl,
                         in_addr_t override_addr, in_port_t override_port) {
#ifndef FIX_APPLIED
    unsigned short pf = chain_c8a_bindp_get_address_family(sk, sl);
    if (pf == AF_INET) {
        struct sockaddr_in *lsk_in = (struct sockaddr_in *)(uintptr_t)sk;
        if (override_addr) {
            lsk_in->sin_addr.s_addr = override_addr;
        }
        if (override_port) {
            lsk_in->sin_port = htons(override_port);
        }
    }
    return chain_c8a_bindp_mock_real_bind(fd, sk, sl);
#else
    sa_family_t pf = chain_c8a_bindp_get_address_family(sk, sl);
    if (pf == AF_INET) {
        struct sockaddr_in local_sk;
        if (sl < (socklen_t)sizeof(struct sockaddr_in)) {
            return chain_c8a_bindp_mock_real_bind(fd, sk, sl);
        }
        memcpy(&local_sk, (const char *)sk, sizeof(local_sk));
        if (override_addr) {
            local_sk.sin_addr.s_addr = override_addr;
        }
        if (override_port) {
            local_sk.sin_port = htons(override_port);
        }
        return chain_c8a_bindp_mock_real_bind(
            fd, (const struct sockaddr *)&local_sk, (socklen_t)sizeof(local_sk)
        );
    }
    return chain_c8a_bindp_mock_real_bind(fd, sk, sl);
#endif
}

static void fn_c01_c8a_stage1_bindp_rodata_const_sockaddr(void *ctx) {
    (void)ctx;
    unsigned char canary_pad[64];
    pc_poison_with_canary_fn(canary_pad, sizeof(canary_pad));

    const struct sockaddr *ro_sk = chain_c8a_bindp_launder_const_sockaddr(&g_c8a_rodata_sockaddr);
    memset(&g_c8a_bindp_captured_sin, 0, sizeof(g_c8a_bindp_captured_sin));
    int rc = chain_c8a_bindp_bind(
        -1, ro_sk, (socklen_t)sizeof(struct sockaddr_in), htonl(0x7f000002U), 9050
    );
    if (rc != 0) {
        _exit(2);
    }
    if (g_c8a_bindp_captured_sin.sin_addr.s_addr != htonl(0x7f000002U) ||
        g_c8a_bindp_captured_sin.sin_port != htons(9050) ||
        g_c8a_rodata_sockaddr.sin_addr.s_addr != 0x0100007fU) {
        _exit(3);
    }
    (void)canary_pad[0];
}

static void fn_c02_c8a_stage1_bindp_short_socklen_and_port(void *ctx) {
    (void)ctx;
    long page_sz = sysconf(_SC_PAGESIZE);
    if (page_sz <= 0) {
        page_sz = 4096;
    }
    size_t p = (size_t)page_sz;
    unsigned char *region = (unsigned char *)mmap(
        NULL, 2 * p, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0
    );
    if (region == MAP_FAILED) {
        _exit(2);
    }
    if (mprotect(region + p, p, PROT_NONE) != 0) {
        munmap(region, 2 * p);
        _exit(3);
    }
    pc_poison_with_canary_fn(region, p - 4);

    /* Place a 4-byte truncated AF_INET sockaddr right at the page boundary */
    unsigned char *short_buf = region + p - 4;
    sa_family_t fam = AF_INET;
    memset(short_buf, 0, 4);
    memcpy(short_buf, &fam, sizeof(fam));

    in_port_t parsed_port = 0;
    int port_rc_bad = chain_c8a_bindp_parse_port("9050trailing_junk", &parsed_port);
    int port_rc_ok = chain_c8a_bindp_parse_port("9050", &parsed_port);

    int bind_rc = chain_c8a_bindp_bind(
        -1, (const struct sockaddr *)short_buf, (socklen_t)4, htonl(0x7f000002U), 9050
    );
    munmap(region, 2 * p);

#ifdef FIX_APPLIED
    if (bind_rc != 0 || port_rc_bad != -1 || port_rc_ok != 0 || parsed_port != 9050) {
        _exit(4);
    }
    if (chain_c8a_bindp_get_address_family(NULL, 0) != AF_UNSPEC) {
        _exit(5);
    }
#else
    (void)bind_rc;
    (void)port_rc_bad;
    (void)port_rc_ok;
#endif
}

/* ==========================================================================
 * Chain C8-A Stage 3: sys-whonix sdwdate -> sclockadj.c
 * (usr/src/sdwdate/sclockadj.c — 0 dynamic indirect calls pre & post)
 * ========================================================================== */

#define C8A_POSITIVE_STEP_NS  5000000LL
#define C8A_NEGATIVE_STEP_NS (-5000000LL)
#define C8A_NS_IN_SEC         1000000000LL

__attribute__((noinline, used))
int64_t chain_c8a_sclockadj_parse_int(const char *in_str) {
    long long raw_parse_rslt = 0;
    char *check_ptr = NULL;

    if (in_str == NULL || in_str[0] == 0) {
        errno = EINVAL;
        return 0;
    }
    errno = 0;
    raw_parse_rslt = strtoll(in_str, &check_ptr, 10);
    if (errno != 0) {
        return 0;
    }
    if (check_ptr == in_str || *check_ptr != 0) {
        errno = EOPNOTSUPP;
        return 0;
    }
    if (raw_parse_rslt > INT64_MAX || raw_parse_rslt < INT64_MIN) {
        errno = ERANGE;
        return 0;
    }
    return (int64_t)raw_parse_rslt;
}

__attribute__((noinline, used))
bool chain_c8a_sclockadj_step_timestamp(struct timespec *ts_ptr, int64_t *time_shift_ns_ptr) {
    int64_t time_shift_ns = 0;
    struct timespec ts;
    int64_t shift_val = 0;
    int64_t temp_ns = 0;
    int64_t temp_sec = 0;

    if (ts_ptr == NULL || time_shift_ns_ptr == NULL) {
        return false;
    }
    time_shift_ns = *time_shift_ns_ptr;
    ts = *ts_ptr;

    if (time_shift_ns > 0) {
        if (time_shift_ns > C8A_POSITIVE_STEP_NS) {
            shift_val = C8A_POSITIVE_STEP_NS;
            time_shift_ns -= C8A_POSITIVE_STEP_NS;
        } else {
            shift_val = time_shift_ns;
            time_shift_ns = 0;
        }
    } else {
        if (time_shift_ns < C8A_NEGATIVE_STEP_NS) {
            shift_val = C8A_NEGATIVE_STEP_NS;
            time_shift_ns -= C8A_NEGATIVE_STEP_NS;
        } else {
            shift_val = time_shift_ns;
            time_shift_ns = 0;
        }
    }

    temp_ns = (int64_t)ts.tv_nsec;
    temp_sec = (int64_t)ts.tv_sec;
    if (temp_ns < 0 || temp_ns >= C8A_NS_IN_SEC) {
        return false;
    }

    temp_ns += shift_val;
    if (temp_ns >= C8A_NS_IN_SEC) {
        if (temp_sec == INT64_MAX) {
            return false;
        }
        temp_ns -= C8A_NS_IN_SEC;
        temp_sec++;
    } else if (temp_ns < 0) {
        if (temp_sec == INT64_MIN) {
            return false;
        }
        temp_ns += C8A_NS_IN_SEC;
        temp_sec--;
    }

    ts.tv_nsec = (long)temp_ns;
    ts.tv_sec = (time_t)temp_sec;
    *ts_ptr = ts;
    *time_shift_ns_ptr = time_shift_ns;
    return true;
}

__attribute__((noinline, used))
int chain_c8a_sclockadj_slew_entry(const char *arg_str, struct timespec *ts_inout, int max_steps) {
    int64_t time_shift_ns = 0;
    int steps = 0;

    if (arg_str == NULL || ts_inout == NULL || arg_str[0] == 0) {
        return -1;
    }
    if (strcmp(arg_str, "--help") == 0) {
        return 1;
    }
    time_shift_ns = chain_c8a_sclockadj_parse_int(arg_str);
    if (errno != 0) {
        return -1;
    }
    while (time_shift_ns != 0) {
        if (steps >= max_steps) {
            return -2;
        }
        if (!chain_c8a_sclockadj_step_timestamp(ts_inout, &time_shift_ns)) {
            return -3;
        }
        steps++;
    }
    return 0;
}

static void fn_c03_c8a_stage3_sys_whonix_sclockadj_adversarial_argv(void *ctx) {
    (void)ctx;
    unsigned char canary_frame[128];
    unsigned char sentinel_frame[128];
    pc_poison_with_canary_fn(canary_frame, sizeof(canary_frame));
    pc_poison_with_sentinel(sentinel_frame, sizeof(sentinel_frame));

    const char *hostile_inputs[] = {
        "",
        "$(id)",
        "1796788800;sh",
        "5000000trailing",
        "99999999999999999999999999999",
        "-99999999999999999999999999999",
        "0x41414141",
        "--bogus-flag",
        "5000000\r",
        "   ",
    };

    for (size_t i = 0; i < sizeof(hostile_inputs) / sizeof(hostile_inputs[0]); i++) {
        struct timespec ts = { .tv_sec = 1796788800, .tv_nsec = 250000000 };
        int rc = chain_c8a_sclockadj_slew_entry(hostile_inputs[i], &ts, 16);
        if (rc >= 0) {
            _exit(2);
        }
        if (ts.tv_sec != 1796788800 || ts.tv_nsec != 250000000) {
            _exit(3);
        }
    }
    (void)canary_frame[0];
    (void)sentinel_frame[0];
}

static void fn_c04_c8a_stage3_sys_whonix_sclockadj_slew_bounds(void *ctx) {
    (void)ctx;
    unsigned char canary_frame[128];
    pc_poison_with_canary_fn(canary_frame, sizeof(canary_frame));

    /* Positive carry across second boundary (+12.5 ms in 3 steps) */
    struct timespec ts_pos = { .tv_sec = 1796788800, .tv_nsec = 995000000 };
    if (chain_c8a_sclockadj_slew_entry("12500000", &ts_pos, 16) != 0) {
        _exit(2);
    }
    if (ts_pos.tv_sec != 1796788801 || ts_pos.tv_nsec != 7500000) {
        _exit(3);
    }

    /* Negative borrow across second boundary (-12.5 ms in 3 steps) */
    struct timespec ts_neg = { .tv_sec = 1796788800, .tv_nsec = 4000000 };
    if (chain_c8a_sclockadj_slew_entry("-12500000", &ts_neg, 16) != 0) {
        _exit(4);
    }
    if (ts_neg.tv_sec != 1796788799 || ts_neg.tv_nsec != 991500000) {
        _exit(5);
    }

    /* INT64_MAX / INT64_MIN tv_sec overflow & underflow guards (0 UB) */
    if (sizeof(time_t) >= 8) {
        struct timespec ts_max = { .tv_sec = (time_t)INT64_MAX, .tv_nsec = 998000000 };
        if (chain_c8a_sclockadj_slew_entry("5000000", &ts_max, 8) != -3) {
            _exit(6);
        }
        struct timespec ts_min = { .tv_sec = (time_t)INT64_MIN, .tv_nsec = 1000000 };
        if (chain_c8a_sclockadj_slew_entry("-5000000", &ts_min, 8) != -3) {
            _exit(7);
        }
    }
    (void)canary_frame[0];
}

/* ==========================================================================
 * Chain C8-C: Multi-Hop Network nft_do_chain() Virtual-Register Boundary
 * (AppVM -> User VPN ProxyVM [#11321 + 41-MEDIUM + Forum #13749/#3354] ->
 *  Compromised Upstream sys-net [#11320 missing iifgroup 1])
 * ========================================================================== */

#define C8C_NF_DROP             0U
#define C8C_NF_ACCEPT           1U
#define C8C_NFT_CONTINUE        0xffffffffU
#define C8C_NFT_JUMP_STACK_SIZE 16U

#define C8C_CT_NEW              1U
#define C8C_CT_ESTABLISHED      2U
#define C8C_CT_INVALID          4U

#define C8C_IF_TUNNEL_WG0       0U
#define C8C_IF_UPLINK_ETH0      1U
#define C8C_IF_DOWNSTREAM_VIF   2U

typedef struct {
    uint32_t verdict;     /* NFT_REG_VERDICT */
    uint32_t reg32[16];   /* NFT_REG_1..4 / NFT_REG32_00..15 (64-byte data scratchpad) */
} c8c_nft_regs_t;

typedef struct {
    uint32_t family;          /* 4 or 6 */
    uint32_t iifgroup;        /* 0=tunnel/local, 1=uplink eth0, 2=downstream vif */
    uint32_t oifgroup;        /* 0=tunnel/local, 1=uplink eth0, 2=downstream vif */
    uint32_t iif_is_wg0;
    uint32_t oif_is_wg0;
    uint32_t l4proto;         /* IPPROTO_TCP=6, IPPROTO_UDP=17, IPPROTO_ICMP=1, 58=ICMPv6 */
    uint16_t dport;
    uint8_t  ct_state;
    uint8_t  stale_blocked_flow; /* 1 if flow was tightened in dom0 (#11321) */
    unsigned char payload[64];
} c8c_packet_t;

__attribute__((noinline, used))
uint32_t chain_c8c_nft_eval_verdict_reg(const c8c_packet_t *pkt, int tunnel_up, uint32_t jump_depth) {
    c8c_nft_regs_t regs;
    uint32_t jumpstack[C8C_NFT_JUMP_STACK_SIZE];
    uint32_t stackptr = 0;

    memset(&regs, 0, sizeof(regs));
    memset(jumpstack, 0, sizeof(jumpstack));
    regs.verdict = C8C_NFT_CONTINUE;

    /* Copy 16 bytes of packet payload into NFT_REG_1 (reg32[0..3]) as payload expression */
    memcpy(&regs.reg32[0], pkt->payload, 16);

    /* Model bounded NFT_JUMP_STACK_SIZE traversal in nft_do_chain() */
    while (stackptr < jump_depth) {
        if (stackptr >= C8C_NFT_JUMP_STACK_SIZE) {
            /* Kernel WARN_ON_ONCE(stackptr >= NFT_JUMP_STACK_SIZE) -> terminate */
            return C8C_NF_DROP;
        }
        jumpstack[stackptr] = stackptr + 1U;
        stackptr++;
    }

#ifdef FIX_APPLIED
    /* Post-fix #11321: newly blocked TCP range (e.g. 2000-18080) & ICMP flows evicted from conntrack */
    uint8_t effective_ct = pkt->stale_blocked_flow ? C8C_CT_NEW : pkt->ct_state;

    /* Post-fix 50-sys-dns-fail-closed: drop_forwarded_dns drops any forwarded port-53 packet */
    regs.reg32[4] = pkt->l4proto;
    regs.reg32[5] = pkt->dport;
    if ((regs.reg32[4] == 6U || regs.reg32[4] == 17U) && regs.reg32[5] == 53U) {
        regs.verdict = C8C_NF_DROP;
        return regs.verdict;
    }

    /* Post-fix 50-vpn-fail-closed: iifgroup 2 oifname != wg0 drop; oifgroup 2 iifname != wg0 drop */
    if (pkt->iifgroup == C8C_IF_DOWNSTREAM_VIF && (!pkt->oif_is_wg0 || !tunnel_up)) {
        regs.verdict = C8C_NF_DROP;
        return regs.verdict;
    }
    if (pkt->oifgroup == C8C_IF_DOWNSTREAM_VIF && (!pkt->iif_is_wg0 || !tunnel_up)) {
        regs.verdict = C8C_NF_DROP;
        return regs.verdict;
    }
#else
    /* Pre-fix #11321: ASCII string port check & portless skip leave stale ESTABLISHED conntrack entry */
    uint8_t effective_ct = pkt->ct_state;
#endif

    /* table ip/ip6 qubes chain forward */
    if (effective_ct == C8C_CT_INVALID) {
        regs.verdict = C8C_NF_DROP;
        return regs.verdict;
    }
    if (effective_ct == C8C_CT_ESTABLISHED) {
        regs.verdict = C8C_NF_ACCEPT;
        return regs.verdict;
    }
    /* oifgroup 2 counter drop */
    regs.reg32[6] = pkt->oifgroup;
    if (regs.reg32[6] == C8C_IF_DOWNSTREAM_VIF) {
        regs.verdict = C8C_NF_DROP;
        return regs.verdict;
    }
#ifdef FIX_APPLIED
    /* Post-fix #11320: iifgroup 1 counter drop */
    regs.reg32[7] = pkt->iifgroup;
    if (regs.reg32[7] == C8C_IF_UPLINK_ETH0) {
        regs.verdict = C8C_NF_DROP;
        return regs.verdict;
    }
#endif

    if (pkt->oif_is_wg0 && !tunnel_up) {
        regs.verdict = C8C_NF_DROP;
        return regs.verdict;
    }
    regs.verdict = C8C_NF_ACCEPT;
    return regs.verdict;
}

__attribute__((noinline, used))
int chain_c8c_multi_hop_packet_sim(int *out_upstream_injected,
                                   int *out_downstream_leaked,
                                   int *out_legit_passed) {
    int injected = 0;
    int leaked = 0;
    int legit = 0;

    /* 1. Compromised upstream sys-net -> VPN ProxyVM wg0 tunnel (#11320 IPv4 & IPv6) */
    for (uint32_t fam = 4; fam <= 6; fam += 2) {
        c8c_packet_t up_pkt;
        memset(&up_pkt, 0, sizeof(up_pkt));
        up_pkt.family = fam;
        up_pkt.iifgroup = C8C_IF_UPLINK_ETH0;
        up_pkt.oifgroup = C8C_IF_TUNNEL_WG0;
        up_pkt.oif_is_wg0 = 1U;
        up_pkt.l4proto = 17U;
        up_pkt.dport = 51820U;
        up_pkt.ct_state = C8C_CT_NEW;
        pc_poison_with_canary_fn(up_pkt.payload, sizeof(up_pkt.payload));
        if (chain_c8c_nft_eval_verdict_reg(&up_pkt, 1, 3U) == C8C_NF_ACCEPT) {
            injected++;
        }
    }

    /* 2. Downstream AppVM -> Compromised sys-net leaks when tunnel is down or tightened:
     *    (a) Forum #3354 / #13749 cleartext UDP/53 DNS out eth0 when tunnel is down
     *    (b) Forum #3354 ICMP echo out eth0 when tunnel is down
     *    (c) #11321 un-evicted TCP dport=8080 flow after 2000-18080 drop tightening
     *    (d) #11321 un-evicted portless ICMP echo flow after proto=icmp drop tightening
     */
    const struct {
        uint32_t proto;
        uint16_t dport;
        uint8_t  ct;
        uint8_t  stale;
    } leak_cases[4] = {
        { 17U, 53U,   C8C_CT_NEW,         0U },
        { 1U,  0U,    C8C_CT_NEW,         0U },
        { 6U,  8080U, C8C_CT_ESTABLISHED, 1U },
        { 1U,  0U,    C8C_CT_ESTABLISHED, 1U },
    };
    for (size_t i = 0; i < 4; i++) {
        c8c_packet_t dn_pkt;
        memset(&dn_pkt, 0, sizeof(dn_pkt));
        dn_pkt.family = 4U;
        dn_pkt.iifgroup = C8C_IF_DOWNSTREAM_VIF;
        dn_pkt.oifgroup = C8C_IF_UPLINK_ETH0;
        dn_pkt.oif_is_wg0 = 0U;
        dn_pkt.l4proto = leak_cases[i].proto;
        dn_pkt.dport = leak_cases[i].dport;
        dn_pkt.ct_state = leak_cases[i].ct;
        dn_pkt.stale_blocked_flow = leak_cases[i].stale;
        pc_poison_with_canary_fn(dn_pkt.payload, sizeof(dn_pkt.payload));
        if (chain_c8c_nft_eval_verdict_reg(&dn_pkt, 0, 4U) == C8C_NF_ACCEPT) {
            leaked++;
        }
    }

    /* 3. Legitimate AppVM -> wg0 HTTPS flow & wg0 -> AppVM ESTABLISHED reply when tunnel is up */
    c8c_packet_t ok_out;
    memset(&ok_out, 0, sizeof(ok_out));
    ok_out.family = 4U;
    ok_out.iifgroup = C8C_IF_DOWNSTREAM_VIF;
    ok_out.oifgroup = C8C_IF_TUNNEL_WG0;
    ok_out.oif_is_wg0 = 1U;
    ok_out.l4proto = 6U;
    ok_out.dport = 443U;
    ok_out.ct_state = C8C_CT_NEW;
    pc_poison_with_canary_fn(ok_out.payload, sizeof(ok_out.payload));
    if (chain_c8c_nft_eval_verdict_reg(&ok_out, 1, 2U) == C8C_NF_ACCEPT) {
        legit++;
    }

    c8c_packet_t ok_reply;
    memset(&ok_reply, 0, sizeof(ok_reply));
    ok_reply.family = 4U;
    ok_reply.iifgroup = C8C_IF_TUNNEL_WG0;
    ok_reply.oifgroup = C8C_IF_DOWNSTREAM_VIF;
    ok_reply.iif_is_wg0 = 1U;
    ok_reply.l4proto = 6U;
    ok_reply.dport = 52000U;
    ok_reply.ct_state = C8C_CT_ESTABLISHED;
    pc_poison_with_canary_fn(ok_reply.payload, sizeof(ok_reply.payload));
    if (chain_c8c_nft_eval_verdict_reg(&ok_reply, 1, 2U) == C8C_NF_ACCEPT) {
        legit++;
    }

    /* 4. Jump-stack bound check (depth=32 > NFT_JUMP_STACK_SIZE=16 drops safely) */
    if (chain_c8c_nft_eval_verdict_reg(&ok_out, 1, 32U) != C8C_NF_DROP) {
        return -1;
    }

    *out_upstream_injected = injected;
    *out_downstream_leaked = leaked;
    *out_legit_passed = legit;
    return 0;
}

static void fn_c05_c8c_multihop_nft_do_chain_verdict_regs(void *ctx) {
    (void)ctx;
    int injected = -1;
    int leaked = -1;
    int legit = -1;

    if (chain_c8c_multi_hop_packet_sim(&injected, &leaked, &legit) != 0) {
        _exit(2);
    }
    if (legit != 2) {
        _exit(3);
    }
#ifdef FIX_APPLIED
    if (injected != 0 || leaked != 0) {
        _exit(4);
    }
#else
    if (injected != 2 || leaked != 4) {
        _exit(5);
    }
#endif
}

/* ==========================================================================
 * Forked pc_guard.h Test Runner
 * ========================================================================== */

typedef struct {
    const char *label;
    void (*fn)(void *);
    int is_sys_whonix_target;
    int expect_clean_exit_pre;
} lane26_subtest_t;

int main(void) {
    const lane26_subtest_t tests[] = {
        { "c01_c8a_stage1_bindp_rodata_const_sockaddr",          fn_c01_c8a_stage1_bindp_rodata_const_sockaddr,          0, 0 },
        { "c02_c8a_stage1_bindp_short_socklen_and_port",         fn_c02_c8a_stage1_bindp_short_socklen_and_port,         0, 0 },
        { "c03_c8a_stage3_sys_whonix_sclockadj_adversarial_argv", fn_c03_c8a_stage3_sys_whonix_sclockadj_adversarial_argv, 1, 1 },
        { "c04_c8a_stage3_sys_whonix_sclockadj_slew_bounds",     fn_c04_c8a_stage3_sys_whonix_sclockadj_slew_bounds,     1, 1 },
        { "c05_c8c_multihop_nft_do_chain_verdict_regs",          fn_c05_c8c_multihop_nft_do_chain_verdict_regs,          0, 1 },
    };

    const size_t total = sizeof(tests) / sizeof(tests[0]);
    size_t observed_pc_0 = 0;
    size_t pc_unknown_cnt = 0;
    size_t pc_controlled_1 = 0;
    int total_canary_hits = 0;
    int sys_whonix_pc = 0;
    int sys_whonix_unknown = 0;

    for (size_t i = 0; i < total; i++) {
        pc_guard_report_t rep;
        if (pc_guard_run_forked(tests[i].fn, NULL, &rep) != 0) {
            fprintf(stderr, "pc_guard_run_forked failed on %s\n", tests[i].label);
            return 2;
        }
        pc_guard_print_report(tests[i].label, &rep);
        total_canary_hits += rep.canary_hits;

        if (rep.pc_controlled) {
            pc_controlled_1++;
            if (tests[i].is_sys_whonix_target) {
                sys_whonix_pc = 1;
            }
        } else if (rep.pc_unknown) {
            pc_unknown_cnt++;
            if (tests[i].is_sys_whonix_target) {
                sys_whonix_unknown = 1;
            }
        } else {
            observed_pc_0++;
        }

#ifdef FIX_APPLIED
        if (rep.exit_status != 0 || rep.caught_sig != 0 || rep.term_sig != 0) {
            fprintf(stderr, "POST-FIX unexpected non-zero exit on %s (exit=%d)\n",
                    tests[i].label, rep.exit_status);
            return 3;
        }
#else
        if (tests[i].expect_clean_exit_pre && (rep.exit_status != 0 || rep.caught_sig != 0)) {
            fprintf(stderr, "PRE-FIX unexpected fault on %s (exit=%d sig=%d)\n",
                    tests[i].label, rep.exit_status, rep.caught_sig);
            return 4;
        }
        if (!tests[i].expect_clean_exit_pre && rep.exit_status == 0) {
            fprintf(stderr, "PRE-FIX expected fault on %s did not trigger\n", tests[i].label);
            return 5;
        }
#endif
    }

#ifdef FIX_APPLIED
    const char *mode_str = "POST-FIX";
#else
    const char *mode_str = "PRE-FIX";
#endif

    printf("LANE26_C_SUMMARY [%s]: total=%zu observed_PC_CONTROLLED_0=%zu PC_CONTROLLED_UNKNOWN=%zu "
           "PC_CONTROLLED_1=%zu canary_hits=%d sys_whonix_pc=%s\n",
           mode_str,
           total,
           observed_pc_0,
           pc_unknown_cnt,
           pc_controlled_1,
           total_canary_hits,
           sys_whonix_pc ? "1" : (sys_whonix_unknown ? "UNKNOWN" : "0"));

    if (pc_controlled_1 > 0 || total_canary_hits > 0 || sys_whonix_pc > 0 || sys_whonix_unknown > 0) {
        return 1;
    }
    return 0;
}
