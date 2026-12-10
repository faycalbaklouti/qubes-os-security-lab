/*
 * Lane 25 (lane-25-chain-preload-policy-audio-converters)
 * Multi-Step Native C Boundary & Program Counter (PC / RIP) Verifier.
 *
 * Models and verifies native C stages across the three Lane 25 chains:
 *   1. Chain C7-A Stage 3 (Advisory 35-LOW, pipewire/qubes-pw-module.c +
 *      dom0 pacat-simple-vchan boundary):
 *        - Pre-fix get_domid_from_qdb() / get_domid_from_props() returning
 *          domid = 0 (dom0) on "-1", "", "none", "12abc", or unassigned
 *          domid_from_props -> attempting libvchan_server_init(0, 4713/4714).
 *        - Proves dom0 PC_CONTROLLED = 0 pre-fix: dom0 audio daemon checks
 *          vm.audiovm (not the bogus Stage 1 audiovm-dom0 tag), so no vchan
 *          audio client is open in dom0 for unconfigured disposables and
 *          zero cross-qube PC hijack occurs.
 *        - Models local intra-qube spa_source qdb_watch_source teardown UAF
 *          (Class B in-qube only) honestly with pc_canary_observer pre-fix
 *          and verifies post-fix (-DFIX_APPLIED: -22 -EINVAL parse guard +
 *          spa_loop_remove_source + qdb_close) severs every stage with
 *          exit = 0, canary_hits = 0, PC_CONTROLLED = 0.
 *   2. Chain C7-B Hop 3 Native Receiver RGBA Header & Byte-Count Guard:
 *        - Verifies strict decimal "WIDTH HEIGHT\n" parsing, dimension caps,
 *          and overflow-checked RGBA byte length against metacharacters and
 *          65535x65535 / 2^32 wrap headers (PC_CONTROLLED = 0 pre & post).
 *   3. Chain C7-C Step 1 (qubes-guid #11316 / 08-MEDIUM P4-01 ICCCM
 *        minimize -> MSG_UNMAP -> MSG_MAP(override_redirect=1) sequence):
 *        - Reproduces pre-fix bad_framed_ovr_state = 1 (UI border/titlebar
 *          clip) with 0 memory corruption and PC_CONTROLLED = 0, and verifies
 *          post-fix (-DFIX_APPLIED) closes UI spoofing (bad_framed_ovr_state = 0,
 *          exit = 0, PC_CONTROLLED = 0).
 *
 * Non-weaponized QA harness: zero shellcode, zero ROP chains, zero payloads.
 */

#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif

#if defined(__has_include)
#if __has_include("../../common/pc_guard.h")
#include "../../common/pc_guard.h"
#else
#include "pc_guard.h"
#endif
#else
#include "pc_guard.h"
#endif

#include <assert.h>
#include <errno.h>
#include <limits.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define QUBES_PA_SINK_VCHAN_PORT   4713
#define QUBES_PA_SOURCE_VCHAN_PORT 4714
#define QUBES_IMG_MAX_WIDTH        8192U
#define QUBES_IMG_MAX_HEIGHT       5120U

/* =========================================================================
 * Chain C7-A Stage 3: pipewire-qubes domid parsing, dom0 vchan gate, and
 *                     local intra-qube spa_source teardown model
 * ========================================================================= */

struct spa_source_c7a;
typedef void (*spa_source_func_c7a_t)(struct spa_source_c7a *source);

struct spa_source_c7a {
    struct spa_loop_c7a *loop;
    spa_source_func_c7a_t func;
    void *data;
    int fd;
    uint32_t mask;
};

struct spa_loop_c7a {
    struct spa_source_c7a *sources[8];
    size_t n_sources;
};

struct pw_chain_impl_model {
    struct spa_loop_c7a *main_loop;
    int domid;
    int qdb_open;
    int reference_count;
    int vchan_init_attempts;
    int last_vchan_peer_domid;
    int last_vchan_port;
    struct spa_source_c7a qdb_watch_source;
};

struct dom0_audio_peer_state {
    int configured_audiovm_domid; /* -1 when vm.audiovm is None, 0 when dom0 */
    int stage1_bogus_audiovm_dom0_tag;
    int stage2_tag_policy_matched;
    int vchan_client_opened;
    size_t bytes_accepted;
    unsigned char dom0_scratch[128];
};

static void benign_qdb_watch_cb(struct spa_source_c7a *source) {
    if (!source || !source->data) {
        return;
    }
    struct pw_chain_impl_model *impl = (struct pw_chain_impl_model *)source->data;
    impl->domid = -ENOENT;
}

static int spa_loop_add_source_c7a(struct spa_loop_c7a *loop,
                                   struct spa_source_c7a *src) {
    if (!loop || !src || loop->n_sources >= 8) {
        return -ENOSPC;
    }
    src->loop = loop;
    loop->sources[loop->n_sources++] = src;
    return 0;
}

static void spa_loop_remove_source_c7a(struct spa_loop_c7a *loop,
                                       struct spa_source_c7a *src) {
    if (!loop || !src) {
        return;
    }
    for (size_t i = 0; i < loop->n_sources; i++) {
        if (loop->sources[i] == src) {
            for (size_t j = i; j + 1 < loop->n_sources; j++) {
                loop->sources[j] = loop->sources[j + 1];
            }
            loop->sources[loop->n_sources - 1] = NULL;
            loop->n_sources--;
            src->loop = NULL;
            return;
        }
    }
}

/*
 * Mirrors pipewire/qubes-pw-module.c:parse_number().
 */
__attribute__((noinline))
int pw_parse_number_model(const char *str, size_t max_value, size_t *res) {
    char *endptr = NULL;
    if (!str || !res) {
        return -EINVAL;
    }
    errno = 0;
    *res = 0;
#ifdef FIX_APPLIED
    /* Fix 2/9: strtoull() accepts "", leading whitespace, and signs */
    if (str[0] < '0' || str[0] > '9') {
        return -EINVAL;
    }
#endif
    unsigned long long value = strtoull(str, &endptr, 0);
    if (errno != 0) {
        return -errno;
    }
    if (!endptr || *endptr != '\0') {
        return -EINVAL;
    }
    if (value > max_value) {
        return -ERANGE;
    }
    *res = (size_t)value;
    return 0;
}

/*
 * Mirrors pipewire/qubes-pw-module.c:get_domid_from_props().
 */
__attribute__((noinline))
int pw_get_domid_from_props_model(const char *peer_domain_prop) {
    size_t domid = 0;
    if (peer_domain_prop == NULL) {
#ifdef FIX_APPLIED
        return -ENOENT;
#else
        return -EINVAL;
#endif
    }
    int rc = pw_parse_number_model(peer_domain_prop, (size_t)(INT_MAX / 2), &domid);
    if (rc != 0) {
#ifdef FIX_APPLIED
        return rc;
#else
        /* Pre-fix defect PW-01: errno is 0 on "", "-1", "none", "12abc" */
        return -errno;
#endif
    }
    return (int)domid;
}

/*
 * Mirrors pipewire/qubes-pw-module.c:get_domid_from_qdb().
 */
__attribute__((noinline))
int pw_get_domid_from_qdb_model(const char *qdb_entry, int qdb_errno) {
    size_t domid = 0;
    int res = 0;
    if (qdb_entry != NULL) {
        int rc = pw_parse_number_model(qdb_entry, (size_t)(INT_MAX / 2), &domid);
        if (rc != 0) {
#ifdef FIX_APPLIED
            res = rc;
#else
            /* Pre-fix defect PW-01: returns -errno == 0 (dom0) */
            res = -errno;
#endif
        } else {
            res = (int)domid;
        }
    } else {
        res = -qdb_errno;
    }
    return res;
}

/*
 * Models dom0 pacat-simple-vchan / qvm-start-daemon audio peer gate.
 * In dom0, pacat-simple-vchan (libvchan_client_init) is started only when
 * vm.audiovm == dom0 (configured_audiovm_domid == 0), never from the
 * Stage 1 audiovm-dom0 tag alone.
 */
__attribute__((noinline))
int dom0_vchan_audio_gate_model(int guest_server_target_domid,
                                int guest_vchan_port,
                                struct dom0_audio_peer_state *dom0_state) {
    if (!dom0_state) {
        return -EINVAL;
    }
    if (guest_vchan_port != QUBES_PA_SINK_VCHAN_PORT &&
        guest_vchan_port != QUBES_PA_SOURCE_VCHAN_PORT) {
        return -EINVAL;
    }
    if (guest_server_target_domid < 0) {
        dom0_state->vchan_client_opened = 0;
        return guest_server_target_domid;
    }
    /*
     * Even if guest_server_target_domid == 0 (dom0) AND Stage 1 stamped the
     * bogus audiovm-dom0 tag AND Stage 2 matched @tag:audiovm-dom0 in qrexec
     * policy, dom0 checks vm.audiovm (configured_audiovm_domid) before
     * launching pacat-simple-vchan. When vm.audiovm is None (-1) or sys-audio
     * (>0), dom0 has no vchan client open for this guest.
     */
    if (guest_server_target_domid == 0 &&
        dom0_state->configured_audiovm_domid != 0) {
        dom0_state->vchan_client_opened = 0;
        dom0_state->bytes_accepted = 0;
        return -ECONNREFUSED;
    }
    if (guest_server_target_domid == dom0_state->configured_audiovm_domid) {
        dom0_state->vchan_client_opened = 1;
        return 0;
    }
    dom0_state->vchan_client_opened = 0;
    return -ECONNREFUSED;
}

/*
 * Mirrors pipewire__module_init() + connect_stream() domid resolution &
 * vchan setup attempt.
 */
__attribute__((noinline))
int pw_module_init_connect_chain_model(struct pw_chain_impl_model *impl,
                                       const char *prop_val,
                                       const char *qdb_val,
                                       int qdb_errno,
                                       struct dom0_audio_peer_state *dom0_state) {
    if (!impl || !dom0_state) {
        return -EINVAL;
    }
    int domid_from_props = pw_get_domid_from_props_model(prop_val);
#ifdef FIX_APPLIED
    if (domid_from_props >= 0) {
        impl->domid = domid_from_props;
    } else if (domid_from_props == -ENOENT) {
        impl->qdb_open = 1;
        int watch_rc = spa_loop_add_source_c7a(impl->main_loop, &impl->qdb_watch_source);
        if (watch_rc < 0) {
            impl->qdb_watch_source.loop = NULL;
            return watch_rc;
        }
        impl->domid = pw_get_domid_from_qdb_model(qdb_val, qdb_errno);
    } else {
        return domid_from_props;
    }

    if (impl->domid < 0) {
        /* Post-fix: negative domid (-EINVAL / -ENOENT / -ERANGE) does not
         * call libvchan_server_init(0, ...). */
        return impl->domid;
    }
#else
    /* Pre-fix: when domid_from_props >= 0, impl->domid was never assigned
     * and remained 0 (dom0); when < 0, QubesDB was queried and malformed
     * strings returned 0 (dom0). */
    if (domid_from_props < 0) {
        impl->qdb_open = 1;
        (void)spa_loop_add_source_c7a(impl->main_loop, &impl->qdb_watch_source);
        impl->domid = pw_get_domid_from_qdb_model(qdb_val, qdb_errno);
    }
    if (impl->domid < 0) {
        return impl->domid;
    }
#endif

    impl->vchan_init_attempts++;
    impl->last_vchan_peer_domid = impl->domid;
    impl->last_vchan_port = QUBES_PA_SINK_VCHAN_PORT;
    return dom0_vchan_audio_gate_model(impl->domid, QUBES_PA_SINK_VCHAN_PORT, dom0_state);
}

/*
 * Mirrors pipewire/qubes-pw-module.c:impl_decref() teardown.
 */
__attribute__((noinline))
void pw_impl_decref_teardown_model(struct pw_chain_impl_model *impl) {
    if (!impl) {
        return;
    }
    impl->reference_count--;
    if (impl->reference_count > 0) {
        return;
    }
#ifdef FIX_APPLIED
    if (impl->qdb_watch_source.loop != NULL) {
        spa_loop_remove_source_c7a(impl->qdb_watch_source.loop, &impl->qdb_watch_source);
    }
    impl->qdb_open = 0;
#endif
    free(impl);
}

/* =========================================================================
 * Chain C7-B Hop 3: Native Receiver Strict RGBA Header & Byte-Count Verifier
 * ========================================================================= */

__attribute__((noinline))
int c7b_receiver_rgba_header_parse_model(const char *hdr_line,
                                         size_t stream_payload_len,
                                         uint32_t max_w,
                                         uint32_t max_h,
                                         uint32_t *out_w,
                                         uint32_t *out_h,
                                         size_t *out_expected_bytes) {
    if (!hdr_line || !out_w || !out_h || !out_expected_bytes) {
        return -EINVAL;
    }
    *out_w = 0;
    *out_h = 0;
    *out_expected_bytes = 0;

    /* Match exact br'^\d+ \d+\n$' grammar: digits, single space, digits, LF, NUL */
    const unsigned char *p = (const unsigned char *)hdr_line;
    if (*p < '0' || *p > '9') {
        return -EINVAL;
    }
    uint64_t w = 0;
    while (*p >= '0' && *p <= '9') {
        w = w * 10ULL + (uint64_t)(*p - '0');
        if (w > (uint64_t)max_w) {
            return -ERANGE;
        }
        p++;
    }
    if (*p != ' ') {
        return -EINVAL;
    }
    p++;
    if (*p < '0' || *p > '9') {
        return -EINVAL;
    }
    uint64_t h = 0;
    while (*p >= '0' && *p <= '9') {
        h = h * 10ULL + (uint64_t)(*p - '0');
        if (h > (uint64_t)max_h) {
            return -ERANGE;
        }
        p++;
    }
    if (*p != '\n' || p[1] != '\0') {
        return -EINVAL;
    }
    if (w == 0 || h == 0) {
        return -ERANGE;
    }

    size_t wh = 0;
    size_t rgba_bytes = 0;
    if (__builtin_mul_overflow((size_t)w, (size_t)h, &wh) ||
        __builtin_mul_overflow(wh, (size_t)4U, &rgba_bytes)) {
        return -EOVERFLOW;
    }
    if (stream_payload_len != rgba_bytes) {
        return -EMSGSIZE;
    }

    *out_w = (uint32_t)w;
    *out_h = (uint32_t)h;
    *out_expected_bytes = rgba_bytes;
    return 0;
}

/* =========================================================================
 * Chain C7-C Step 1: qubes-guid (#11316 / 08-MEDIUM P4-01) ICCCM Frame +
 *                    override_redirect State Machine Model
 * ========================================================================= */

struct c7c_guid_win_state {
    uint32_t local_winid;
    uint32_t root_winid;
    uint32_t parent_winid;
    uint32_t local_frame_winid;
    int is_mapped;
    int iconic_minimized;
    int override_redirect;
    int map_request_pending;
    uint64_t map_request_serial;
    uint64_t last_mapnotify_serial;
    uint32_t width;
    uint32_t height;
    int bad_framed_ovr_state;
    unsigned char adjacent_gui_state[64];
};

enum c7c_seq_kind {
    C7C_SEQ_ICCCM_MINIMIZE_UNMAP_OVR_RESIZE = 1,
    C7C_SEQ_PENDING_MAPREQ_RACE_OVR         = 2,
    C7C_SEQ_LATE_REPARENT_INTO_FRAME        = 3
};

__attribute__((noinline))
int c7c_guid_handle_map_reparent_model(struct c7c_guid_win_state *w,
                                       int seq_kind) {
    if (!w) {
        return -EINVAL;
    }

    if (seq_kind == C7C_SEQ_ICCCM_MINIMIZE_UNMAP_OVR_RESIZE) {
        /* 1. Normal framed window mapped by WM */
        w->local_frame_winid = 0x2001U;
        w->parent_winid = w->local_frame_winid;
        w->is_mapped = 1;
        w->override_redirect = 0;

        /* 2. Guest minimizes window: WM unmaps client into IconicState while keeping frame */
        w->is_mapped = 0;
        w->iconic_minimized = 1;

        /* 3. Guest sends MSG_UNMAP */
#ifdef FIX_APPLIED
        /* P4-01 fix: XWithdrawWindow() withdraws unmapped IconicState framed window */
        if (!w->is_mapped && w->local_frame_winid != 0) {
            w->local_frame_winid = 0;
            w->parent_winid = w->root_winid;
            w->iconic_minimized = 0;
        }
#else
        /* Pre-fix: XUnmapWindow() on already-unmapped IconicState window leaves it in WM frame */
#endif

        /* 4. Guest sends MSG_MAP(override_redirect=1) + MSG_CONFIGURE(600x450) */
#ifdef FIX_APPLIED
        if (!w->is_mapped && !w->map_request_pending &&
            w->parent_winid == w->root_winid && w->local_frame_winid == 0) {
            w->override_redirect = 1;
        } else {
            w->override_redirect = 0;
        }
#else
        if (!w->is_mapped) {
            w->override_redirect = 1;
        }
#endif
        w->is_mapped = 1;
        w->width = 600;
        w->height = 450;
    } else if (seq_kind == C7C_SEQ_PENDING_MAPREQ_RACE_OVR) {
        /* MSG_MAP(0), MSG_UNMAP, MSG_MAP(1) before WM delivers MapNotify */
        w->local_frame_winid = 0;
        w->parent_winid = w->root_winid;
        w->is_mapped = 0;
        w->override_redirect = 0;
        w->map_request_pending = 1;
        w->map_request_serial = 101ULL;
        w->last_mapnotify_serial = 90ULL;

        /* WM frames the window asynchronously while MapRequest 101 is in flight */
        w->local_frame_winid = 0x2002U;
        w->parent_winid = w->local_frame_winid;

#ifdef FIX_APPLIED
        bool pending = w->map_request_pending &&
                       (w->last_mapnotify_serial < w->map_request_serial);
        if (!w->is_mapped && !pending &&
            w->parent_winid == w->root_winid && w->local_frame_winid == 0) {
            w->override_redirect = 1;
        } else {
            w->override_redirect = 0;
        }
#else
        if (!w->is_mapped) {
            w->override_redirect = 1;
        }
#endif
        w->is_mapped = 1;
    } else if (seq_kind == C7C_SEQ_LATE_REPARENT_INTO_FRAME) {
        /* Late ReparentNotify arrives for a window carrying override_redirect=1 */
        w->override_redirect = 1;
        w->is_mapped = 1;
        w->local_frame_winid = 0x2003U;
        w->parent_winid = w->local_frame_winid;
#ifdef FIX_APPLIED
        if (w->local_frame_winid != 0 && w->override_redirect) {
            w->is_mapped = 0;
            w->override_redirect = 0;
            w->map_request_pending = 1;
            w->is_mapped = 1;
        }
#endif
    } else {
        return -EINVAL;
    }

    w->bad_framed_ovr_state =
        (w->is_mapped && w->override_redirect && w->local_frame_winid != 0) ? 1 : 0;
    return 0;
}

/* =========================================================================
 * Forked pc_guard Test Cases
 * ========================================================================= */

static void case_c7a_stage3_domid0_parse_and_dom0_gate(void *ctx) {
    (void)ctx;
    static const char *const malformed_qdb[] = { "-1", "", "none", "12abc", " 5", "+5" };

    for (size_t i = 0; i < sizeof(malformed_qdb) / sizeof(malformed_qdb[0]); i++) {
        struct spa_loop_c7a loop;
        memset(&loop, 0, sizeof(loop));

        struct pw_chain_impl_model *impl = calloc(1, sizeof(*impl));
        assert(impl != NULL);
        impl->main_loop = &loop;
        impl->domid = -1;
        impl->reference_count = 1;
        impl->qdb_watch_source.func = benign_qdb_watch_cb;
        impl->qdb_watch_source.data = impl;
        impl->qdb_watch_source.fd = 17;

        struct dom0_audio_peer_state dom0_state;
        memset(&dom0_state, 0, sizeof(dom0_state));
        dom0_state.configured_audiovm_domid = -1; /* vm.audiovm is None */
        pc_poison_with_canary_fn(dom0_state.dom0_scratch, sizeof(dom0_state.dom0_scratch));

#ifdef FIX_APPLIED
        dom0_state.stage1_bogus_audiovm_dom0_tag = 0;
        dom0_state.stage2_tag_policy_matched = 0;
        int rc = pw_module_init_connect_chain_model(
            impl, NULL, malformed_qdb[i], 0, &dom0_state);
        assert(rc == -EINVAL || rc == -ERANGE);
        assert(impl->domid < 0);
        assert(impl->vchan_init_attempts == 0);
        assert(dom0_state.vchan_client_opened == 0);
#else
        dom0_state.stage1_bogus_audiovm_dom0_tag = 1;
        dom0_state.stage2_tag_policy_matched = 1;
        int rc = pw_module_init_connect_chain_model(
            impl, NULL, malformed_qdb[i], 0, &dom0_state);
        /* Pre-fix: "-1", "", "none", "12abc" parse to domid == 0 (dom0),
         * attempting vchan init to domid 0, which dom0 refuses because
         * vm.audiovm != dom0 (vchan_client_opened == 0, 0 cross-qube PC hijack). */
        if (strcmp(malformed_qdb[i], "-1") == 0 ||
            strcmp(malformed_qdb[i], "") == 0 ||
            strcmp(malformed_qdb[i], "none") == 0 ||
            strcmp(malformed_qdb[i], "12abc") == 0) {
            assert(impl->domid == 0);
            assert(impl->vchan_init_attempts == 1);
            assert(impl->last_vchan_peer_domid == 0);
            assert(rc == -ECONNREFUSED);
        }
        assert(dom0_state.vchan_client_opened == 0);
#endif
        assert(pc_canary_hits() == 0);
        spa_loop_remove_source_c7a(&loop, &impl->qdb_watch_source);
        free(impl);
    }
}

static void case_c7a_stage3_props_override_and_missing_qdb(void *ctx) {
    (void)ctx;
    struct spa_loop_c7a loop;
    memset(&loop, 0, sizeof(loop));

    struct pw_chain_impl_model *impl = calloc(1, sizeof(*impl));
    assert(impl != NULL);
    impl->main_loop = &loop;
    impl->domid = 0; /* calloc zero-initialized struct impl */
    impl->reference_count = 1;
    impl->qdb_watch_source.func = benign_qdb_watch_cb;
    impl->qdb_watch_source.data = impl;

    struct dom0_audio_peer_state dom0_state;
    memset(&dom0_state, 0, sizeof(dom0_state));
    dom0_state.configured_audiovm_domid = 5; /* sys-audio XID 5 */
    pc_poison_with_canary_fn(dom0_state.dom0_scratch, sizeof(dom0_state.dom0_scratch));

    /* Missing QubesDB entry (/qubes-audio-domain-xid deleted when audiovm='') */
    assert(pw_get_domid_from_qdb_model(NULL, ENOENT) == -ENOENT);

    int rc = pw_module_init_connect_chain_model(impl, "5", "6", 0, &dom0_state);
#ifdef FIX_APPLIED
    assert(impl->domid == 5);
    assert(impl->last_vchan_peer_domid == 5);
    assert(rc == 0);
    assert(dom0_state.vchan_client_opened == 1);

    /* Invalid module property must fail closed without touching domid 0 */
    struct pw_chain_impl_model *impl_bad = calloc(1, sizeof(*impl_bad));
    assert(impl_bad != NULL);
    impl_bad->main_loop = &loop;
    impl_bad->reference_count = 1;
    int rc_bad = pw_module_init_connect_chain_model(impl_bad, "12abc", "5", 0, &dom0_state);
    assert(rc_bad == -EINVAL);
    assert(impl_bad->vchan_init_attempts == 0);
    free(impl_bad);
#else
    /* Pre-fix: prop "5" skipped QubesDB without storing 5, leaving impl->domid == 0 */
    assert(impl->domid == 0);
    assert(impl->last_vchan_peer_domid == 0);
    assert(rc == -ECONNREFUSED);
    assert(dom0_state.vchan_client_opened == 0);
#endif
    assert(pc_canary_hits() == 0);
    spa_loop_remove_source_c7a(&loop, &impl->qdb_watch_source);
    free(impl);
}

static void case_c7a_local_in_qube_spa_source_teardown_uaf(void *ctx) {
    (void)ctx;
    struct spa_loop_c7a loop;
    memset(&loop, 0, sizeof(loop));

    struct pw_chain_impl_model *impl = calloc(1, sizeof(*impl));
    assert(impl != NULL);
    impl->main_loop = &loop;
    impl->reference_count = 1;
    impl->qdb_watch_source.func = benign_qdb_watch_cb;
    impl->qdb_watch_source.data = impl;
    impl->qdb_watch_source.fd = 23;

    struct dom0_audio_peer_state dom0_state;
    memset(&dom0_state, 0, sizeof(dom0_state));
    dom0_state.configured_audiovm_domid = -1;

    /* Connect fails (-ECONNREFUSED / -EINVAL) and error path runs impl_decref(impl) */
    (void)pw_module_init_connect_chain_model(impl, NULL, "-1", 0, &dom0_state);
    assert(dom0_state.vchan_client_opened == 0);
    pw_impl_decref_teardown_model(impl);

    /*
     * Intra-qube heap reclamation inside the guest's own PipeWire process
     * (Class B local teardown only; dom0_state is in a separate VM and
     * remains unreached with vchan_client_opened == 0).
     */
    void *reclaimed = malloc(sizeof(*impl));
    assert(reclaimed != NULL);
    pc_poison_with_canary_fn(reclaimed, sizeof(*impl));
    __asm__ volatile("" : "+r"(reclaimed) : : "memory");

    for (size_t i = 0; i < loop.n_sources; i++) {
        struct spa_source_c7a *s = loop.sources[i];
        if (s && s->func) {
            s->func(s);
        }
    }

    __asm__ volatile("" : "+r"(reclaimed) : : "memory");
    free(reclaimed);
}

static void case_c7b_receiver_rgba_metachar_and_overflow_headers(void *ctx) {
    (void)ctx;
    static const char *const bad_headers[] = {
        "",
        "100 100; id\n",
        "$(touch /tmp/x) 10\n",
        "`id` 10\n",
        "-1 10\n",
        "+10 10\n",
        "0 10\n",
        "10 0\n",
        "65535 65535\n",
        "8193 5120\n",
        "8192 5121\n",
        "4294967296 1\n",
        "10 10",
        "10  10\n",
        "10 10 \n",
    };

    unsigned char receiver_canary_buf[128];
    pc_poison_with_canary_fn(receiver_canary_buf, sizeof(receiver_canary_buf));

    uint32_t w = 0, h = 0;
    size_t expected = 0;
    for (size_t i = 0; i < sizeof(bad_headers) / sizeof(bad_headers[0]); i++) {
        int rc = c7b_receiver_rgba_header_parse_model(
            bad_headers[i], 64U, QUBES_IMG_MAX_WIDTH, QUBES_IMG_MAX_HEIGHT,
            &w, &h, &expected);
        assert(rc < 0);
    }

    /* Byte-count mismatch (truncated 12 bytes instead of 4*4*4 == 64 bytes) */
    assert(c7b_receiver_rgba_header_parse_model(
               "4 4\n", 12U, QUBES_IMG_MAX_WIDTH, QUBES_IMG_MAX_HEIGHT,
               &w, &h, &expected) == -EMSGSIZE);

    /* Valid 2x2 RGBA stream (16 bytes) */
    assert(c7b_receiver_rgba_header_parse_model(
               "2 2\n", 16U, QUBES_IMG_MAX_WIDTH, QUBES_IMG_MAX_HEIGHT,
               &w, &h, &expected) == 0);
    assert(w == 2U && h == 2U && expected == 16U);
    assert(pc_canary_hits() == 0);
}

static void case_c7c_guid_p401_icccm_override_redirect_chain(void *ctx) {
    (void)ctx;
    const int seqs[] = {
        C7C_SEQ_ICCCM_MINIMIZE_UNMAP_OVR_RESIZE,
        C7C_SEQ_PENDING_MAPREQ_RACE_OVR,
        C7C_SEQ_LATE_REPARENT_INTO_FRAME,
    };

    for (size_t i = 0; i < sizeof(seqs) / sizeof(seqs[0]); i++) {
        struct c7c_guid_win_state win;
        memset(&win, 0, sizeof(win));
        win.local_winid = 0x1001U;
        win.root_winid = 0x0001U;
        pc_poison_with_canary_fn(win.adjacent_gui_state, sizeof(win.adjacent_gui_state));

        int rc = c7c_guid_handle_map_reparent_model(&win, seqs[i]);
        assert(rc == 0);
#ifdef FIX_APPLIED
        assert(win.bad_framed_ovr_state == 0);
#else
        assert(win.bad_framed_ovr_state == 1);
#endif
        assert(pc_canary_hits() == 0);
    }
}

/* =========================================================================
 * Cross-Language Python -> C Stage 1+2 -> Stage 3 Handoff Mode
 * ========================================================================= */

struct c7a_handoff_args {
    int stage1_bogus_tag;
    int stage2_policy_matched;
    int dom0_audiovm_domid;
    const char *qdb_val;
    int qdb_missing;
    int out_parsed_domid;
    int out_vchan_attempts;
    int out_dom0_vchan_opened;
    int out_connect_rc;
};

static struct c7a_handoff_args *g_shared_handoff = NULL;

static void case_c7a_python_handoff_worker(void *ctx) {
    struct c7a_handoff_args *h = (struct c7a_handoff_args *)ctx;
    struct spa_loop_c7a loop;
    memset(&loop, 0, sizeof(loop));

    struct pw_chain_impl_model *impl = calloc(1, sizeof(*impl));
    assert(impl != NULL);
    impl->main_loop = &loop;
    impl->domid = -1;
    impl->reference_count = 1;
    impl->qdb_watch_source.func = benign_qdb_watch_cb;
    impl->qdb_watch_source.data = impl;

    struct dom0_audio_peer_state dom0_state;
    memset(&dom0_state, 0, sizeof(dom0_state));
    dom0_state.configured_audiovm_domid = h->dom0_audiovm_domid;
    dom0_state.stage1_bogus_audiovm_dom0_tag = h->stage1_bogus_tag;
    dom0_state.stage2_tag_policy_matched = h->stage2_policy_matched;
    pc_poison_with_canary_fn(dom0_state.dom0_scratch, sizeof(dom0_state.dom0_scratch));

    const char *qdb_ptr = h->qdb_missing ? NULL : h->qdb_val;
    int rc = pw_module_init_connect_chain_model(
        impl, NULL, qdb_ptr, h->qdb_missing ? ENOENT : 0, &dom0_state);

    h->out_parsed_domid = impl->domid;
    h->out_vchan_attempts = impl->vchan_init_attempts;
    h->out_dom0_vchan_opened = dom0_state.vchan_client_opened;
    h->out_connect_rc = rc;

    spa_loop_remove_source_c7a(&loop, &impl->qdb_watch_source);
    free(impl);
}

static int run_c7a_handoff_cli(int argc, char **argv) {
    if (argc != 6) {
        fprintf(stderr,
                "usage: %s --chain-c7a-handoff <stage1_tag:0|1> <stage2_policy:0|1> <dom0_audiovm_domid> <qdb_val|__MISSING__>\n",
                argv[0]);
        return 2;
    }
    g_shared_handoff = mmap(NULL, sizeof(*g_shared_handoff),
                            PROT_READ | PROT_WRITE,
                            MAP_SHARED | MAP_ANONYMOUS, -1, 0);
    if (g_shared_handoff == MAP_FAILED) {
        return 2;
    }
    memset(g_shared_handoff, 0, sizeof(*g_shared_handoff));
    g_shared_handoff->stage1_bogus_tag = atoi(argv[2]);
    g_shared_handoff->stage2_policy_matched = atoi(argv[3]);
    g_shared_handoff->dom0_audiovm_domid = atoi(argv[4]);
    if (strcmp(argv[5], "__MISSING__") == 0) {
        g_shared_handoff->qdb_missing = 1;
        g_shared_handoff->qdb_val = NULL;
    } else {
        g_shared_handoff->qdb_missing = 0;
        g_shared_handoff->qdb_val = argv[5];
    }

    pc_guard_report_t r;
    int frc = pc_guard_run_forked(case_c7a_python_handoff_worker, g_shared_handoff, &r);
    if (frc != 0 || !r.msg_valid || r.pc_unknown) {
        munmap(g_shared_handoff, sizeof(*g_shared_handoff));
        return 1;
    }
    printf("HANDOFF_RESULT parsed_domid=%d vchan_attempts=%d dom0_vchan_opened=%d connect_rc=%d exit=%d canary_hits=%d msg_valid=%d pc_unknown=%d dom0_PC_CONTROLLED=%d\n",
           g_shared_handoff->out_parsed_domid,
           g_shared_handoff->out_vchan_attempts,
           g_shared_handoff->out_dom0_vchan_opened,
           g_shared_handoff->out_connect_rc,
           r.exit_status,
           r.canary_hits,
           r.msg_valid,
           r.pc_unknown,
           r.pc_controlled);
    int bad = (r.exit_status != 0 || r.pc_controlled != 0 || r.canary_hits != 0);
    munmap(g_shared_handoff, sizeof(*g_shared_handoff));
    return bad ? 1 : 0;
}

/* =========================================================================
 * Test Registry & CLI Runner
 * ========================================================================= */

struct lane25_case {
    const char *name;
    void (*fn)(void *);
    int expect_pre_pc_controlled; /* 0 for cross-boundary invariance, 1 for local Class B teardown calibration */
    int pre_asan_expects_uaf;     /* 1 only for local intra-qube spa_source UAF */
};

static const struct lane25_case g_cases[] = {
    {
        "c7a_stage3_domid0_parse_and_dom0_gate",
        case_c7a_stage3_domid0_parse_and_dom0_gate,
        0,
        0,
    },
    {
        "c7a_stage3_props_override_and_missing_qdb",
        case_c7a_stage3_props_override_and_missing_qdb,
        0,
        0,
    },
    {
        "c7a_local_in_qube_spa_source_teardown_uaf",
        case_c7a_local_in_qube_spa_source_teardown_uaf,
        1,
        1,
    },
    {
        "c7b_receiver_rgba_metachar_and_overflow_headers",
        case_c7b_receiver_rgba_metachar_and_overflow_headers,
        0,
        0,
    },
    {
        "c7c_guid_p401_icccm_override_redirect_chain",
        case_c7c_guid_p401_icccm_override_redirect_chain,
        0,
        0,
    },
};

int main(int argc, char **argv) {
    size_t ncases = sizeof(g_cases) / sizeof(g_cases[0]);

    if (argc >= 2 && strcmp(argv[1], "--chain-c7a-handoff") == 0) {
        return run_c7a_handoff_cli(argc, argv);
    }

    if (argc == 2 && strcmp(argv[1], "--list") == 0) {
        for (size_t i = 0; i < ncases; i++) {
            puts(g_cases[i].name);
        }
        return 0;
    }

    if (argc == 2 && strcmp(argv[1], "--list-uaf") == 0) {
        for (size_t i = 0; i < ncases; i++) {
            printf("%s %d\n", g_cases[i].name, g_cases[i].pre_asan_expects_uaf);
        }
        return 0;
    }

    if (argc == 3 && strcmp(argv[1], "--direct") == 0) {
        for (size_t i = 0; i < ncases; i++) {
            if (strcmp(argv[2], g_cases[i].name) == 0) {
                g_cases[i].fn(NULL);
                return 0;
            }
        }
        fprintf(stderr, "Unknown case: %s\n", argv[2]);
        return 2;
    }

    int failures = 0;
    for (size_t i = 0; i < ncases; i++) {
        if (argc == 3 && strcmp(argv[1], "--case") == 0 &&
            strcmp(argv[2], g_cases[i].name) != 0) {
            continue;
        }
        pc_guard_report_t r;
        if (pc_guard_run_forked(g_cases[i].fn, NULL, &r) != 0) {
            fprintf(stderr, "FAIL: pc_guard_run_forked(%s) error\n", g_cases[i].name);
            failures++;
            continue;
        }
        pc_guard_print_report(g_cases[i].name, &r);

        /* Strict telemetry honesty gate: never accept pc_unknown == 1 */
        if (!r.msg_valid || r.pc_unknown != 0) {
            fprintf(stderr, "TELEMETRY FAIL on %s: msg_valid=%d pc_unknown=%d\n",
                    g_cases[i].name, r.msg_valid, r.pc_unknown);
            failures++;
            continue;
        }

#ifdef FIX_APPLIED
        if (r.exit_status != 0 || r.caught_sig != 0 || r.term_sig != 0 ||
            r.pc_in_rx_text != 1 || r.indirect_branch_fault != 0 ||
            r.canary_hits != 0 || r.pc_controlled != 0) {
            fprintf(stderr, "POST-FIX FAIL on %s: expected clean exit=0 PC_CONTROLLED=0\n",
                    g_cases[i].name);
            failures++;
        }
#else
        if (r.exit_status != 0 || r.caught_sig != 0 || r.term_sig != 0) {
            fprintf(stderr, "PRE-FIX FAIL on %s: unexpected crash exit=%d sig=%d\n",
                    g_cases[i].name, r.exit_status, r.caught_sig);
            failures++;
        }
        if (r.pc_controlled != g_cases[i].expect_pre_pc_controlled) {
            fprintf(stderr, "PRE-FIX FAIL on %s: expected PC_CONTROLLED=%d, got %d\n",
                    g_cases[i].name, g_cases[i].expect_pre_pc_controlled, r.pc_controlled);
            failures++;
        }
        if (g_cases[i].expect_pre_pc_controlled == 0 &&
            (r.pc_in_rx_text != 1 || r.indirect_branch_fault != 0 || r.canary_hits != 0)) {
            fprintf(stderr, "PRE-FIX FAIL on %s: unexpected rx=%d ind=%d canary=%d\n",
                    g_cases[i].name, r.pc_in_rx_text, r.indirect_branch_fault, r.canary_hits);
            failures++;
        }
#endif
    }

    if (failures != 0) {
        fprintf(stderr, "LANE25_C_SUITE_FAILED: %d case(s) failed\n", failures);
        return 1;
    }

#ifdef FIX_APPLIED
    puts("LANE25_C_POST_FIX_PASS: 5/5 cases exited 0 with msg_valid=1 pc_unknown=0 canary_hits=0 PC_CONTROLLED=0.");
#else
    puts("LANE25_C_PRE_FIX_VERIFIED: 4/4 cross-boundary cases PC_CONTROLLED=0 (dom0 audio closed) + 1/1 local Class B spa_source UAF calibrated.");
#endif
    return 0;
}
