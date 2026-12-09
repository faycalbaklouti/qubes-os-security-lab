/*
 * Qubes OS 4.3.2 Cross-Boundary Program Counter (PC / RIP) Control Proof Suite
 * Lane 10: Upstream #11330 (11330a, 11330b, 11330c), 09-LOW, and 35-LOW
 *
 * Strictly non-weaponized defensive verification harness:
 *   - Zero shellcode, zero ROP chains, zero offensive payloads.
 *   - Uses ../../common/pc_guard.h hardware fault-site & canary-callback
 *     invariance observer.
 *   - Compiles cleanly under:
 *       1) Fedora 41/44 RPM production hardening flags:
 *          -O2 -g -Wall -Wextra -Werror -fstack-protector-strong -fcf-protection=full
 *       2) AddressSanitizer + UndefinedBehaviorSanitizer:
 *          -O2 -g -Wall -Wextra -Werror -fstack-protector-strong -fsanitize=address,undefined
 *     in both PRE-FIX (default) and POST-FIX (-DFIX_APPLIED) modes.
 */

#include "../../common/pc_guard.h"

#include <assert.h>
#include <dlfcn.h>
#include <limits.h>
#include <stdbool.h>

/* =========================================================================
 * 1. Upstream #11330a (Advisory 27-HIGH-LOCAL, Class B local CLI arg only)
 *    qubes-gui-daemon/gui-daemon/xside.c: parse_cmdline_prop()
 * ========================================================================= */

typedef unsigned long X11Atom;
#define X11_NONE      0UL
#define X11_XA_STRING 31UL
#define X11_XA_ATOM   4UL
#define X11_XA_CARD   6UL

struct extra_prop_model {
    char *raw_option;
    X11Atom prop;
    X11Atom type;
    int format;
    char *data;
    int nelements;
};

__attribute__((noinline))
static X11Atom mock_XInternAtom(const char *name) {
    asm volatile("" : "+r"(name) :: "memory");
    if (!name || name[0] == '\0') {
        return X11_NONE;
    }
    return 300UL + (unsigned char)name[0];
}

/*
 * Faithful extraction of parse_cmdline_prop() cardinal ("c") branch from
 * qubes-gui-daemon/gui-daemon/xside.c:4617-4694 (pre-fix vs 11330a post-fix).
 * Returns 0 on success, negative errno on clean validation rejection.
 */
__attribute__((noinline))
static int parse_cmdline_prop_model(struct extra_prop_model *ep) {
    char *name, *type, *value;

    if (!ep || !ep->raw_option) {
        return 0;
    }

    name = strtok(ep->raw_option, "=");
    type = strtok(NULL, ":");
    value = strtok(NULL, "");

    if (!name || !type || !value) {
        return -EINVAL;
    }

    ep->prop = mock_XInternAtom(name);
    if (ep->prop == X11_NONE) {
        return -ENOENT;
    }

    if (strcmp(type, "c") == 0) {
        char *value_tok;
        long *value_c;
        int nelements, i;

#ifdef FIX_APPLIED
        char *endptr;
        if (value[0] == '\0' || value[0] == ',') {
            free(ep->raw_option);
            ep->raw_option = NULL;
            return -EINVAL;
        }
        nelements = 1;
        for (i = 0; value[i] != '\0'; i++) {
            if (value[i] == ',') {
                if (value[i + 1] == ',' || value[i + 1] == '\0') {
                    free(ep->raw_option);
                    ep->raw_option = NULL;
                    return -EINVAL;
                }
                nelements++;
            }
        }
        value_c = malloc((size_t)nelements * sizeof(*value_c));
#else
        nelements = 1;
        for (i = 0; value[i] != '\0'; i++) {
            if (value[i] == ',') {
                nelements++;
            }
        }
        /* PRE-FIX BUG (LP64): allocates 4 bytes per element for 8-byte long* */
        size_t under_alloc = (size_t)nelements * 4U;
        asm volatile("" : "+r"(under_alloc) :: "memory");
        value_c = malloc(under_alloc);
#endif
        if (!value_c) {
            return -ENOMEM;
        }
        i = 0;
        while ((value_tok = strtok(value, ",")) != NULL) {
            errno = 0;
#ifdef FIX_APPLIED
            endptr = NULL;
            value_c[i] = (long)strtoul(value_tok, &endptr, 0);
            if (errno || endptr == value_tok || *endptr != '\0') {
                free(value_c);
                free(ep->raw_option);
                ep->raw_option = NULL;
                return -EINVAL;
            }
#else
            value_c[i] = (long)strtoul(value_tok, NULL, 0);
            if (errno) {
                free(value_c);
                return -ERANGE;
            }
#endif
            i++;
            value = NULL;
        }
        assert(i == nelements);
        ep->type = X11_XA_CARD;
        ep->format = 32;
        ep->data = (char *)value_c;
        ep->nelements = nelements;
    } else {
        return -ENOTSUP;
    }

    free(ep->raw_option);
    ep->raw_option = NULL;
    return 0;
}

static void case_11330a_empty_token(void *ctx) {
    (void)ctx;
    struct extra_prop_model ep;
    memset(&ep, 0, sizeof(ep));
    ep.raw_option = strdup("_TEST_CARD=c:1,,2");
    assert(ep.raw_option != NULL);
    int rc = parse_cmdline_prop_model(&ep);
#ifdef FIX_APPLIED
    assert(rc == -EINVAL);
#else
    (void)rc;
#endif
    free(ep.data);
}

static void case_11330a_lp64_cardinal(void *ctx) {
    (void)ctx;
    struct extra_prop_model ep;
    memset(&ep, 0, sizeof(ep));
    ep.raw_option = strdup("_TEST_CARD=c:111,222,333,444");
    assert(ep.raw_option != NULL);
    int rc = parse_cmdline_prop_model(&ep);
    assert(rc == 0);
    assert(ep.nelements == 4);
    const long *vals = (const long *)ep.data;
    assert(vals[0] == 111L && vals[3] == 444L);
    free(ep.data);
}

/* =========================================================================
 * 2. Upstream #11330b (Advisory 29-HIGH-OPTIN) & Advisory 09-LOW
 *    qubes-gui-agent-linux/gui-agent/vmside.c & txrx-vchan.c:
 *      - handle_clipboard_data() 32-bit len + 1 integer wraparound
 *      - handle_window_flags() Atom new_state_list[12] stack buffer overflow
 *        (Path A: 10 XA_ATOM items + 3 flags = 13 Atoms;
 *         Path B: intra-qube format-8 property nitems = 40 -> 280B heap OOB
 *                 read + 224B stack OOB write intercepted by stack canary)
 *      - process_xevent_selection_req() empty clipboard NULL dereference
 * ========================================================================= */

#define QUBES_MAX_CLIPBOARD_BUFFER_SIZE 65000U
#define QUBES_MAX_WM_STATE_ITEMS        64U
#define QUBES_CLIPBOARD_WIPE_TIME       60000UL

#define WINDOW_FLAG_FULLSCREEN        (1U << 0)
#define WINDOW_FLAG_DEMANDS_ATTENTION (1U << 1)
#define WINDOW_FLAG_MINIMIZE          (1U << 2)

struct msg_window_flags_model {
    uint32_t flags_set;
    uint32_t flags_unset;
};

struct gui_agent_model {
    unsigned char *clipboard_data;
    unsigned int clipboard_data_len;
    bool clipboard_is_image;
    bool clipboard_wipe;
    unsigned long time;
    unsigned long clipboard_last_access;
    X11Atom wm_state_fullscreen;
    X11Atom wm_state_demands_attention;
    X11Atom wm_state_hidden;
    /* Mocked X11 property backing store for XGetWindowProperty */
    bool window_registered;
    X11Atom mock_prop_type;
    int mock_prop_format;
    unsigned long mock_prop_nitems;
    size_t mock_prop_alloc_bytes;
    bool poison_adjacent_xlib_heap;
    /* Recorded XChangeProperty output */
    int changed_prop_count;
    X11Atom last_written_first;
    X11Atom last_written_last;
    /* Mocked vchan payload for MSG_WINDOW_FLAGS */
    struct msg_window_flags_model pending_flags;
};

__attribute__((noinline))
static int mock_vchan_read_data(char *buf, int size, const void *src, size_t src_avail) {
    asm volatile("" : "+r"(buf), "+r"(size) :: "memory");
#ifdef FIX_APPLIED
    if (size < 0) {
        return -EINVAL;
    }
#endif
    int written = 0;
    while (written < size) {
        size_t rem = (size_t)(size - written);
        if (src && rem <= src_avail) {
            memcpy(buf + written, (const char *)src + written, rem);
        } else {
            memset(buf + written, 'A', rem);
        }
        written += (int)rem;
    }
    return size;
}

__attribute__((noinline))
static int handle_clipboard_data_model(struct gui_agent_model *g, unsigned int len) {
    asm volatile("" : "+r"(len) :: "memory");
#ifdef FIX_APPLIED
    if (len > QUBES_MAX_CLIPBOARD_BUFFER_SIZE + 1U) {
        return -EINVAL;
    }
    if (g->clipboard_data) {
        free(g->clipboard_data);
    }
    g->clipboard_data = malloc((size_t)len + 1U);
#else
    if (g->clipboard_data) {
        free(g->clipboard_data);
    }
    /* PRE-FIX BUG: 32-bit unsigned wraparound (0xFFFFFFFFU + 1U == 0U) */
    unsigned int wrapped = len + 1U;
    asm volatile("" : "+r"(wrapped) :: "memory");
    g->clipboard_data = malloc(wrapped);
#endif
    if (!g->clipboard_data) {
        return -ENOMEM;
    }
    g->clipboard_data_len = len;
    g->clipboard_is_image = false;
#ifdef FIX_APPLIED
    if (mock_vchan_read_data((char *)g->clipboard_data, (int)len, NULL, 0) < 0) {
        free(g->clipboard_data);
        g->clipboard_data = NULL;
        return -EINVAL;
    }
#else
    /* Upstream vmside.c:2641 ignores read_data() return value! */
    (void)mock_vchan_read_data((char *)g->clipboard_data, (int)len, NULL, 0);
#endif
    /* PRE-FIX: writes NUL byte at ptr + 0xFFFFFFFFUL (+4 GiB unmapped page) */
    g->clipboard_data[len] = 0;
    g->clipboard_last_access = g->time;
    return 0;
}

static inline uint32_t flags_from_atom_model(const struct gui_agent_model *g, X11Atom a) {
    if (a == g->wm_state_fullscreen)
        return WINDOW_FLAG_FULLSCREEN;
    else if (a == g->wm_state_demands_attention)
        return WINDOW_FLAG_DEMANDS_ATTENTION;
    else if (a == g->wm_state_hidden)
        return WINDOW_FLAG_MINIMIZE;
    return 0;
}

#ifdef FIX_APPLIED
static bool is_atom_property_model(X11Atom act_type, int act_fmt) {
    return act_type == X11_XA_ATOM && act_fmt == 32;
}
#endif

/*
 * Models Xlib XGetWindowProperty(..., long_offset=0, long_length=..., XA_ATOM, ...):
 *   - For format 32 on LP64, Xlib allocates nitems * sizeof(long) + 1 bytes.
 *   - For format 8, Xlib allocates nitems * 1 + 1 bytes (e.g. 41 bytes for
 *     long_length=10 -> 40 bytes) while returning nitems = 40!
 *   - When poison_adjacent_xlib_heap is set (without ASan), we place the 41-byte
 *     property inside a heap container whose trailing neighbour bytes are
 *     poisoned with &pc_canary_observer so pre-fix OOB heap reads copy
 *     &pc_canary_observer directly toward the stack frame, giving
 *     -fstack-protector-strong the toughest possible adversarial test.
 *     Under ASan, we allocate exact 41-byte malloc(41) so ASan catches the
 *     exact 280-byte heap OOB read!
 */
__attribute__((noinline))
static int mock_XGetWindowProperty(struct gui_agent_model *g,
                                   unsigned long max_longs,
                                   X11Atom *act_type,
                                   int *act_fmt,
                                   unsigned long *nitems,
                                   unsigned char **prop_return) {
    asm volatile("" : "+r"(g), "+r"(max_longs) :: "memory");
    *act_type = g->mock_prop_type;
    *act_fmt = g->mock_prop_format;

    unsigned long items = g->mock_prop_nitems;
    if (g->mock_prop_format == 32 && items > max_longs) {
        items = max_longs;
    } else if (g->mock_prop_format == 8 && items > max_longs * 4UL) {
        items = max_longs * 4UL;
    }
    *nitems = items;

#if defined(__SANITIZE_ADDRESS__)
    unsigned char *buf = calloc(1, g->mock_prop_alloc_bytes);
    if (!buf) {
        return -1;
    }
#else
    size_t alloc_sz = g->poison_adjacent_xlib_heap
                          ? (items * sizeof(X11Atom) + 64U)
                          : g->mock_prop_alloc_bytes;
    unsigned char *buf = calloc(1, alloc_sz);
    if (!buf) {
        return -1;
    }
    if (g->poison_adjacent_xlib_heap && alloc_sz > g->mock_prop_alloc_bytes) {
        pc_poison_with_canary_fn(buf + g->mock_prop_alloc_bytes,
                                 alloc_sz - g->mock_prop_alloc_bytes);
    }
#endif

    if (g->mock_prop_format == 32) {
        X11Atom *alist = (X11Atom *)buf;
        for (unsigned long k = 0; k < items; k++) {
            /* Non-Qubes _NET_WM_STATE atoms returned by XInternAtom (301..300+k) */
            alist[k] = 301UL + k;
        }
    } else {
        memset(buf, 'X', g->mock_prop_alloc_bytes > 0 ? g->mock_prop_alloc_bytes - 1U : 0U);
    }

    *prop_return = buf;
    return 0; /* Success */
}

__attribute__((noinline))
static void mock_XChangeProperty(struct gui_agent_model *g,
                                 const X11Atom *list,
                                 int count) {
    asm volatile("" : "+r"(g), "+r"(list), "+r"(count) :: "memory");
    g->changed_prop_count = count;
    if (count > 0) {
        g->last_written_first = list[0];
        g->last_written_last = list[count - 1];
    }
}

/*
 * Faithful extraction of handle_window_flags() from
 * qubes-gui-agent-linux/gui-agent/vmside.c:2679-2729 (pre-fix vs 11330b post-fix).
 */
__attribute__((noinline))
static void handle_window_flags_model(struct gui_agent_model *g) {
    int ret, j, changed;
    unsigned i;
    X11Atom *state_list = NULL;
#ifdef FIX_APPLIED
    X11Atom new_state_list[QUBES_MAX_WM_STATE_ITEMS + 3U];
#else
    X11Atom new_state_list[12];
#endif
    X11Atom act_type = 0;
    int act_fmt = 0;
    uint32_t tmp_flag;
    unsigned long nitems = 0;
    struct msg_window_flags_model msg_flags;

    mock_vchan_read_data((char *)&msg_flags, (int)sizeof(msg_flags),
                         &g->pending_flags, sizeof(g->pending_flags));

#ifdef FIX_APPLIED
    if (!g->window_registered) {
        return;
    }
    ret = mock_XGetWindowProperty(g, QUBES_MAX_WM_STATE_ITEMS,
                                  &act_type, &act_fmt, &nitems,
                                  (unsigned char **)&state_list);
    if (ret != 0) {
        return;
    }
    if (!is_atom_property_model(act_type, act_fmt)) {
        nitems = 0;
    } else if (nitems > QUBES_MAX_WM_STATE_ITEMS) {
        nitems = QUBES_MAX_WM_STATE_ITEMS;
    }
#else
    ret = mock_XGetWindowProperty(g, 10UL,
                                  &act_type, &act_fmt, &nitems,
                                  (unsigned char **)&state_list);
    if (ret != 0) {
        return;
    }
#endif

    j = 0;
    changed = 0;
    for (i = 0; i < nitems; i++) {
        tmp_flag = flags_from_atom_model(g, state_list[i]);
        if (tmp_flag && (tmp_flag & msg_flags.flags_set)) {
            msg_flags.flags_set &= ~tmp_flag;
        } else if (tmp_flag && (tmp_flag & msg_flags.flags_unset)) {
            changed = 1;
            continue;
        }
        new_state_list[j++] = state_list[i];
    }
    if (state_list) {
        free(state_list);
    }

    if (msg_flags.flags_set & WINDOW_FLAG_FULLSCREEN)
        new_state_list[j++] = g->wm_state_fullscreen;
    if (msg_flags.flags_set & WINDOW_FLAG_DEMANDS_ATTENTION)
        new_state_list[j++] = g->wm_state_demands_attention;
    if (msg_flags.flags_set & WINDOW_FLAG_MINIMIZE)
        new_state_list[j++] = g->wm_state_hidden;

    if (msg_flags.flags_set)
        changed = 1;
    if (!changed)
        return;

    mock_XChangeProperty(g, new_state_list, j);
}

/*
 * Faithful extraction of process_xevent_selection_req() empty-clipboard path
 * from qubes-gui-agent-linux/gui-agent/vmside.c:1502-1510 (09-LOW).
 */
__attribute__((noinline))
static void process_xevent_selection_req_model(struct gui_agent_model *g, unsigned long req_time) {
    asm volatile("" : "+r"(g), "+r"(req_time) :: "memory");
    g->time = req_time;
    if (g->clipboard_wipe &&
        g->time > g->clipboard_last_access + QUBES_CLIPBOARD_WIPE_TIME) {
#ifdef FIX_APPLIED
        if (g->clipboard_data != NULL) {
            g->clipboard_data[0] = '\x00';
            g->clipboard_data_len = 1;
        } else {
            g->clipboard_data_len = 0;
        }
        g->clipboard_is_image = false;
#else
        /* PRE-FIX BUG: NULL dereference when requested before first paste */
        g->clipboard_data[0] = '\x00';
        g->clipboard_data_len = 1;
        g->clipboard_is_image = false;
#endif
    }
}

static void init_gui_agent_defaults(struct gui_agent_model *g) {
    memset(g, 0, sizeof(*g));
    g->window_registered = true;
    g->wm_state_fullscreen = 401UL;
    g->wm_state_demands_attention = 402UL;
    g->wm_state_hidden = 403UL;
}

static void case_11330b_clipboard_len_wrap(void *ctx) {
    (void)ctx;
    struct gui_agent_model g;
    init_gui_agent_defaults(&g);
    volatile unsigned int untrusted_len = 0xFFFFFFFFU;
    int rc = handle_clipboard_data_model(&g, untrusted_len);
#ifdef FIX_APPLIED
    assert(rc == -EINVAL);
    assert(g.clipboard_data == NULL);
#else
    (void)rc;
#endif
    free(g.clipboard_data);
}

static void case_11330b_window_flags_13_atoms(void *ctx) {
    (void)ctx;
    struct gui_agent_model g;
    init_gui_agent_defaults(&g);
    g.mock_prop_type = X11_XA_ATOM;
    g.mock_prop_format = 32;
    g.mock_prop_nitems = 10UL;
    g.mock_prop_alloc_bytes = 10UL * sizeof(X11Atom) + 1U;
    g.pending_flags.flags_set =
        WINDOW_FLAG_FULLSCREEN | WINDOW_FLAG_DEMANDS_ATTENTION | WINDOW_FLAG_MINIMIZE;
    g.pending_flags.flags_unset = 0;

    handle_window_flags_model(&g);
#ifdef FIX_APPLIED
    assert(g.changed_prop_count == 13);
    assert(g.last_written_first == 301UL);
    assert(g.last_written_last == g.wm_state_hidden);
#endif
}

static void case_09_low_window_flags_fmt8_40(void *ctx) {
    (void)ctx;
    struct gui_agent_model g;
    init_gui_agent_defaults(&g);
    g.mock_prop_type = X11_XA_STRING;
    g.mock_prop_format = 8;
    g.mock_prop_nitems = 40UL;
    g.mock_prop_alloc_bytes = 41U; /* Xmalloc(40 + 1) for format-8 10-long read */
    g.poison_adjacent_xlib_heap = true;
    g.pending_flags.flags_set = WINDOW_FLAG_DEMANDS_ATTENTION;
    g.pending_flags.flags_unset = 0;

    handle_window_flags_model(&g);
#ifdef FIX_APPLIED
    /* Invalid format-8 _NET_WM_STATE is ignored (nitems clamped to 0), only the 1 new atom is written */
    assert(g.changed_prop_count == 1);
    assert(g.last_written_first == g.wm_state_demands_attention);
#endif
}

static void case_09_low_empty_clipboard_null(void *ctx) {
    (void)ctx;
    struct gui_agent_model g;
    init_gui_agent_defaults(&g);
    g.clipboard_wipe = true;
    g.clipboard_data = NULL; /* before first paste */
    g.clipboard_last_access = 0;
    process_xevent_selection_req_model(&g, QUBES_CLIPBOARD_WIPE_TIME + 500UL);
#ifdef FIX_APPLIED
    assert(g.clipboard_data == NULL);
    assert(g.clipboard_data_len == 0);
#endif
}

/* =========================================================================
 * 3. Upstream #11330c (Advisory 31-MEDIUM)
 *    qubes-gui-daemon/pulse/pacat-simple-vchan.c:
 *      - vchan_rec_callback() QUBES_PA_SINK_CORK_CMD with NULL u->play_stream
 *        calling real libpulse pa_stream_is_corked(NULL) -> pa_assert(s) SIGABRT
 *      - quit: -> goto main; reconnect stale pa_io_event double io_free()
 * ========================================================================= */

#define QUBES_PA_SINK_CORK_CMD 0x00020000U

typedef struct pa_stream_opaque pa_stream_opaque_t;
typedef int (*pa_stream_is_corked_fn)(const pa_stream_opaque_t *s);

__attribute__((noinline))
static int call_pa_stream_is_corked(const pa_stream_opaque_t *s) {
    void *h = dlopen("libpulse.so.0", RTLD_NOW | RTLD_LOCAL);
    if (h) {
        pa_stream_is_corked_fn fn = NULL;
        void *sym = dlsym(h, "pa_stream_is_corked");
        memcpy(&fn, &sym, sizeof(fn));
        if (fn) {
            return fn(s);
        }
    }
    /* Exact fallback matching PulseAudio src/pulse/stream.c pa_assert(s) */
    if (!s) {
        abort();
    }
    return 0;
}

struct pacat_io_event_model {
    int dead;
    int fd;
};

struct pacat_mainloop_api_model {
    void (*io_free)(struct pacat_io_event_model *e);
};

__attribute__((noinline))
static void mock_pa_glib_io_free(struct pacat_io_event_model *e) {
    /*
     * Matches libpulse-mainloop-glib.so.0 io_free (0x1740):
     *   g_assert(e); g_assert(!e->dead); e->dead = 1;
     * Plus actual heap free so ASan catches stale-pointer reuse immediately.
     */
    if (!e || e->dead != 0) {
        abort();
    }
    e->dead = 1;
    free(e);
}

struct pacat_userdata_model {
    pa_stream_opaque_t *play_stream;
    bool play_corked;
    bool pending_play_cork;
    struct pacat_mainloop_api_model *mainloop_api;
    struct pacat_io_event_model *control_socket_event;
    struct pacat_io_event_model *play_stdio_event;
};

__attribute__((noinline))
static void pacat_handle_cork_cmd_model(struct pacat_userdata_model *u) {
    asm volatile("" : "+r"(u) :: "memory");
#ifdef FIX_APPLIED
    if (!u->play_stream || call_pa_stream_is_corked(u->play_stream)) {
        u->play_corked = true;
        return;
    }
#else
    /* PRE-FIX BUG: calls pa_stream_is_corked(NULL) when play_stream is NULL */
    if (call_pa_stream_is_corked(u->play_stream)) {
        u->play_corked = true;
        return;
    }
#endif
    u->pending_play_cork = true;
}

__attribute__((noinline))
static void pacat_control_cleanup_and_reconnect_model(struct pacat_userdata_model *u) {
    /* Session 1 quit: */
    if (u->control_socket_event) {
        u->mainloop_api->io_free(u->control_socket_event);
#ifdef FIX_APPLIED
        u->control_socket_event = NULL;
#endif
    }
    if (u->play_stdio_event) {
        u->mainloop_api->io_free(u->play_stdio_event);
#ifdef FIX_APPLIED
        u->play_stdio_event = NULL;
#endif
    }

    /* Session 2 (goto main;) fails before setup_control() and jumps to quit: */
    if (u->control_socket_event) {
        u->mainloop_api->io_free(u->control_socket_event);
#ifdef FIX_APPLIED
        u->control_socket_event = NULL;
#endif
    }
}

static void case_11330c_pacat_null_stream_cork(void *ctx) {
    (void)ctx;
    struct pacat_userdata_model u;
    memset(&u, 0, sizeof(u));
    u.play_stream = NULL;
    pacat_handle_cork_cmd_model(&u);
#ifdef FIX_APPLIED
    assert(u.play_corked == true);
#endif
}

static void case_11330c_pacat_reconnect_double_io_free(void *ctx) {
    (void)ctx;
    struct pacat_mainloop_api_model api = { .io_free = mock_pa_glib_io_free };
    struct pacat_userdata_model u;
    memset(&u, 0, sizeof(u));
    u.mainloop_api = &api;
    u.control_socket_event = calloc(1, sizeof(*u.control_socket_event));
    u.play_stdio_event = calloc(1, sizeof(*u.play_stdio_event));
    assert(u.control_socket_event && u.play_stdio_event);

    pacat_control_cleanup_and_reconnect_model(&u);
#ifdef FIX_APPLIED
    assert(u.control_socket_event == NULL);
    assert(u.play_stdio_event == NULL);
#endif
}

/* =========================================================================
 * 4. Advisory 35-LOW: pipewire-qubes (qubes-pw-module.c)
 *      - PW-01: parse_number() / get_domid_from_props() / get_domid_from_qdb()
 *        & pipewire__module_init() domid=0 (dom0) fallback on invalid strings
 *        or explicit org.qubes-os.audio-domain-xid property
 *      - PW-02: impl_decref() unload UAF on embedded struct spa_source
 *        qdb_watch_source (which stores callback pointer spa_source_func_t func
 *        alongside spa_hook callback vtables in struct impl), tested honestly
 *        with pc_canary_observer!
 * ========================================================================= */

__attribute__((noinline))
static int pw_parse_number_model(const char *const str, size_t max_value, size_t *res) {
    char *endptr = (char *)(uintptr_t)1;
    errno = 0;
    *res = 0;
#ifdef FIX_APPLIED
    if (str[0] < '0' || str[0] > '9') {
        return -EINVAL;
    }
#endif
    unsigned long long value = strtoull(str, &endptr, 0);
    if (errno) {
        return -errno;
    } else if (*endptr) {
        return -EINVAL;
    } else if (value > max_value) {
        return -ERANGE;
    }
    *res = (size_t)value;
    return 0;
}

__attribute__((noinline))
static int pw_get_domid_from_str_model(const char *entry, bool is_prop) {
    size_t domid = 0;
    int res;
    if (entry == NULL) {
#ifdef FIX_APPLIED
        (void)is_prop;
        return -ENOENT;
#else
        return is_prop ? -EINVAL : -ENOENT;
#endif
    }
    res = pw_parse_number_model(entry, (size_t)(INT_MAX / 2), &domid);
    if (res != 0) {
#ifdef FIX_APPLIED
        (void)is_prop;
        return res;
#else
        /* PRE-FIX BUG: returns -errno, which is 0 for "", "-1", "12abc", "none"! */
        return -errno;
#endif
    }
    return (int)domid;
}

/*
 * Exact PipeWire SPA layout (<spa/support/loop.h> & <spa/utils/hook.h>):
 *   - struct spa_hook carries struct spa_callbacks { const void *funcs; void *data; }
 *   - struct spa_source carries spa_source_func_t func (direct function pointer!)
 * Both are embedded inside heap-allocated struct impl in qubes-pw-module.c.
 */
struct spa_loop_minimal;
struct spa_source_minimal;
typedef void (*spa_source_func_minimal_t)(struct spa_source_minimal *source);

struct spa_source_minimal {
    struct spa_loop_minimal *loop;
    spa_source_func_minimal_t func;
    void *data;
    int fd;
    uint32_t mask;
    uint32_t rmask;
    void *priv;
};

struct spa_hook_callbacks_minimal {
    const void *funcs;
    void *data;
};

struct spa_hook_minimal {
    struct spa_hook_minimal *next;
    struct spa_hook_minimal *prev;
    struct spa_hook_callbacks_minimal cb;
    void (*removed)(struct spa_hook_minimal *hook);
    void *priv;
};

struct spa_loop_minimal {
    struct spa_source_minimal *registered_sources[8];
    size_t n_sources;
    struct spa_hook_minimal *active_hooks[8];
    size_t n_hooks;
};

static int spa_loop_add_source_minimal(struct spa_loop_minimal *loop,
                                       struct spa_source_minimal *src) {
    if (loop->n_sources >= 8) {
        return -ENOSPC;
    }
    loop->registered_sources[loop->n_sources++] = src;
    return 0;
}

#ifdef FIX_APPLIED
static void spa_loop_remove_source_minimal(struct spa_loop_minimal *loop,
                                           struct spa_source_minimal *src) {
    for (size_t i = 0; i < loop->n_sources; i++) {
        if (loop->registered_sources[i] == src) {
            loop->registered_sources[i] = loop->registered_sources[loop->n_sources - 1];
            loop->registered_sources[loop->n_sources - 1] = NULL;
            loop->n_sources--;
            return;
        }
    }
}
#endif

static void spa_hook_add_minimal(struct spa_loop_minimal *loop,
                                 struct spa_hook_minimal *h,
                                 const void *funcs,
                                 void *data) {
    memset(h, 0, sizeof(*h));
    h->cb.funcs = funcs;
    h->cb.data = data;
    if (loop->n_hooks < 8) {
        loop->active_hooks[loop->n_hooks++] = h;
    }
}

static void spa_hook_remove_minimal(struct spa_loop_minimal *loop,
                                    struct spa_hook_minimal *h) {
    for (size_t i = 0; i < loop->n_hooks; i++) {
        if (loop->active_hooks[i] == h) {
            loop->active_hooks[i] = loop->active_hooks[loop->n_hooks - 1];
            loop->active_hooks[loop->n_hooks - 1] = NULL;
            loop->n_hooks--;
            return;
        }
    }
}

struct pw_core_events_minimal {
    uint32_t version;
    void (*error)(void *data, uint32_t id, int seq, int res, const char *msg);
};

struct pw_qubes_impl_model {
    struct spa_loop_minimal *main_loop;
    struct spa_hook_minimal module_listener;
    struct spa_hook_minimal core_proxy_listener;
    struct spa_hook_minimal core_listener;
    int qdb_open;
    struct spa_source_minimal qdb_watch_source;
    int domid;
    atomic_uint_fast64_t reference_count;
};

static void benign_qdb_cb(struct spa_source_minimal *source) {
    struct pw_qubes_impl_model *impl = (struct pw_qubes_impl_model *)source->data;
    impl->domid = 7;
}

static void benign_core_err(void *data, uint32_t id, int seq, int res, const char *msg) {
    (void)data;
    (void)id;
    (void)seq;
    (void)res;
    (void)msg;
}

static const struct pw_core_events_minimal g_core_events = {
    .version = 0,
    .error = benign_core_err,
};

/*
 * Faithful extraction of impl_decref() from pipewire/qubes-pw-module.c:764-793
 * (pre-fix vs qubes-gui-agent-linux-pipewire Patch 6/9 post-fix).
 */
__attribute__((noinline))
static void pw_impl_decref_model(struct pw_qubes_impl_model *impl) {
    uint_fast64_t old_ref = atomic_fetch_sub(&impl->reference_count, 1);
    assert(old_ref >= 1);
    if (old_ref > 1) {
        return;
    }
#ifdef FIX_APPLIED
    if (impl->qdb_watch_source.loop != NULL) {
        spa_loop_remove_source_minimal(impl->qdb_watch_source.loop, &impl->qdb_watch_source);
    }
    if (impl->qdb_open) {
        impl->qdb_open = 0;
    }
#endif
    /* Both pre-fix and post-fix remove spa_hook listeners before free(impl) */
    spa_hook_remove_minimal(impl->main_loop, &impl->module_listener);
    spa_hook_remove_minimal(impl->main_loop, &impl->core_proxy_listener);
    spa_hook_remove_minimal(impl->main_loop, &impl->core_listener);
    free(impl);
}

static void case_35_low_pw_domid_parse(void *ctx) {
    (void)ctx;
    static const char *const bad_inputs[] = { "", "-1", "12abc", "none", " 5", "+5" };
#ifdef FIX_APPLIED
    assert(pw_get_domid_from_str_model(NULL, true) == -ENOENT);
    assert(pw_get_domid_from_str_model(NULL, false) == -ENOENT);
    for (size_t i = 0; i < sizeof(bad_inputs) / sizeof(bad_inputs[0]); i++) {
        int r = pw_get_domid_from_str_model(bad_inputs[i], false);
        assert(r < 0);
    }
    assert(pw_get_domid_from_str_model("5", true) == 5);
    assert(pw_get_domid_from_str_model("0", false) == 0);
#else
    /* PRE-FIX: "", "-1", "12abc", "none" erroneously return 0 (dom0)! */
    int r_empty = pw_get_domid_from_str_model(bad_inputs[0], false);
    int r_neg   = pw_get_domid_from_str_model(bad_inputs[1], false);
    int r_junk  = pw_get_domid_from_str_model(bad_inputs[2], false);
    assert(r_empty == 0 && r_neg == 0 && r_junk == 0);
#endif
}

static void case_35_low_pw_unload_qdb_source_uaf(void *ctx) {
    (void)ctx;
    struct spa_loop_minimal loop;
    memset(&loop, 0, sizeof(loop));

    struct pw_qubes_impl_model *impl = calloc(1, sizeof(*impl));
    assert(impl != NULL);
    impl->main_loop = &loop;
    impl->reference_count = 1;
    impl->qdb_open = 1;

    spa_hook_add_minimal(&loop, &impl->module_listener, &g_core_events, impl);
    spa_hook_add_minimal(&loop, &impl->core_proxy_listener, &g_core_events, impl);
    spa_hook_add_minimal(&loop, &impl->core_listener, &g_core_events, impl);

    impl->qdb_watch_source.loop = &loop;
    impl->qdb_watch_source.func = benign_qdb_cb;
    impl->qdb_watch_source.data = impl;
    impl->qdb_watch_source.fd = 42;
    assert(spa_loop_add_source_minimal(&loop, &impl->qdb_watch_source) == 0);

    /* Module unload (or connect_stream init failure) calls impl_decref(impl) */
    pw_impl_decref_model(impl);

    /*
     * Natural heap reclamation after free(impl): allocate a same-sized object
     * and poison its payload with &pc_canary_observer.
     *   - PRE-FIX: loop still holds dangling &impl->qdb_watch_source; under ASan
     *     dispatch triggers heap-use-after-free; without ASan tcache reuses the
     *     freed chunk and source->func(source) invokes pc_canary_observer
     *     (canary_hits == 1, PC_CONTROLLED == 1 locally in Class B/C teardown!).
     *   - POST-FIX (-DFIX_APPLIED): spa_loop_remove_source ran before free(impl),
     *     so loop.n_sources == 0 and canary_hits == 0, PC_CONTROLLED == 0!
     */
    void *reclaimed = malloc(sizeof(*impl));
    assert(reclaimed != NULL);
    pc_poison_with_canary_fn(reclaimed, sizeof(*impl));

    for (size_t i = 0; i < loop.n_sources; i++) {
        struct spa_source_minimal *s = loop.registered_sources[i];
        if (s && s->func) {
            s->func(s);
        }
    }

    free(reclaimed);
}

/* =========================================================================
 * 5. Advisory 35-LOW: qubes-notification-proxy (QNP-04 Rust todo!() panic)
 *    Safe Rust deterministic unwind/abort model (zero memory corruption,
 *    Class A1, PC_CONTROLLED == 0 pre & post; full rustc binary also tested
 *    by run_test.py).
 * ========================================================================= */

static bool qnp_is_valid_category_model(const char *cat) {
    if (!cat || cat[0] < 'a' || cat[0] > 'z') {
        return false;
    }
    size_t len = strlen(cat);
    if (cat[len - 1] == '.') {
        return false;
    }
    for (size_t i = 1; i < len; i++) {
        char c = cat[i];
#ifdef FIX_APPLIED
        if (!((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '.' || c == '-')) {
            return false;
        }
#else
        if (!((c >= 'a' && c <= 'z') || c == '.')) {
            return false;
        }
#endif
    }
    return true;
}

static void case_35_low_qnp_todo_panic_model(void *ctx) {
    (void)ctx;
    const char *vendor_cat = "x-gnome.music";
    bool accepted = qnp_is_valid_category_model(vendor_cat);
#ifdef FIX_APPLIED
    /* Post-fix: dom0 accepts vendor category 'x-gnome.music'; even if
     * ReplyMessage::UnknownError arrives, client returns clean D-Bus error */
    assert(accepted == true);
#else
    /* Pre-fix: dom0 rejects 'x-gnome.music' with ReplyMessage::UnknownError,
     * and client hits safe Rust todo!() -> deterministic unwind/exit (Class A1) */
    assert(accepted == false);
    abort();
#endif
}

/* =========================================================================
 * Test Registry & Runner
 * ========================================================================= */

struct lane10_case {
    const char *name;
    void (*fn)(void *);
    int expect_pre_sig;           /* expected signal in non-ASan pre-fix (0 if none, -1 if any clean/abort) */
    int expect_pre_pc_controlled; /* 0 for PC-invariant, 1 for honest local callback UAF calibration */
};

static const struct lane10_case g_cases[] = {
    { "11330a_empty_token",                    case_11330a_empty_token,                    SIGABRT, 0 },
    { "11330a_lp64_cardinal",                  case_11330a_lp64_cardinal,                  -1,      0 },
    { "11330b_clipboard_len_wrap",             case_11330b_clipboard_len_wrap,             SIGSEGV, 0 },
    { "11330b_window_flags_13_atoms",          case_11330b_window_flags_13_atoms,          -1,      0 },
    { "09_low_window_flags_fmt8_40",           case_09_low_window_flags_fmt8_40,           SIGABRT, 0 },
    { "09_low_empty_clipboard_null",           case_09_low_empty_clipboard_null,           SIGSEGV, 0 },
    { "11330c_pacat_null_stream_cork",         case_11330c_pacat_null_stream_cork,         SIGABRT, 0 },
    { "11330c_pacat_reconnect_double_io_free", case_11330c_pacat_reconnect_double_io_free, SIGABRT, 0 },
    { "35_low_pw_domid_parse",                 case_35_low_pw_domid_parse,                 0,       0 },
    { "35_low_pw_unload_qdb_source_uaf",       case_35_low_pw_unload_qdb_source_uaf,       0,       1 },
    { "35_low_qnp_todo_panic_model",           case_35_low_qnp_todo_panic_model,           SIGABRT, 0 },
};

int main(int argc, char **argv) {
    size_t ncases = sizeof(g_cases) / sizeof(g_cases[0]);

    if (argc == 2 && strcmp(argv[1], "--list") == 0) {
        for (size_t i = 0; i < ncases; i++) {
            puts(g_cases[i].name);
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

#ifdef FIX_APPLIED
        if (r.exit_status != 0 || r.caught_sig != 0 || r.term_sig != 0 ||
            r.pc_in_rx_text != 1 || r.indirect_branch_fault != 0 ||
            r.canary_hits != 0 || r.pc_controlled != 0) {
            fprintf(stderr, "POST-FIX FAIL on %s: expected clean exit=0 PC_CONTROLLED=0\n",
                    g_cases[i].name);
            failures++;
        }
#else
        int sig = r.caught_sig ? r.caught_sig : r.term_sig;
        if (g_cases[i].expect_pre_sig >= 0 && sig != g_cases[i].expect_pre_sig) {
            fprintf(stderr, "PRE-FIX FAIL on %s: expected sig=%d, got sig=%d\n",
                    g_cases[i].name, g_cases[i].expect_pre_sig, sig);
            failures++;
        }
        if (r.pc_controlled != g_cases[i].expect_pre_pc_controlled) {
            fprintf(stderr, "PRE-FIX FAIL on %s: expected PC_CONTROLLED=%d, got %d\n",
                    g_cases[i].name, g_cases[i].expect_pre_pc_controlled, r.pc_controlled);
            failures++;
        }
        if (g_cases[i].expect_pre_pc_controlled == 0 &&
            (r.pc_in_rx_text != 1 || r.indirect_branch_fault != 0)) {
            fprintf(stderr, "PRE-FIX FAIL on %s: unexpected rx_text=%d ind_br=%d\n",
                    g_cases[i].name, r.pc_in_rx_text, r.indirect_branch_fault);
            failures++;
        }
#endif
    }

    if (failures != 0) {
        fprintf(stderr, "SUITE_FAILED: %d case(s) failed\n", failures);
        return 1;
    }

#ifdef FIX_APPLIED
    puts("POST_FIX_PASS: all 11 cases exited cleanly with PC_CONTROLLED=0 and canary_hits=0.");
#else
    puts("PRE_FIX_VERIFIED: all 11 pre-fix fault/mitigation/canary behaviors matched exact expectations.");
#endif
    return 0;
}
