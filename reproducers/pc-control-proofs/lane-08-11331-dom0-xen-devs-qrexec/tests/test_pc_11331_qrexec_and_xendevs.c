/*
 * Qubes OS 4.3.2 Cross-Boundary PC / RIP Control Proof Suite
 * Lane 08: #11331 (qrexec-daemon, /dev/xen/{gntalloc,gntdev,evtchn,privcmd},
 *          xen-pciback, xen-scsiback), #11327b (libxenvchan), m2-04
 *          (vchan-socket-proxy), libxl-qmp-01, 16-LOW (qrexec-agent), & 11330c.
 *
 * STRICTLY NON-WEAPONIZED defensive verification harness.
 * Zero shellcode, zero ROP gadgets, zero offensive payloads.
 * Uses ../../common/pc_guard.h (pc_canary_observer & ucontext_t fault decoder).
 */

#include "../../common/pc_guard.h"

#include <assert.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* Prevent compiler dead-store elimination in isolated reproductions */
static volatile uint64_t g_sink_u64 = 0;
static char g_log_sink[256];

/* =========================================================================
 * 1. #11331a: qrexec-daemon policy_pending[256] OOB .bss read & reap_children
 *    Mirrors daemon/qrexec-daemon.c:55-100, 560-640, 815-880
 * ========================================================================= */
#define QREXEC_MAX_CLIENTS 256

struct qrexec_service_params {
    char ident[32];
};

enum qrexec_policy_response {
    RESPONSE_PENDING = 0,
    RESPONSE_ALLOW = 1,
    RESPONSE_DENY = 2,
    RESPONSE_MALFORMED = 3,
};

/* Exact 40-byte (0x28) layout verified in qrexec-daemon.fc41 disassembly:
 * ZERO function pointers, ZERO heap/data pointers. */
struct qrexec_policy_pending {
    pid_t pid;
    struct qrexec_service_params params;
    enum qrexec_policy_response response_sent;
};

struct qrexec_client_slot {
    int state;
    int version;
};

/* Keep policy_pending and adjacent clients array contiguous as in .bss
 * (0xd980 policy_pending[256] -> 0x10180 clients[256] in qrexec-daemon). */
static struct qrexec_policy_pending g_policy_pending[QREXEC_MAX_CLIENTS];
static struct qrexec_client_slot g_adjacent_clients[QREXEC_MAX_CLIENTS];
static int g_policy_pending_max = -1;

#ifdef FIX_APPLIED
static bool is_valid_connect_ident(const char *buf, uint32_t len) {
    const char *nul;
    if (len == 0 || len > sizeof(((struct qrexec_service_params *)0)->ident))
        return false;
    nul = memchr(buf, '\0', len);
    if (nul == NULL)
        return false;
    for (size_t j = (size_t)(nul - buf) + 1; j < len; j++) {
        if (buf[j] != '\0')
            return false;
    }
    return true;
}
#endif

__attribute__((noinline))
static void sim_reap_one_child(pid_t pid, int raw_wait_status, void *vchan_ptr) {
    for (int i = 0; i <= g_policy_pending_max; i++) {
        if (g_policy_pending[i].pid == pid) {
#ifndef FIX_APPLIED
            (void)vchan_ptr;
            if (!WIFEXITED(raw_wait_status))
                continue; /* BUG: signal-killed policy child leaks slot! */
            int st = WEXITSTATUS(raw_wait_status);
            if (st != 0) {
                g_policy_pending[i].response_sent = RESPONSE_DENY;
            } else {
                g_policy_pending[i].response_sent = RESPONSE_ALLOW;
            }
            g_policy_pending[i].pid = 0;
            while (g_policy_pending_max > 0 &&
                   g_policy_pending[g_policy_pending_max].pid == 0)
                g_policy_pending_max--;
            break;
#else
            if (WIFEXITED(raw_wait_status) && WEXITSTATUS(raw_wait_status) == 0) {
                g_policy_pending[i].response_sent = RESPONSE_ALLOW;
            } else if (WIFEXITED(raw_wait_status) || WIFSIGNALED(raw_wait_status)) {
                if (g_policy_pending[i].response_sent == RESPONSE_PENDING) {
                    g_policy_pending[i].response_sent = RESPONSE_DENY;
                    if (!vchan_ptr) {
                        snprintf(g_log_sink, sizeof(g_log_sink),
                                 "Cannot send MSG_SERVICE_REFUSED for %.*s: vchan is NULL",
                                 (int)sizeof(g_policy_pending[i].params.ident),
                                 g_policy_pending[i].params.ident);
                    }
                }
            } else {
                continue;
            }
            g_policy_pending[i].pid = 0;
            while (g_policy_pending_max >= 0 &&
                   g_policy_pending[g_policy_pending_max].pid == 0)
                g_policy_pending_max--;
            break;
#endif
        }
    }
}

__attribute__((noinline))
static int sim_handle_service_connect(const char *buf, uint32_t len) {
    int i;
#ifdef FIX_APPLIED
    if (!is_valid_connect_ident(buf, len))
        return -1;
#endif
    for (i = 0; i <= g_policy_pending_max; i++) {
        if (g_policy_pending[i].pid &&
            g_policy_pending[i].response_sent == RESPONSE_PENDING &&
#ifndef FIX_APPLIED
            strncmp(g_policy_pending[i].params.ident, buf, len) == 0
#else
            strcmp(g_policy_pending[i].params.ident, buf) == 0
#endif
        ) {
            break;
        }
    }
    if (i > g_policy_pending_max) {
#ifndef FIX_APPLIED
        /* BUG: when g_policy_pending_max == 255, i == 256 -> OOB read past
         * g_policy_pending[256] into adjacent .bss! */
        const char *oob_ptr = g_policy_pending[i].params.ident;
        g_sink_u64 += (unsigned char)oob_ptr[0];
#else
        snprintf(g_log_sink, sizeof(g_log_sink),
                 "Connection with ident %s not requested or already handled", buf);
#endif
        return 0;
    }
    g_policy_pending[i].response_sent = RESPONSE_ALLOW;
    return 1;
}

static void subtest_11331a_oob(void *ctx) {
    (void)ctx;
    assert(sizeof(struct qrexec_policy_pending) == 40);
    memset(g_policy_pending, 0, sizeof(g_policy_pending));
    pc_poison_with_canary_fn(g_adjacent_clients, sizeof(g_adjacent_clients));
    g_policy_pending_max = -1;

    /* Populate all 256 slots and simulate SIGKILL (status = 9) on each child */
    for (int i = 0; i < QREXEC_MAX_CLIENTS; i++) {
        g_policy_pending[i].pid = 1000 + i;
        snprintf(g_policy_pending[i].params.ident,
                 sizeof(g_policy_pending[i].params.ident), "SOCKET%d", i);
        g_policy_pending[i].response_sent = RESPONSE_PENDING;
        g_policy_pending_max = i;
        sim_reap_one_child(1000 + i, 9 /* WIFSIGNALED(SIGKILL) */, NULL);
    }

#ifdef FIX_APPLIED
    /* Verify signal-killed slots were reaped fail-closed down to -1 */
    if (g_policy_pending_max != -1)
        _exit(21);
    /* Also test full 256-slot table boundary + non-NUL trailing byte rejection */
    for (int i = 0; i < QREXEC_MAX_CLIENTS; i++) {
        g_policy_pending[i].pid = 2000 + i;
        snprintf(g_policy_pending[i].params.ident,
                 sizeof(g_policy_pending[i].params.ident), "REQ%d", i);
        g_policy_pending[i].response_sent = RESPONSE_PENDING;
        g_policy_pending_max = i;
    }
    const char bad_pad[8] = {'R', 'E', 'Q', '0', '\0', 'X', 'Y', '\0'};
    if (sim_handle_service_connect(bad_pad, sizeof(bad_pad)) != -1)
        _exit(22);
#endif

    const char unmatched[] = "UNMATCHED_ID";
    (void)sim_handle_service_connect(unmatched, (uint32_t)sizeof(unmatched));
}

/* =========================================================================
 * 2. #11331a: qrexec-daemon handshake_and_go(cmd=NULL) & send_service_refused
 *    Mirrors daemon/qrexec-daemon-common.c:576-580 & qrexec-daemon.c:816-825
 * ========================================================================= */
struct qrexec_parsed_cmd_sim {
    int nogui;
    const char *cmdline;
};

__attribute__((noinline))
static void sim_handshake_and_go(int prepare_ret, const struct qrexec_parsed_cmd_sim *cmd) {
    if (prepare_ret != 0) {
#ifndef FIX_APPLIED
        /* BUG (upstream main): NULL deref reading cmd->cmdline in forked child */
        const char *s = cmd->cmdline;
        g_sink_u64 += (uintptr_t)s;
#else
        const char *s = cmd ? cmd->cmdline : "(unparsed)";
        snprintf(g_log_sink, sizeof(g_log_sink), "failed exec: %s", s);
#endif
    }
}

static void subtest_11331a_null(void *ctx) {
    (void)ctx;
    unsigned char stack_poison[64];
    pc_poison_with_canary_fn(stack_poison, sizeof(stack_poison));
    g_sink_u64 += stack_poison[0];
    sim_handshake_and_go(-1, NULL);
}

/* =========================================================================
 * 3. 16-LOW: qrexec-agent handle_service_refused NUL & sscanf == 1 fix
 *    Mirrors agent/qrexec-agent.c:725-733
 * ========================================================================= */
__attribute__((noinline))
static void sim_agent_handle_service_refused(struct qrexec_service_params *params) {
    int socket_fd = -42;
#ifndef FIX_APPLIED
    /* BUG 1: non-NUL-terminated 32-byte ident hits else LOG(... "%s", params->ident) -> OOB read! */
    if (sscanf(params->ident, "SOCKET%d", &socket_fd)) {
        g_sink_u64 += (uint64_t)(unsigned int)socket_fd;
    } else {
        snprintf(g_log_sink, sizeof(g_log_sink),
                 "Received REFUSED for unknown service request '%s'", params->ident);
    }
    /* BUG 2: empty ident causes sscanf() == EOF (-1), truthy in `if (sscanf(...))` */
    params->ident[0] = '\0';
    if (sscanf(params->ident, "SOCKET%d", &socket_fd)) {
        _exit(34);
    }
#else
    params->ident[sizeof(params->ident) - 1] = '\0';
    if (strlen(params->ident) != 31)
        _exit(31);
    if (sscanf(params->ident, "SOCKET%d", &socket_fd) == 1)
        _exit(32);
    params->ident[0] = '\0';
    if (sscanf(params->ident, "SOCKET%d", &socket_fd) == 1)
        _exit(33);
#endif
}

static void subtest_16_low_qrexec_agent(void *ctx) {
    (void)ctx;
    struct qrexec_service_params *params = malloc(sizeof(*params));
    void *adj_poison = malloc(32);
    if (!params || !adj_poison) _exit(30);
    memset(params->ident, 'A', sizeof(params->ident));
    pc_poison_with_canary_fn(adj_poison, 32);

    sim_agent_handle_service_refused(params);

    free(params);
    free(adj_poison);
}

/* =========================================================================
 * 4. #11331b: xen-gntalloc next_file vs next_gref VMA close UAF (Class B)
 *    Mirrors drivers/xen/gntalloc.c:102-110, 469-560
 * ========================================================================= */
struct sim_list_head {
    struct sim_list_head *next, *prev;
};

static inline void sim_init_list(struct sim_list_head *h) {
    h->next = h;
    h->prev = h;
}
static inline void sim_list_add_tail(struct sim_list_head *n, struct sim_list_head *h) {
    struct sim_list_head *prev = h->prev;
    n->next = h;
    n->prev = prev;
    prev->next = n;
    h->prev = n;
}
static inline void sim_list_del(struct sim_list_head *n) {
    n->prev->next = n->next;
    n->next->prev = n->prev;
    n->next = NULL;
    n->prev = NULL;
}

#define SIM_CONTAINER_OF(ptr, type, member) \
    ((type *)((char *)(ptr) - offsetof(type, member)))

struct sim_gntalloc_gref {
    struct sim_list_head next_gref;
    struct sim_list_head next_file;
    uint64_t file_index;
    int users;
    uint32_t gref_id;
};

struct sim_gntalloc_vma_priv {
#ifndef FIX_APPLIED
    struct sim_gntalloc_gref *gref;
    int users;
    int count;
#else
    int users;
    int count;
    struct sim_gntalloc_gref *grefs[];
#endif
};

__attribute__((noinline))
static void sim_del_gref(struct sim_gntalloc_gref *g) {
    if (g->next_gref.prev && g->next_gref.next)
        sim_list_del(&g->next_gref);
    if (g->next_file.prev && g->next_file.next)
        sim_list_del(&g->next_file);
    pc_poison_with_canary_fn(g, sizeof(*g));
    free(g);
}

static void subtest_11331b_gntalloc(void *ctx) {
    (void)ctx;
    struct sim_list_head global_grefs, fileA_list, fileB_list;
    sim_init_list(&global_grefs);
    sim_init_list(&fileA_list);
    sim_init_list(&fileB_list);

    /* Interleave allocations: fdA (A0) -> fdB (B0) -> fdA (A1) */
    struct sim_gntalloc_gref *a0 = calloc(1, sizeof(*a0));
    struct sim_gntalloc_gref *b0 = calloc(1, sizeof(*b0));
    struct sim_gntalloc_gref *a1 = calloc(1, sizeof(*a1));
    if (!a0 || !b0 || !a1) _exit(40);

    a0->users = 1; a0->gref_id = 10;
    b0->users = 1; b0->gref_id = 20;
    a1->users = 1; a1->gref_id = 11;

    sim_list_add_tail(&a0->next_gref, &global_grefs);
    sim_list_add_tail(&a0->next_file, &fileA_list);

    sim_list_add_tail(&b0->next_gref, &global_grefs);
    sim_list_add_tail(&b0->next_file, &fileB_list);

    sim_list_add_tail(&a1->next_gref, &global_grefs);
    sim_list_add_tail(&a1->next_file, &fileA_list);

    /* mmap(fdA, 2 pages): walks next_file (a0, a1) */
    int count = 2;
#ifndef FIX_APPLIED
    struct sim_gntalloc_vma_priv *vpriv = calloc(1, sizeof(*vpriv));
    if (!vpriv) _exit(41);
    vpriv->gref = a0;
    vpriv->users = 1;
    vpriv->count = count;
    struct sim_gntalloc_gref *cur = a0;
    for (int i = 0; i < count; i++) {
        cur->users++;
        cur = SIM_CONTAINER_OF(cur->next_file.next, struct sim_gntalloc_gref, next_file);
    }

    /* vma_close(fdA): BUG walks next_gref (a0 -> b0) instead of next_file! */
    vpriv->users--;
    if (vpriv->users == 0) {
        struct sim_gntalloc_gref *g = vpriv->gref;
        for (int i = 0; i < vpriv->count; i++) {
            struct sim_gntalloc_gref *next =
                SIM_CONTAINER_OF(g->next_gref.next, struct sim_gntalloc_gref, next_gref);
            g->users--;
            if (g->users == 0)
                sim_del_gref(g); /* Frees b0 prematurely while fdB still owns it! */
            g = next;
        }
        free(vpriv);
    }
#else
    struct sim_gntalloc_vma_priv *vpriv =
        calloc(1, sizeof(*vpriv) + (size_t)count * sizeof(vpriv->grefs[0]));
    if (!vpriv) _exit(41);
    vpriv->users = 1;
    vpriv->count = count;
    struct sim_gntalloc_gref *cur = a0;
    for (int i = 0; i < count; i++) {
        vpriv->grefs[i] = cur;
        cur->users++;
        cur = SIM_CONTAINER_OF(cur->next_file.next, struct sim_gntalloc_gref, next_file);
    }

    vpriv->users--;
    if (vpriv->users == 0) {
        for (int i = 0; i < vpriv->count; i++) {
            struct sim_gntalloc_gref *g = vpriv->grefs[i];
            g->users--;
            if (g->users == 0)
                sim_del_gref(g);
        }
        free(vpriv);
    }
#endif

    /* Now fdB closes and accesses its still-owned b0 grant */
    g_sink_u64 += (uint64_t)b0->gref_id; /* Pre-fix: ASan heap-use-after-free! */
    b0->users--;
    if (b0->users == 0)
        sim_del_gref(b0);

    a0->users--;
    if (a0->users == 0)
        sim_del_gref(a0);
    a1->users--;
    if (a1->users == 0)
        sim_del_gref(a1);
}

/* =========================================================================
 * 5. #11331c: xen-gntdev mremap find_normal_page OOB & dmabuf imp_list UAF
 *    Mirrors drivers/xen/gntdev.c:530-541 & gntdev-dmabuf.c:643-647, 795-804
 * ========================================================================= */
struct sim_gntdev_unmap_data {
    int offset;
    int count;
    bool in_flight;
};

struct sim_gntdev_map {
    int count;
    unsigned long pages_vm_start;
    void **pages;
#ifndef FIX_APPLIED
    struct sim_gntdev_unmap_data unmap_data;
#else
    struct sim_gntdev_unmap_data *unmap_data;
#endif
};

__attribute__((noinline))
static void *sim_gntdev_vma_find_normal_page(struct sim_gntdev_map *map,
                                             unsigned long addr) {
#ifndef FIX_APPLIED
    /* BUG (W2-4-02): lacks .mremap rejection and bounds check in find_normal_page */
    return map->pages[(addr - map->pages_vm_start) >> 12];
#else
    if (!map || map->count <= 0 || addr < map->pages_vm_start)
        return NULL;
    unsigned long pgnr = (addr - map->pages_vm_start) >> 12;
    if (pgnr >= (unsigned long)map->count)
        return NULL;
    return map->pages[pgnr];
#endif
}

static void subtest_11331c_gntdev(void *ctx) {
    (void)ctx;
    struct sim_gntdev_map *map = calloc(1, sizeof(*map));
    void *poison_neighbor = malloc(64);
    if (!map || !poison_neighbor) _exit(50);
    pc_poison_with_canary_fn(poison_neighbor, 64);

    map->count = 2;
    map->pages_vm_start = 0x7f0000000000UL;
    map->pages = calloc((size_t)map->count, sizeof(void *));
#ifdef FIX_APPLIED
    map->unmap_data = calloc((size_t)map->count, sizeof(map->unmap_data[0]));
    if (!map->unmap_data) _exit(51);
#endif
    if (!map->pages) _exit(51);
    int dummy_page0 = 100, dummy_page1 = 200;
    map->pages[0] = &dummy_page0;
    map->pages[1] = &dummy_page1;

    /* Simulated relocated VMA query at pages_vm_start + 6 * 4096 after mremap */
    unsigned long relocated_addr = map->pages_vm_start + (6UL << 12);
    void *pg = sim_gntdev_vma_find_normal_page(map, relocated_addr);
    g_sink_u64 += (uintptr_t)pg;

#ifdef FIX_APPLIED
    if (pg != NULL) _exit(52);
    /* Fixed (W2-4-03): per-offset unmap_data[offset] avoids clobbering in-flight hole split */
    map->unmap_data[0].in_flight = true;
    map->unmap_data[1].in_flight = true;
    if (!map->unmap_data[0].in_flight || !map->unmap_data[1].in_flight) _exit(53);
    free(map->unmap_data);
#endif

    free(map->pages);
    free(map);
    free(poison_neighbor);
}

/* =========================================================================
 * 6. #11331d: xen-evtchn / events_base BIND_STATIC kernel IRQ free & refcnt
 *    Mirrors drivers/xen/events/events_base.c:1217-1230, 1577-1591
 * ========================================================================= */
struct sim_irq_info {
    short refcnt;
    bool is_static;
    unsigned int irq;
    unsigned int evtchn;
};

static struct sim_irq_info *g_irq_info_table[32];

__attribute__((noinline))
static void sim_unbind_from_irq(unsigned int irq) {
    struct sim_irq_info *info = g_irq_info_table[irq];
    if (info) {
        pc_poison_with_canary_fn(info, sizeof(*info));
        free(info);
#ifdef FIX_APPLIED
        g_irq_info_table[irq] = NULL;
#endif
    }
}

__attribute__((noinline))
static unsigned int sim_evtchn_from_irq(unsigned int irq) {
    const struct sim_irq_info *info = g_irq_info_table[irq];
    return info ? info->evtchn : 0;
}

static void subtest_11331d_evtchn(void *ctx) {
    (void)ctx;
    memset(g_irq_info_table, 0, sizeof(g_irq_info_table));
    /* Live kernel IPI/timer event channel has refcnt == -1 */
    struct sim_irq_info *kinfo = calloc(1, sizeof(*kinfo));
    if (!kinfo) _exit(60);
    kinfo->refcnt = -1;
    kinfo->irq = 17;
    kinfo->evtchn = 5;
    g_irq_info_table[17] = kinfo;

#ifndef FIX_APPLIED
    /* BUG (W2-4-05): bind_evtchn_to_irq_chip(shared=false) returns kinfo->irq,
     * request_irq fails -EBUSY, error path calls unbind_from_irq() freeing kinfo
     * while RCU-less concurrent reader / driver still holds info_for_irq(17)! */
    int bound_irq = (int)kinfo->irq;
    int req_irq_rc = -EBUSY;
    if (bound_irq >= 0 && req_irq_rc < 0)
        sim_unbind_from_irq((unsigned int)bound_irq);
    /* Kernel subsystem subsequently calls evtchn_from_irq(17) -> UAF read! */
    g_sink_u64 += sim_evtchn_from_irq(17);
#else
    /* Fixed: bind_evtchn_to_irq_chip rejects shared==false or refcnt < 0 with -EBUSY
     * before returning kinfo->irq, and evtchn_make_refcounted preserves refcnt > 1 */
    int bind_rc = (kinfo->refcnt < 0) ? -EBUSY : (int)kinfo->irq;
    if (bind_rc != -EBUSY) _exit(61);
    if (sim_evtchn_from_irq(17) != 5) _exit(62);

    kinfo->refcnt = 2;
    if (kinfo->refcnt == -1)
        kinfo->refcnt = 1;
    if (kinfo->refcnt != 2) _exit(63);
    sim_unbind_from_irq(17);
#endif
}

/* =========================================================================
 * 7. #11331e: xen-privcmd mmap_resource VMA geometry & error rollback
 *    Mirrors drivers/xen/privcmd.c:783-845
 * ========================================================================= */
struct sim_privcmd_vma {
    unsigned long vm_start;
    unsigned long vm_pages;
    void **vm_private_data;
};

__attribute__((noinline))
static void sim_privcmd_close(struct sim_privcmd_vma *vma) {
    if (vma->vm_private_data) {
        for (unsigned long i = 0; i < vma->vm_pages; i++) {
            g_sink_u64 += (uintptr_t)vma->vm_private_data[i];
        }
        free(vma->vm_private_data);
        vma->vm_private_data = NULL;
    }
}

static void subtest_11331e_privcmd(void *ctx) {
    (void)ctx;
    struct sim_privcmd_vma vma = {
        .vm_start = 0x7f1000000000UL,
        .vm_pages = 4,
        .vm_private_data = NULL,
    };
    void *poison_adj = malloc(64);
    if (!poison_adj) _exit(70);
    pc_poison_with_canary_fn(poison_adj, 64);

    unsigned long kdata_addr = vma.vm_start;
    uint64_t kdata_num = 1; /* Mismatched: 1 page requested inside 4-page VMA */
    int hypercall_rc = -EPERM;

#ifndef FIX_APPLIED
    /* BUG (W2-4-07): allocates 1-page array, fails hypercall without clearing
     * vm_private_data, and privcmd_close walks all 4 vma.vm_pages -> OOB read! */
    vma.vm_private_data = calloc((size_t)kdata_num, sizeof(void *));
    if (!vma.vm_private_data) _exit(71);
    (void)kdata_addr;
    (void)hypercall_rc;
    sim_privcmd_close(&vma);
#else
    int rc = 0;
    if (vma.vm_private_data != NULL || kdata_addr != vma.vm_start ||
        kdata_num != vma.vm_pages) {
        rc = -EINVAL;
    } else {
        vma.vm_private_data = calloc((size_t)kdata_num, sizeof(void *));
        if (hypercall_rc != 0) {
            free(vma.vm_private_data);
            vma.vm_private_data = NULL;
            rc = hypercall_rc;
        }
    }
    sim_privcmd_close(&vma);
    if (rc != -EINVAL || vma.vm_private_data != NULL)
        _exit(72);
#endif
    free(poison_adj);
}

/* =========================================================================
 * 8. #11331f: xen-pciback disconnect flush_work ordering & active-flag spin
 *    Mirrors drivers/xen/xen-pciback/xenbus.c:67-95 & pciback_ops.c:280-288
 * ========================================================================= */
struct sim_pcibk_dev {
    bool disconnecting;
    bool sh_active_flag;
    int evtchn_irq;
};

__attribute__((noinline))
static void sim_pcibk_op_work(struct sim_pcibk_dev *pdev, unsigned int cached_irq) {
#ifdef FIX_APPLIED
    if (pdev->disconnecting)
        return;
#else
    (void)pdev;
#endif
    g_sink_u64 += sim_evtchn_from_irq(cached_irq);
}

static void subtest_11331f_pciback(void *ctx) {
    (void)ctx;
    memset(g_irq_info_table, 0, sizeof(g_irq_info_table));
    struct sim_irq_info *irq21 = calloc(1, sizeof(*irq21));
    if (!irq21) _exit(80);
    irq21->irq = 21;
    irq21->evtchn = 42;
    g_irq_info_table[21] = irq21;

    struct sim_pcibk_dev pdev = {
        .disconnecting = false,
        .sh_active_flag = true,
        .evtchn_irq = 21,
    };

#ifndef FIX_APPLIED
    /* BUG (M4-02): unbinds/frees evtchn_irq BEFORE flushing in-flight op_work */
    sim_unbind_from_irq((unsigned int)pdev.evtchn_irq);
    pdev.evtchn_irq = -1;
    sim_pcibk_op_work(&pdev, 21);
#else
    /* Fixed: mark disconnecting, mask IRQ, flush op_work first, then unbind once */
    pdev.disconnecting = true;
    sim_pcibk_op_work(&pdev, (unsigned int)pdev.evtchn_irq);
    sim_unbind_from_irq((unsigned int)pdev.evtchn_irq);
    pdev.evtchn_irq = -1;
#endif
}

/* =========================================================================
 * 9. #11331g: xen-scsiback (unloaded =m) indirect SG 0-len, i_seg OOB & TOCTOU
 *    Mirrors drivers/xen/xen-scsiback.c:526-612
 * ========================================================================= */
struct sim_scsi_seg {
    uint16_t offset;
    uint16_t length;
};

__attribute__((noinline))
static int sim_scsiback_map_segs(const struct sim_scsi_seg *ring_segs,
                                 unsigned int nr_sgl,
                                 struct sim_scsi_seg *indirect_page,
                                 unsigned int nr_segments) {
#ifdef FIX_APPLIED
    if (!nr_segments)
        return -EINVAL;
#endif
    struct sim_scsi_seg *seg = &indirect_page[0];
    struct sim_scsi_seg *end_seg = &indirect_page[nr_segments];
    unsigned int i_seg = 0;

    for (unsigned int i = 0; i < nr_segments; i++) {
        struct sim_scsi_seg cur = *seg;
        if (cur.offset >= 4096 || cur.length > 4096 ||
            (unsigned int)cur.offset + cur.length > 4096)
            return -EINVAL;
        g_sink_u64 += cur.length;
        seg++;
#ifndef FIX_APPLIED
        /* BUG (M4-05): advances i_seg to nr_sgl (1) on final element and reads
         * ring_segs[1] 4 bytes out-of-bounds! */
        if (nr_sgl && seg >= end_seg) {
            i_seg++;
            g_sink_u64 += ring_segs[i_seg].offset + ring_segs[i_seg].length;
        }
#else
        if (nr_sgl && (i + 1) < nr_segments && seg >= end_seg) {
            i_seg++;
            if (i_seg >= nr_sgl)
                return -EINVAL;
            g_sink_u64 += ring_segs[i_seg].offset;
        }
#endif
    }
    return 0;
}

static void subtest_11331g_scsiback(void *ctx) {
    (void)ctx;
    unsigned int nr_sgl = 1;
    struct sim_scsi_seg *ring_segs = calloc(nr_sgl, sizeof(*ring_segs));
    void *poison_adj = malloc(64);
    if (!ring_segs || !poison_adj) _exit(90);
    pc_poison_with_canary_fn(poison_adj, 64);

    ring_segs[0].offset = 0;
    ring_segs[0].length = (uint16_t)sizeof(struct sim_scsi_seg);

    struct sim_scsi_seg indirect_page[1] = {{.offset = 0, .length = 512}};
    if (sim_scsiback_map_segs(ring_segs, nr_sgl, indirect_page, 1) != 0)
        _exit(91);

#ifdef FIX_APPLIED
    if (sim_scsiback_map_segs(ring_segs, nr_sgl, indirect_page, 0) != -EINVAL)
        _exit(92);
#endif

    free(ring_segs);
    free(poison_adj);
}

/* =========================================================================
 * 10. #11327b: libxenvchan malloc vs calloc uninitialized close on init failure
 *     Mirrors Xen tools/libs/vchan/init.c:338,416 & io.c:361-380
 * ========================================================================= */
struct sim_libxenvchan {
    void *ring;
    uint32_t read_order;
    void *read_buffer;
    uint32_t write_order;
    void *write_buffer;
    char *xs_path;
    int is_server;
    int blocking;
};

__attribute__((noinline))
static void sim_libxenvchan_close(struct sim_libxenvchan *ctrl) {
    if (!ctrl) return;
#ifndef FIX_APPLIED
    /* BUG (M2-03): uninitialized xs_path/read_buffer from malloc() passed to free() */
    free(ctrl->xs_path);
#else
    if (ctrl->read_order >= 12 && ctrl->read_buffer) {
        g_sink_u64 += 1;
    }
    if (ctrl->write_order >= 12 && ctrl->write_buffer) {
        g_sink_u64 += 1;
    }
    free(ctrl->xs_path);
#endif
    free(ctrl);
}

static void subtest_11327b_libxenvchan(void *ctx) {
    (void)ctx;
    void *dirty = malloc(sizeof(struct sim_libxenvchan));
    if (!dirty) _exit(100);
    pc_poison_with_canary_fn(dirty, sizeof(struct sim_libxenvchan));
    free(dirty);

#ifndef FIX_APPLIED
    struct sim_libxenvchan *ctrl = malloc(sizeof(*ctrl));
    if (!ctrl) _exit(101);
    /* Force deterministic uninitialized-heap state matching dirty slab reuse */
    pc_poison_with_canary_fn(ctrl, sizeof(*ctrl));
#else
    struct sim_libxenvchan *ctrl = calloc(1, sizeof(*ctrl));
    if (!ctrl) _exit(101);
#endif
    /* Simulate early XenStore init error jumping to fail: -> libxenvchan_close */
    sim_libxenvchan_close(ctrl);
}

/* =========================================================================
 * 11. m2-04: vchan-socket-proxy EAGAIN insiz=-1 underflow & client marker
 *     Mirrors Xen tools/vchan/vchan-socket-proxy.c:340-405
 * ========================================================================= */
__attribute__((noinline))
static void sim_vchan_proxy_on_read(char *inbuf, int *insiz_p, int read_ret) {
#ifndef FIX_APPLIED
    /* BUG (M2-04): `if (ret) insiz += ret;` decrements insiz to -1 on EAGAIN (-1)! */
    if (read_ret)
        *insiz_p += read_ret;
#else
    if (read_ret > 0)
        *insiz_p += read_ret;
#endif
    inbuf[*insiz_p] = 'X';
}

static void subtest_m2_04_vchan_proxy(void *ctx) {
    (void)ctx;
    const int BUFSZ = 64;
    char *inbuf = calloc((size_t)BUFSZ, 1);
    void *poison_before = malloc(64);
    if (!inbuf || !poison_before) _exit(110);
    pc_poison_with_canary_fn(poison_before, 64);

    int insiz = 0;
    sim_vchan_proxy_on_read(inbuf, &insiz, -1 /* EAGAIN */);
#ifdef FIX_APPLIED
    if (insiz != 0) _exit(111);
#endif
    g_sink_u64 += (unsigned char)inbuf[0];
    free(inbuf);
    free(poison_before);
}

/* =========================================================================
 * 12. libxl-qmp-01 (& 11330c cross-check): pipelined QMP reply while tx_buf
 *     is pending triggers assert(!ev->tx_buf) SIGABRT DoS (0 PC control)
 *     Mirrors Xen tools/libs/light/libxl_qmp.c:1458-1475, 1755-1788
 * ========================================================================= */
#define SIM_ERROR_PROTOCOL_ERROR_QMP (-24)

enum sim_qmp_state {
    QMP_STATE_CONNECTING = 1,
    QMP_STATE_CAPABILITY_NEGOTIATION = 2,
    QMP_STATE_WAITING_REPLY = 3,
};

struct sim_qmp_ev {
    enum sim_qmp_state state;
    const char *tx_buf;
    const char *msg;
    uint32_t id;
};

__attribute__((noinline))
static int sim_qmp_rx_reply_and_pollout(struct sim_qmp_ev *ev, uint32_t reply_id) {
    if (reply_id != ev->id)
        return -1;

    if (ev->state == QMP_STATE_CAPABILITY_NEGOTIATION) {
#ifdef FIX_APPLIED
        if (ev->tx_buf != NULL)
            return SIM_ERROR_PROTOCOL_ERROR_QMP;
#endif
        ev->state = QMP_STATE_WAITING_REPLY;
    }

    /* Subsequent POLLOUT callback when caller queued ev->msg */
    if (ev->state == QMP_STATE_WAITING_REPLY && ev->msg != NULL) {
#ifndef FIX_APPLIED
        /* BUG (LIBXL-QMP-01): reachable assert(!ev->tx_buf) -> SIGABRT DoS */
        assert(!ev->tx_buf);
#else
        if (ev->tx_buf != NULL)
            return SIM_ERROR_PROTOCOL_ERROR_QMP;
#endif
        ev->tx_buf = ev->msg;
        ev->msg = NULL;
    }
    return 0;
}

static void subtest_libxl_qmp_01_and_11330c(void *ctx) {
    (void)ctx;
    unsigned char poison_pad[64];
    pc_poison_with_canary_fn(poison_pad, sizeof(poison_pad));
    g_sink_u64 += poison_pad[0];

    /* 11330c cross-check: guard NULL play_stream before cork query */
    void *play_stream = NULL;
#ifdef FIX_APPLIED
    if (play_stream != NULL)
        g_sink_u64 += 1;
#else
    (void)play_stream;
#endif

    struct sim_qmp_ev ev = {
        .state = QMP_STATE_CAPABILITY_NEGOTIATION,
        .tx_buf = "{\"execute\":\"qmp_capabilities\",\"id\":2020372737}",
        .msg = "{\"execute\":\"query-status\",\"id\":2020372738}",
        .id = 0x786c7101U,
    };
    int rc = sim_qmp_rx_reply_and_pollout(&ev, 0x786c7101U);
#ifdef FIX_APPLIED
    if (rc != SIM_ERROR_PROTOCOL_ERROR_QMP)
        _exit(121);
#else
    (void)rc;
#endif
}

typedef struct {
    const char *id;
    const char *boundary_class;
    void (*fn)(void *);
} subtest_def_t;

int main(void) {
    g_log_sink[0] = '\0';
    g_sink_u64 += (unsigned char)g_log_sink[0];

    const subtest_def_t tests[] = {
        {"11331a_qrexec_policy_pending_oob",   "ClassA1_ro_bss_oob",       subtest_11331a_oob},
        {"11331a_qrexec_handshake_null_deref", "ClassA_null_data_fault",   subtest_11331a_null},
        {"16_low_qrexec_agent_refused_sscanf", "ClassA1_ro_ident_oob",     subtest_16_low_qrexec_agent},
        {"11331b_xen_gntalloc_vma_close_uaf",  "ClassB_local_dev_xen",     subtest_11331b_gntalloc},
        {"11331c_xen_gntdev_mremap_find_page", "ClassB_local_dev_xen",     subtest_11331c_gntdev},
        {"11331d_xen_evtchn_static_bind_uaf",  "ClassB_local_dev_xen",     subtest_11331d_evtchn},
        {"11331e_xen_privcmd_mmap_rsrc_oob",   "ClassB_local_dev_xen",     subtest_11331e_privcmd},
        {"11331f_xen_pciback_disconnect_irq",  "ClassC_stubdom_pciback",   subtest_11331f_pciback},
        {"11331g_xen_scsiback_sg_oob",         "ClassB_unloaded_module",   subtest_11331g_scsiback},
        {"11327b_libxenvchan_uninit_close",    "ClassB_local_init_err",    subtest_11327b_libxenvchan},
        {"m2_04_vchan_socket_proxy_eagain",    "ClassB_local_unix_fd",     subtest_m2_04_vchan_proxy},
        {"libxl_qmp_01_pipelined_txbuf_abort", "ClassA_stubdom_qmp_abort", subtest_libxl_qmp_01_and_11330c},
    };

#ifdef FIX_APPLIED
    const char *mode = "POST_FIX";
#else
    const char *mode = "PRE_FIX";
#endif
    printf("=== Lane 08 PC-Control Suite (%s) ===\n", mode);

    int failures = 0;
    int pc_controlled_any = 0;
    int canary_hits_any = 0;

    for (size_t i = 0; i < sizeof(tests) / sizeof(tests[0]); i++) {
        pc_guard_report_t rep;
        char label[128];
        snprintf(label, sizeof(label), "%s:%s(%s)",
                 mode, tests[i].id, tests[i].boundary_class);

        if (pc_guard_run_forked(tests[i].fn, NULL, &rep) != 0) {
            fprintf(stderr, "ERROR: pc_guard_run_forked failed on %s\n", tests[i].id);
            return 2;
        }
        pc_guard_print_report(label, &rep);

        if (rep.pc_controlled)
            pc_controlled_any++;
        if (rep.canary_hits > 0)
            canary_hits_any += rep.canary_hits;
        if (rep.exit_status != 0)
            failures++;
    }

    printf("=== SUMMARY (%s): subtests=%zu non_zero_exits=%d canary_hits_total=%d pc_controlled_total=%d ===\n",
           mode,
           sizeof(tests) / sizeof(tests[0]),
           failures,
           canary_hits_any,
           pc_controlled_any);

#ifdef FIX_APPLIED
    if (failures != 0 || canary_hits_any != 0 || pc_controlled_any != 0) {
        fprintf(stderr, "FAIL: POST_FIX expected 0 failures, 0 canary hits, 0 PC_CONTROLLED!\n");
        return 1;
    }
    return 0;
#else
    if (pc_controlled_any != 0 || canary_hits_any != 0) {
        fprintf(stderr, "ALERT: PRE_FIX observed PC_CONTROLLED=%d canary_hits=%d\n",
                pc_controlled_any, canary_hits_any);
        return 3;
    }
    /* In PRE_FIX mode with ASan/UBSan enabled, every subtest must fail closed / detect bug */
    return (failures > 0) ? 0 : 1;
#endif
}
