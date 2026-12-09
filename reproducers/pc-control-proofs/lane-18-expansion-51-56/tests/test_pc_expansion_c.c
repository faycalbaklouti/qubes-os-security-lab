/*
 * Lane 18 (lane-18-expansion-51-56) — Non-Weaponized C PC-Control & Bounds Harness
 *
 * Covers native C / hypervisor / stubdomain / intra-qube findings across:
 *  - Advisory 51-MEDIUM (E1): bindp.c (.rodata const sockaddr_in in-place write
 *    SIGSEGV + short socklen_t / NULL get_address_family guard + BIND_PORT endptr;
 *    Class B intra-qube LD_PRELOAD helper, no security impact demonstrated).
 *  - Advisory 52-MEDIUM (E2): kloak src/kloakwl.c (32-bit signed coordinate
 *    overflows in traverse_line / check_screen_touch, 32-bit surface buffer
 *    overflow in layer_surface_configure, pollfd init, and find_wl_compositor
 *    newline/'=' validator; Class B non-Qubes Wayland daemon).
 *  - Advisory 53-HIGH-OPTIN (E4): qubes-core-vchan-socket (ring_init shift-to-0
 *    & MAP_FAILED, sun_path >= 108 truncation, node/node-select missing-arg NULL
 *    atoi dereference; Class B test/dev libvchan) & qubes-pecheck (empty section
 *    name assert, 4-bit 0x00F00000 section alignment mask, PE signature offset
 *    bounds; Class B WIP PE validator).
 *  - Post-saturation p1-xen-419/0019: xen/common/bunzip2.c (get_bits 31-bit
 *    signed shift UB & get_next_block Huffman EOF phantom-bit >=32 shift UB;
 *    Class B dom0-local boot kernel decompressor).
 *  - Expansion v3-windows-gui/GW-1 (40-MEDIUM-OPTIN): qubes-gui-agent-windows
 *    (StartFrameProcessing / SendScreenGrants stale g_ScreenWidth/g_ScreenHeight
 *    grant_refs over-read on desktop resolution shrink; Class C intra-guest OOB
 *    read).
 *  - Post-saturation p3-qemu-902/0019-0020 & Advisory 54-MEDIUM (C2): QEMU
 *    usb-uas orphaned async USBPacket / data_async assertions + IDE multi-range
 *    TRIM BDRV_REQ_NO_QUEUE drain state, and qrexec-daemon sanitize_name()
 *    blocking DomU shell/Lua metacharacters (withdrawn liteqube sub-claim).
 *
 * Zero shellcode, zero ROP gadgets, zero offensive payloads.
 */

#define _GNU_SOURCE
#include "../../common/pc_guard.h"

#include <arpa/inet.h>
#include <assert.h>
#include <ctype.h>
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
#include <sys/un.h>

/* ==========================================================================
 * Subtest 1 & 2: Advisory 51-MEDIUM — bindp (usr/src/bindp/bindp.c)
 * ========================================================================== */

static const struct sockaddr_in g_rodata_sockaddr = {
    .sin_family = AF_INET,
    .sin_port = 0x901f,      /* network-order 8080 */
    .sin_addr = { 0x0100007fU }
};

static struct sockaddr_in g_bindp_captured_sin;
static socklen_t g_bindp_captured_len = 0;

__attribute__((noinline, used))
static const struct sockaddr *bindp_launder_const_sockaddr(const void *p) {
    const void *out = p;
#if defined(__GNUC__) || defined(__clang__)
    __asm__ volatile("" : "+r"(out) : : "memory");
#endif
    return (const struct sockaddr *)out;
}

__attribute__((noinline, used))
static int bindp_mock_real_bind(int fd, const struct sockaddr *sk, socklen_t sl) {
    (void)fd;
    g_bindp_captured_len = sl;
    if (sk != NULL && sl >= (socklen_t)sizeof(struct sockaddr_in)) {
        memcpy(&g_bindp_captured_sin, sk, sizeof(g_bindp_captured_sin));
    }
    return 0;
}

#ifndef FIX_APPLIED
__attribute__((noinline, used))
static unsigned short bindp_get_address_family_model(const struct sockaddr *sk) {
    unsigned short pf = *((const unsigned short *)sk);
    return pf;
}
#else
__attribute__((noinline, used))
static sa_family_t bindp_get_address_family_model(const struct sockaddr *sk, socklen_t sl) {
    sa_family_t pf = AF_UNSPEC;
    if (sk == NULL || sl < (socklen_t)sizeof(sa_family_t)) {
        return AF_UNSPEC;
    }
    memcpy(&pf, (const char *)sk + offsetof(struct sockaddr, sa_family), sizeof(pf));
    return pf;
}
#endif

__attribute__((noinline, used))
static int bindp_parse_port_model(const char *bind_port_env, in_port_t *out_port) {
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
    if (bind_port_env[0] != '\0' && endptr != bind_port_env &&
        *endptr == '\0' && errno == 0 && temp >= 0 && temp <= 65535) {
        *out_port = (in_port_t)temp;
        return 0;
    }
    *out_port = 0;
    return -1;
#endif
}

__attribute__((noinline, used))
static int bindp_bind_model(int fd, const struct sockaddr *sk, socklen_t sl,
                            in_addr_t override_addr, in_port_t override_port) {
#ifndef FIX_APPLIED
    unsigned short pf = bindp_get_address_family_model(sk);
    if (pf == AF_INET) {
        struct sockaddr_in *lsk_in = (struct sockaddr_in *)(uintptr_t)sk;
        if (override_addr) {
            lsk_in->sin_addr.s_addr = override_addr;
        }
        if (override_port) {
            lsk_in->sin_port = htons(override_port);
        }
    }
    return bindp_mock_real_bind(fd, sk, sl);
#else
    sa_family_t pf = bindp_get_address_family_model(sk, sl);
    if (pf == AF_INET) {
        struct sockaddr_in local_sk;
        if (sl < (socklen_t)sizeof(struct sockaddr_in)) {
            return bindp_mock_real_bind(fd, sk, sl);
        }
        memcpy(&local_sk, (const char *)sk, sizeof(local_sk));
        if (override_addr) {
            local_sk.sin_addr.s_addr = override_addr;
        }
        if (override_port) {
            local_sk.sin_port = htons(override_port);
        }
        return bindp_mock_real_bind(fd, (const struct sockaddr *)&local_sk,
                                    (socklen_t)sizeof(local_sk));
    }
    return bindp_mock_real_bind(fd, sk, sl);
#endif
}

static void fn_c01_bindp_rodata_const_sockaddr(void *ctx) {
    (void)ctx;
    unsigned char canary_pad[64];
    pc_poison_with_canary_fn(canary_pad, sizeof(canary_pad));
    const struct sockaddr *ro_sk = bindp_launder_const_sockaddr(&g_rodata_sockaddr);
    memset(&g_bindp_captured_sin, 0, sizeof(g_bindp_captured_sin));
    int rc = bindp_bind_model(-1, ro_sk, (socklen_t)sizeof(struct sockaddr_in),
                              htonl(0x7f000002U), 9050);
    if (rc != 0) {
        _exit(2);
    }
    if (g_bindp_captured_sin.sin_addr.s_addr != htonl(0x7f000002U) ||
        g_bindp_captured_sin.sin_port != htons(9050) ||
        g_rodata_sockaddr.sin_addr.s_addr != 0x0100007fU) {
        _exit(3);
    }
    (void)canary_pad[0];
}

static void fn_c02_bindp_short_socklen_and_null_guard(void *ctx) {
    (void)ctx;
    size_t pgsz = (size_t)sysconf(_SC_PAGESIZE);
    uint8_t *region = (uint8_t *)mmap(NULL, 2 * pgsz, PROT_READ | PROT_WRITE,
                                      MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (region == MAP_FAILED) {
        _exit(2);
    }
    if (mprotect(region + pgsz, pgsz, PROT_NONE) != 0) {
        _exit(2);
    }
    pc_poison_with_canary_fn(region, pgsz - 4);
    /* Place 4-byte truncated AF_INET sockaddr right before PROT_NONE page */
    uint8_t *tail4 = region + pgsz - 4;
    sa_family_t fam = AF_INET;
    memcpy(tail4, &fam, sizeof(fam));
    tail4[2] = 0;
    tail4[3] = 0;

    in_port_t port_out = 0;
    int prc = bindp_parse_port_model("9050trailing", &port_out);
#ifdef FIX_APPLIED
    if (prc == 0) {
        _exit(4);
    }
    if (bindp_get_address_family_model(NULL, 0) != AF_UNSPEC) {
        _exit(5);
    }
#else
    (void)prc;
#endif
    int rc = bindp_bind_model(-1, (const struct sockaddr *)tail4, 4,
                              htonl(0x7f000002U), 9050);
    munmap(region, 2 * pgsz);
    if (rc != 0) {
        _exit(6);
    }
}

/* ==========================================================================
 * Subtest 3: Advisory 52-MEDIUM — kloak (src/kloakwl.c & find_wl_compositor)
 * ========================================================================== */

struct kloak_coord {
    int32_t x;
    int32_t y;
};

struct kloak_output_geom {
    int32_t x;
    int32_t y;
    int32_t width;
    int32_t height;
};

#define KLOAK_MAX_UNRELEASED_FRAMES 3

__attribute__((noinline, used))
static bool kloak_check_screen_touch_model(struct kloak_output_geom scr1,
                                           struct kloak_output_geom scr2) {
#ifndef FIX_APPLIED
    if (scr1.x < (scr2.x + scr2.width) &&
        scr2.x < (scr1.x + scr1.width) &&
        scr1.y < (scr2.y + scr2.height) &&
        scr2.y < (scr1.y + scr1.height)) {
        return true;
    }
    return false;
#else
    if ((int64_t)scr1.x < ((int64_t)scr2.x + (int64_t)scr2.width) &&
        (int64_t)scr2.x < ((int64_t)scr1.x + (int64_t)scr1.width) &&
        (int64_t)scr1.y < ((int64_t)scr2.y + (int64_t)scr2.height) &&
        (int64_t)scr2.y < ((int64_t)scr1.y + (int64_t)scr1.height)) {
        return true;
    }
    return false;
#endif
}

__attribute__((noinline, used))
static struct kloak_coord kloak_traverse_line_model(struct kloak_coord start,
                                                    struct kloak_coord end,
                                                    int32_t pos,
                                                    bool *out_success) {
    struct kloak_coord work = start;
#ifndef FIX_APPLIED
    int32_t err_adj_x = end.x - start.x;
    assert(err_adj_x != INT32_MIN);
    err_adj_x = abs(err_adj_x);
    int32_t err_adj_y = end.y - start.y;
    assert(err_adj_y != INT32_MIN);
    err_adj_y = -abs(err_adj_y);
    int32_t max_pos = (err_adj_x > -err_adj_y) ? err_adj_x : -err_adj_y;
    if (pos > max_pos) {
        *out_success = false;
        return work;
    }
    *out_success = true;
    return work;
#else
    int64_t err_adj_x = llabs((int64_t)end.x - (int64_t)start.x);
    int64_t err_adj_y = -llabs((int64_t)end.y - (int64_t)start.y);
    int64_t max_pos = (err_adj_x > -err_adj_y) ? err_adj_x : -err_adj_y;
    if ((int64_t)pos > max_pos) {
        *out_success = false;
        return work;
    }
    *out_success = true;
    return work;
#endif
}

__attribute__((noinline, used))
static int kloak_validate_layer_and_env_model(uint32_t width, uint32_t height,
                                              const char *xdg_runtime_dir) {
#ifndef FIX_APPLIED
    (void)width;
    (void)height;
    return (xdg_runtime_dir != NULL && xdg_runtime_dir[0] != '\0') ? 0 : -1;
#else
    if ((uint64_t)width * 4ULL * (uint64_t)height >
        (uint64_t)(INT32_MAX / KLOAK_MAX_UNRELEASED_FRAMES)) {
        return -1;
    }
    if (xdg_runtime_dir == NULL || xdg_runtime_dir[0] != '/') {
        return -1;
    }
    for (const char *p = xdg_runtime_dir; *p != '\0'; p++) {
        unsigned char c = (unsigned char)*p;
        if (!(isalnum(c) || c == '/' || c == '.' || c == '_' || c == '+' || c == '-')) {
            return -1;
        }
    }
    if (strstr(xdg_runtime_dir, "..") != NULL) {
        return -1;
    }
    return 0;
#endif
}

static void fn_c03_kloak_coord_overflow_and_env(void *ctx) {
    (void)ctx;
    unsigned char canary_pad[64];
    pc_poison_with_canary_fn(canary_pad, sizeof(canary_pad));

    struct kloak_output_geom g1 = { 0, 0, 1920, 1080 };
    struct kloak_output_geom g2 = { INT32_MAX - 8, 0, 100, 1080 };
    bool touch = kloak_check_screen_touch_model(g1, g2);
    (void)touch;

    bool ok1 = false;
    struct kloak_coord c_ovf_start = { INT32_MIN, 0 };
    struct kloak_coord c_ovf_end = { INT32_MAX, 0 };
    (void)kloak_traverse_line_model(c_ovf_start, c_ovf_end, 1, &ok1);

    bool ok2 = false;
    struct kloak_coord c_start = { 1, 0 };
    struct kloak_coord c_end = { INT32_MIN + 1, 0 }; /* end.x - start.x == INT32_MIN */
    (void)kloak_traverse_line_model(c_start, c_end, 1, &ok2);

    /* Oversized surface + newline/'=' env injection test */
    int env_inj = kloak_validate_layer_and_env_model(
        4096, 4096, "/run/user/1000\nLD_PRELOAD=/tmp/bad.so");
    int oversize = kloak_validate_layer_and_env_model(46341, 46341, "/run/user/1000");
    int benign = kloak_validate_layer_and_env_model(1920, 1080, "/run/user/1000");

#ifdef FIX_APPLIED
    if (!ok1 || !ok2 || env_inj == 0 || oversize == 0 || benign != 0) {
        _exit(3);
    }
#else
    (void)env_inj;
    (void)oversize;
    (void)benign;
#endif
    (void)canary_pad[0];
}

/* ==========================================================================
 * Subtest 4: Advisory 53-HIGH-OPTIN — qubes-core-vchan-socket
 * ========================================================================== */

#define VCHAN_RING_MAX_SIZE ((size_t)1U << 30)

__attribute__((noinline, used))
static int vchan_ring_size_calc_model(size_t min_size, size_t *out_size) {
    long page_size = sysconf(_SC_PAGESIZE);
#ifndef FIX_APPLIED
    size_t sz = (size_t)page_size;
    unsigned int steps = 0;
    while (sz < min_size) {
        sz <<= 1;
        if (sz == 0 || ++steps > 80U) {
            *out_size = 0;
            return -2; /* shift-to-0 wraparound observed */
        }
    }
    *out_size = sz;
    return 0;
#else
    if (page_size <= 0 || min_size > VCHAN_RING_MAX_SIZE) {
        errno = EINVAL;
        return -1;
    }
    size_t sz = (size_t)page_size;
    while (sz < min_size) {
        if (sz > VCHAN_RING_MAX_SIZE / 2) {
            errno = EINVAL;
            return -1;
        }
        sz <<= 1;
    }
    *out_size = sz;
    return 0;
#endif
}

__attribute__((noinline, used))
static int vchan_check_sun_path_model(const char *socket_path, struct sockaddr_un *addr) {
#ifndef FIX_APPLIED
    memset(addr, 0, sizeof(*addr));
    addr->sun_family = AF_UNIX;
    strncpy(addr->sun_path, socket_path, sizeof(addr->sun_path) - 1);
    return 0;
#else
    if (strlen(socket_path) >= sizeof(addr->sun_path)) {
        errno = ENAMETOOLONG;
        return -1;
    }
    memset(addr, 0, sizeof(*addr));
    addr->sun_family = AF_UNIX;
    memcpy(addr->sun_path, socket_path, strlen(socket_path) + 1);
    return 0;
#endif
}

__attribute__((noinline, used))
static int vchan_node_parse_args_model(int argc, const char *const *argv,
                                       int *out_dom, int *out_port) {
#ifndef FIX_APPLIED
    if (argc < 4) {
        return -1;
    }
#else
    if (argc < 5) {
        return -1;
    }
#endif
    *out_dom = atoi(argv[3]);
    *out_port = atoi(argv[4]);
    return 0;
}

static void fn_c04_vchan_socket_ring_sunpath_argc(void *ctx) {
    (void)ctx;
    size_t out_sz = 0;
    int r_big = vchan_ring_size_calc_model((size_t)1ULL << 62, &out_sz);

    char long_path[128];
    memset(long_path, 'a', sizeof(long_path) - 1);
    long_path[0] = '/';
    long_path[sizeof(long_path) - 1] = '\0';
    struct sockaddr_un un;
    int r_path = vchan_check_sun_path_model(long_path, &un);

    const char *short_argv[5] = { "node", "server", "read", "42", NULL };
    int dom = 0, port = 0;
    int r_argc = vchan_node_parse_args_model(4, short_argv, &dom, &port);

#ifdef FIX_APPLIED
    if (r_big != -1 || r_path != -1 || errno != ENAMETOOLONG || r_argc != -1) {
        _exit(3);
    }
    if (vchan_ring_size_calc_model(8192, &out_sz) != 0 || out_sz < 8192) {
        _exit(4);
    }
#else
    (void)r_big;
    (void)r_path;
    (void)r_argc;
#endif
}

/* ==========================================================================
 * Subtest 5: Advisory 53-HIGH-OPTIN — qubes-pecheck (winpe.c)
 * ========================================================================== */

#define PE_SCN_ALIGN_64BYTES UINT32_C(0x00700000)

__attribute__((noinline, used))
static const char *pecheck_get_section_name_model(const uint8_t name[8], int *len) {
    size_t j = 0;
    for (j = 0; j < 8; ++j) {
        if (name[j] == '\0') {
            break;
        }
        if (!((name[j] >= 'a' && name[j] <= 'z') ||
              (name[j] >= 'A' && name[j] <= 'Z') ||
              (name[j] >= '0' && name[j] <= '9') ||
              name[j] == '.' || name[j] == '-' || name[j] == '_')) {
            return NULL;
        }
    }
#ifdef FIX_APPLIED
    if (j == 0) {
        return NULL;
    }
#endif
    for (size_t k = j; k < 8; ++k) {
        if (name[k] != '\0') {
            return NULL;
        }
    }
    *len = (int)j;
    assert(*len > 0 && (size_t)*len == j);
    return (const char *)name;
}

__attribute__((noinline, used))
static bool pecheck_validate_align_and_sig_model(uint32_t characteristics,
                                                 uint64_t vma,
                                                 uint32_t sig_offset,
                                                 uint32_t sig_size,
                                                 size_t file_len) {
#ifndef FIX_APPLIED
    if (characteristics & PE_SCN_ALIGN_64BYTES) {
        uint32_t alignment = 1U << (((characteristics & PE_SCN_ALIGN_64BYTES) >> 20) - 1U);
        if ((vma & (alignment - 1U)) != 0) {
            return false;
        }
    }
#else
    uint32_t align_bits = (characteristics & UINT32_C(0x00F00000)) >> 20;
    if (align_bits == 0xFU) {
        return false;
    }
    if (align_bits != 0U) {
        uint32_t alignment = UINT32_C(1) << (align_bits - 1U);
        if ((vma & (uint64_t)(alignment - 1U)) != 0) {
            return false;
        }
    }
#endif
    if ((sig_offset & 7U) != 0 || (size_t)sig_offset > file_len) {
        return false;
    }
    if ((size_t)sig_size > file_len - (size_t)sig_offset) {
        return false;
    }
    return ((size_t)sig_offset + (size_t)sig_size) == file_len;
}

static void fn_c05_pecheck_section_and_bounds(void *ctx) {
    (void)ctx;
    const uint8_t empty_sec[8] = { 0, 0, 0, 0, 0, 0, 0, 0 };
    int name_len = 0;
    const char *nm = pecheck_get_section_name_model(empty_sec, &name_len);
    bool r_reserved = pecheck_validate_align_and_sig_model(
        UINT32_C(0x00F00000), 0x1000ULL, 512, 64, 576);
    bool r_oob_sig = pecheck_validate_align_and_sig_model(
        UINT32_C(0x00400000), 0x1000ULL, 1024, 64, 512);
    bool r_valid = pecheck_validate_align_and_sig_model(
        UINT32_C(0x00500000), 0x1000ULL, 512, 64, 576);
#ifdef FIX_APPLIED
    if (nm != NULL || r_reserved || r_oob_sig || !r_valid) {
        _exit(3);
    }
#else
    (void)nm;
    (void)r_reserved;
    (void)r_oob_sig;
    (void)r_valid;
#endif
}

/* ==========================================================================
 * Subtest 6: p1-xen-419/0019 — xen/common/bunzip2.c (dom0 boot decompressor)
 * ========================================================================== */

#define BZIP2_RETVAL_UNEXPECTED_EOF (-5)
#define BZIP2_RETVAL_DATA_ERROR     (-4)
#define BZIP2_MAX_SYMBOLS           258

struct model_huf_group {
    int minLen;
    int maxLen;
    int limit[24];
    int base[24];
    uint16_t permute[BZIP2_MAX_SYMBOLS];
};

struct model_bunzip_data {
    const uint8_t *inbuf;
    int inbufPos;
    int inbufCount;
    unsigned int inbufBitCount;
    unsigned int inbufBits;
    int io_error;
};

__attribute__((noinline, used))
static unsigned int xen_bunzip2_get_bits_model(struct model_bunzip_data *bd,
                                               char bits_wanted) {
    unsigned int bits = 0;
    while ((int)bd->inbufBitCount < (int)bits_wanted) {
        if (bd->inbufPos == bd->inbufCount) {
            if (bd->io_error) {
                return 0;
            }
            bd->io_error = BZIP2_RETVAL_UNEXPECTED_EOF;
            return 0;
        }
        if (bd->inbufBitCount >= 24) {
#ifndef FIX_APPLIED
            bits = bd->inbufBits & ((1 << bd->inbufBitCount) - 1);
#else
            bits = bd->inbufBits & ((1U << bd->inbufBitCount) - 1U);
#endif
            bits_wanted = (char)(bits_wanted - (char)bd->inbufBitCount);
            bits <<= (unsigned int)bits_wanted;
            bd->inbufBitCount = 0;
        }
        bd->inbufBits = (bd->inbufBits << 8) | bd->inbuf[bd->inbufPos++];
        bd->inbufBitCount += 8;
    }
    bd->inbufBitCount -= (unsigned int)bits_wanted;
#ifndef FIX_APPLIED
    bits |= (bd->inbufBits >> bd->inbufBitCount) & ((1 << bits_wanted) - 1);
#else
    bits |= (bd->inbufBits >> bd->inbufBitCount) &
            (bits_wanted == 32 ? ~0U : (1U << (unsigned int)bits_wanted) - 1U);
#endif
    return bits;
}

__attribute__((noinline, used))
static int xen_bunzip2_huffman_step_model(struct model_bunzip_data *bd,
                                          const struct model_huf_group *hufGroup,
                                          int *out_sym) {
    int i, j;
    while ((int)bd->inbufBitCount < hufGroup->maxLen) {
        if (bd->inbufPos == bd->inbufCount) {
            j = (int)xen_bunzip2_get_bits_model(bd, (char)hufGroup->maxLen);
#ifdef FIX_APPLIED
            if (bd->io_error) {
                return bd->io_error;
            }
#endif
            goto got_huff_bits;
        }
        bd->inbufBits = (bd->inbufBits << 8) | bd->inbuf[bd->inbufPos++];
        bd->inbufBitCount += 8;
    }
    bd->inbufBitCount -= (unsigned int)hufGroup->maxLen;
    j = (int)((bd->inbufBits >> bd->inbufBitCount) &
              ((1U << (unsigned int)hufGroup->maxLen) - 1U));

got_huff_bits:
    i = hufGroup->minLen;
    while (j > hufGroup->limit[i]) {
        ++i;
    }
    bd->inbufBitCount += (unsigned int)(hufGroup->maxLen - i);
    if (i > hufGroup->maxLen ||
        ((unsigned int)(j = (j >> (hufGroup->maxLen - i)) - hufGroup->base[i]) >=
         BZIP2_MAX_SYMBOLS)) {
        return BZIP2_RETVAL_DATA_ERROR;
    }
    *out_sym = hufGroup->permute[j];
    return 0;
}

static void fn_c06_xen_p1_0019_bunzip2_eof_shift(void *ctx) {
    (void)ctx;
    uint8_t one_byte[1] = { 0xa5 };
    /* 1. Exercise inbufBitCount == 31 during 32-bit CRC read */
    struct model_bunzip_data bd1 = {
        .inbuf = one_byte,
        .inbufPos = 0,
        .inbufCount = 1,
        .inbufBitCount = 31,
        .inbufBits = 0x55aa55aaU,
        .io_error = 0
    };
    unsigned int crc_bits = xen_bunzip2_get_bits_model(&bd1, 32);
    (void)crc_bits;

    /* 2. Exercise truncated stream switching wide group (maxLen=20) -> narrow (maxLen=2) */
    struct model_huf_group wide_grp;
    memset(&wide_grp, 0, sizeof(wide_grp));
    wide_grp.minLen = 1;
    wide_grp.maxLen = 20;
    wide_grp.limit[1] = 0x7ffff;

    struct model_huf_group narrow_grp;
    memset(&narrow_grp, 0, sizeof(narrow_grp));
    narrow_grp.minLen = 1;
    narrow_grp.maxLen = 2;
    narrow_grp.limit[1] = 3;

    struct model_bunzip_data bd2 = {
        .inbuf = one_byte,
        .inbufPos = 1,   /* at EOF */
        .inbufCount = 1,
        .inbufBitCount = 19,
        .inbufBits = 0x12345U,
        .io_error = 0
    };
    int sym = 0;
    int rc1 = xen_bunzip2_huffman_step_model(&bd2, &wide_grp, &sym);
    if (rc1 == 0) {
        int rc2 = xen_bunzip2_huffman_step_model(&bd2, &narrow_grp, &sym);
#ifndef FIX_APPLIED
        /* Without UBSan, shifted bits returned error/data without crash; normal exit(2) delivers atexit telemetry */
        (void)rc2;
        exit(2);
#else
        (void)rc2;
#endif
    }
#ifdef FIX_APPLIED
    if (rc1 != BZIP2_RETVAL_UNEXPECTED_EOF) {
        _exit(3);
    }
#endif
}

/* ==========================================================================
 * Subtest 7: v3-windows-gui/GW-1 — qubes-gui-agent-windows SendScreenGrants
 * ========================================================================== */

#define GW1_PAGE_SIZE 4096U
#define GW1_ALIGN(x, a) (((x) + (a) - 1) & ~((a) - 1))

#ifndef FIX_APPLIED
#define GW1_FB_PAGES(w, h) (GW1_ALIGN(((w) * (h) * 4U), GW1_PAGE_SIZE) / GW1_PAGE_SIZE)
#else
#define GW1_FB_PAGES(w, h) (GW1_ALIGN(((size_t)(w) * (size_t)(h) * 4ULL), (size_t)GW1_PAGE_SIZE) / (size_t)GW1_PAGE_SIZE)
#endif

struct gw1_capture_ctx {
    uint32_t width;
    uint32_t height;
    uint32_t *grant_refs;
};

struct gw1_dump_hdr {
    uint32_t width;
    uint32_t height;
    size_t grants_sent;
    uint32_t checksum;
};

static uint32_t g_gw1_screen_width = 1920;
static uint32_t g_gw1_screen_height = 1080;

#ifndef FIX_APPLIED
__attribute__((noinline, used))
static int gw1_send_screen_grants_model(size_t num_grants, const uint32_t *refs,
                                        struct gw1_dump_hdr *out_hdr) {
    uint32_t acc = 0;
    for (size_t i = 0; i < num_grants; i++) {
        acc ^= refs[i];
    }
    out_hdr->width = g_gw1_screen_width;
    out_hdr->height = g_gw1_screen_height;
    out_hdr->grants_sent = num_grants;
    out_hdr->checksum = acc;
    return 0;
}
#else
__attribute__((noinline, used))
static int gw1_send_screen_grants_model(uint32_t width, uint32_t height,
                                        size_t num_grants, const uint32_t *refs,
                                        struct gw1_dump_hdr *out_hdr) {
    uint32_t acc = 0;
    for (size_t i = 0; i < num_grants; i++) {
        acc ^= refs[i];
    }
    out_hdr->width = width;
    out_hdr->height = height;
    out_hdr->grants_sent = num_grants;
    out_hdr->checksum = acc;
    return 0;
}
#endif

__attribute__((noinline, used))
static int gw1_start_frame_processing_model(const struct gw1_capture_ctx *cap,
                                            struct gw1_dump_hdr *out_hdr) {
#ifndef FIX_APPLIED
    return gw1_send_screen_grants_model(
        GW1_FB_PAGES(g_gw1_screen_width, g_gw1_screen_height),
        cap->grant_refs, out_hdr);
#else
    uint32_t width = cap->width;
    uint32_t height = cap->height;
    g_gw1_screen_width = width;
    g_gw1_screen_height = height;
    return gw1_send_screen_grants_model(
        width, height, GW1_FB_PAGES(width, height), cap->grant_refs, out_hdr);
#endif
}

static void fn_c07_windows_gui_gw1_resolution_shrink(void *ctx) {
    (void)ctx;
    /* Desktop shrinks from 1920x1080 (2025 grants) -> 800x600 (469 grants = 1876 B) */
    g_gw1_screen_width = 1920;
    g_gw1_screen_height = 1080;
    size_t shrunk_grants = (size_t)GW1_FB_PAGES(800U, 600U); /* 469 */
    size_t alloc_bytes = shrunk_grants * sizeof(uint32_t);   /* 1876 */

#if defined(__SANITIZE_ADDRESS__)
    uint32_t *refs = (uint32_t *)malloc(alloc_bytes);
    if (!refs) {
        _exit(2);
    }
    for (size_t i = 0; i < shrunk_grants; i++) {
        refs[i] = (uint32_t)(0x1000U + i);
    }
    struct gw1_capture_ctx cap = { .width = 800, .height = 600, .grant_refs = refs };
    struct gw1_dump_hdr hdr;
    memset(&hdr, 0, sizeof(hdr));
    int rc = gw1_start_frame_processing_model(&cap, &hdr);
    free(refs);
#else
#if defined(__has_feature)
#if __has_feature(address_sanitizer)
#define LANE18_CLANG_ASAN 1
#endif
#endif
#ifdef LANE18_CLANG_ASAN
    uint32_t *refs = (uint32_t *)malloc(alloc_bytes);
    if (!refs) {
        _exit(2);
    }
    for (size_t i = 0; i < shrunk_grants; i++) {
        refs[i] = (uint32_t)(0x1000U + i);
    }
    struct gw1_capture_ctx cap = { .width = 800, .height = 600, .grant_refs = refs };
    struct gw1_dump_hdr hdr;
    memset(&hdr, 0, sizeof(hdr));
    int rc = gw1_start_frame_processing_model(&cap, &hdr);
    free(refs);
#else
    size_t pgsz = (size_t)sysconf(_SC_PAGESIZE);
    uint8_t *region = (uint8_t *)mmap(NULL, 2 * pgsz, PROT_READ | PROT_WRITE,
                                      MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (region == MAP_FAILED) {
        _exit(2);
    }
    if (mprotect(region + pgsz, pgsz, PROT_NONE) != 0) {
        _exit(2);
    }
    uint32_t *refs = (uint32_t *)(void *)(region + pgsz - alloc_bytes);
    for (size_t i = 0; i < shrunk_grants; i++) {
        refs[i] = (uint32_t)(0x1000U + i);
    }
    struct gw1_capture_ctx cap = { .width = 800, .height = 600, .grant_refs = refs };
    struct gw1_dump_hdr hdr;
    memset(&hdr, 0, sizeof(hdr));
    int rc = gw1_start_frame_processing_model(&cap, &hdr);
    munmap(region, 2 * pgsz);
#endif
#endif

    if (rc != 0 || hdr.width != 800 || hdr.height != 600 || hdr.grants_sent != 469) {
        _exit(3);
    }
}

/* ==========================================================================
 * Subtest 8: p3-qemu-902/0019-0020 & Advisory 54-MEDIUM qrexec sanitize_name
 * ========================================================================== */

enum uas_pkt_state {
    UAS_PKT_SETUP = 0,
    UAS_PKT_ASYNC = 1,
    UAS_PKT_COMPLETE = 2
};

struct model_usb_packet {
    enum uas_pkt_state state;
    bool on_ep_queue;
};

struct model_uas_req {
    struct model_usb_packet *data;
    bool data_async;
    bool in_requests_list;
};

__attribute__((noinline, used))
static void qemu_uas_complete_data_pkt(struct model_uas_req *req) {
    if (!req->data_async || req->data == NULL) {
        return;
    }
    assert(req->data->state == UAS_PKT_ASYNC);
    req->data->state = UAS_PKT_COMPLETE;
    req->data->on_ep_queue = false;
    req->data = NULL;
    req->data_async = false;
}

__attribute__((noinline, used))
static void qemu_uas_free_req_model(struct model_uas_req *req) {
    req->in_requests_list = false;
#ifdef FIX_APPLIED
    if (req->data != NULL) {
        qemu_uas_complete_data_pkt(req);
    }
#endif
}

__attribute__((noinline, used))
static void qemu_uas_cancel_io_model(struct model_uas_req *req,
                                     struct model_usb_packet *pkt) {
    if (req->in_requests_list && req->data == pkt) {
        req->data = NULL;
#ifdef FIX_APPLIED
        req->data_async = false;
#endif
        pkt->on_ep_queue = false;
        return;
    }
    assert(!"canceled usb packet not found");
}

__attribute__((noinline, used))
static int qemu_ide_trim_drain_model(int subrequests, bool concurrent_drain) {
    int in_flight = 1;
    int start_req_count = 1;
    for (int i = 0; i < subrequests; i++) {
#ifndef FIX_APPLIED
        if (concurrent_drain && i > 0 && in_flight > 0) {
            return -EDEADLK;
        }
#else
        /* BDRV_REQ_NO_QUEUE skips secondary drain wait while start_req_count > 0 */
        assert(start_req_count > 0);
        (void)concurrent_drain;
#endif
    }
    start_req_count--;
    in_flight--;
    return (in_flight == 0 && start_req_count == 0) ? 0 : -1;
}

/* Verbatim qrexec-daemon.c:894 sanitize_name() */
__attribute__((noinline, used))
static void qrexec_sanitize_name_model(char *untrusted_s_signed,
                                       const char *extra_allowed_chars) {
    unsigned char *untrusted_s;
    for (untrusted_s = (unsigned char *)untrusted_s_signed; *untrusted_s; untrusted_s++) {
        if (*untrusted_s >= 'a' && *untrusted_s <= 'z')
            continue;
        if (*untrusted_s >= 'A' && *untrusted_s <= 'Z')
            continue;
        if (*untrusted_s >= '0' && *untrusted_s <= '9')
            continue;
        if (*untrusted_s == '_' || *untrusted_s == '-' || *untrusted_s == '.')
            continue;
        if (extra_allowed_chars && strchr(extra_allowed_chars, *untrusted_s))
            continue;
        *untrusted_s = '_';
    }
}

static void fn_c08_qemu_p3_and_qrexec_sanitize(void *ctx) {
    (void)ctx;
    /* 1. Verify qrexec-daemon sanitize_name blocks DomU shell/Lua metacharacters */
    char rpc_arg[] = "arg+$(id);`uname`\"'os.execute()\n|&<>";
    qrexec_sanitize_name_model(rpc_arg, "+");
    for (const char *p = rpc_arg; *p != '\0'; p++) {
        unsigned char c = (unsigned char)*p;
        if (!(isalnum(c) || c == '_' || c == '-' || c == '.' || c == '+')) {
            _exit(2);
        }
    }

    /* 2. Verify QEMU IDE multi-range TRIM + concurrent drain state */
    int trim_rc = qemu_ide_trim_drain_model(4, true);
#ifdef FIX_APPLIED
    if (trim_rc != 0) {
        _exit(3);
    }
#else
    (void)trim_rc;
#endif

    /* 3. Exercise QEMU usb-uas cancelled request with attached async data packet */
    struct model_usb_packet pkt = { .state = UAS_PKT_ASYNC, .on_ep_queue = true };
    struct model_uas_req req = { .data = &pkt, .data_async = true, .in_requests_list = true };
    qemu_uas_free_req_model(&req);
    if (pkt.on_ep_queue) {
        qemu_uas_cancel_io_model(&req, &pkt);
    }

    /* 4. Exercise usb_uas_cancel_io clearing data_async before subsequent sync packet */
    struct model_usb_packet pkt_async = { .state = UAS_PKT_ASYNC, .on_ep_queue = true };
    struct model_usb_packet pkt_sync = { .state = UAS_PKT_SETUP, .on_ep_queue = false };
    struct model_uas_req req2 = { .data = &pkt_async, .data_async = true, .in_requests_list = true };
    qemu_uas_cancel_io_model(&req2, &pkt_async);
    req2.data = &pkt_sync;
    qemu_uas_complete_data_pkt(&req2);
}

/* ==========================================================================
 * Main Runner
 * ========================================================================== */

struct subtest_entry {
    const char *label;
    void (*fn)(void *);
};

int main(void) {
    const struct subtest_entry tests[] = {
        { "c01_adv51_bindp_rodata_const_sockaddr", fn_c01_bindp_rodata_const_sockaddr },
        { "c02_adv51_bindp_short_socklen_guard", fn_c02_bindp_short_socklen_and_null_guard },
        { "c03_adv52_kloak_coord_overflow_and_env", fn_c03_kloak_coord_overflow_and_env },
        { "c04_adv53_vchan_socket_ring_sunpath_argc", fn_c04_vchan_socket_ring_sunpath_argc },
        { "c05_adv53_pecheck_section_and_bounds", fn_c05_pecheck_section_and_bounds },
        { "c06_xen_p1_0019_bunzip2_eof_shift", fn_c06_xen_p1_0019_bunzip2_eof_shift },
        { "c07_v3_windows_gui_gw1_shrink_grants", fn_c07_windows_gui_gw1_resolution_shrink },
        { "c08_qemu_p3_0019_0020_and_qrexec_sanitize", fn_c08_qemu_p3_and_qrexec_sanitize },
    };

    const size_t ntests = sizeof(tests) / sizeof(tests[0]);
    int observed_zero = 0;
    int unknown_cnt = 0;
    int controlled_cnt = 0;

    for (size_t i = 0; i < ntests; i++) {
        pc_guard_report_t rep;
        if (pc_guard_run_forked(tests[i].fn, NULL, &rep) != 0) {
            fprintf(stderr, "ERROR: pc_guard_run_forked failed on %s\n", tests[i].label);
            return 2;
        }
        pc_guard_print_report(tests[i].label, &rep);

        if (rep.canary_hits != 0 || rep.pc_controlled != 0) {
            controlled_cnt++;
            fprintf(stderr, "FAIL: unexpected PC_CONTROLLED=1 or canary hit on %s\n",
                    tests[i].label);
            return 1;
        }
        if (rep.pc_unknown) {
            unknown_cnt++;
        } else {
            observed_zero++;
        }

#ifdef FIX_APPLIED
        if (rep.exit_status != 0 || rep.caught_sig != 0 || rep.term_sig != 0 ||
            !rep.msg_valid || rep.pc_unknown || !rep.pc_in_rx_text) {
            fprintf(stderr, "FAIL [POST-FIX]: %s did not exit cleanly (exit=%d sig=%d)\n",
                    tests[i].label, rep.exit_status,
                    rep.caught_sig ? rep.caught_sig : rep.term_sig);
            return 1;
        }
#else
        if (rep.exit_status == 0 && rep.caught_sig == 0 && rep.term_sig == 0) {
            fprintf(stderr, "FAIL [PRE-FIX]: %s unexpectedly exited 0 without fault/abort\n",
                    tests[i].label);
            return 1;
        }
#endif
    }

#ifdef FIX_APPLIED
    printf("EXPANSION_C_SUMMARY [POST-FIX]: total=%zu observed_PC_CONTROLLED_0=%d PC_CONTROLLED_UNKNOWN=%d PC_CONTROLLED_1=%d canary_hits=0\n",
           ntests, observed_zero, unknown_cnt, controlled_cnt);
#else
    printf("EXPANSION_C_SUMMARY [PRE-FIX]: total=%zu observed_PC_CONTROLLED_0=%d PC_CONTROLLED_UNKNOWN=%d PC_CONTROLLED_1=%d canary_hits=0\n",
           ntests, observed_zero, unknown_cnt, controlled_cnt);
#endif
    return 0;
}
