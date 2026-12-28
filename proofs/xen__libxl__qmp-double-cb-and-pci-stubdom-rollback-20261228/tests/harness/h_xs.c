#include "h_internal.h"

#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define H_XS_MAX_NODES   512
#define H_XS_MAX_WATCHES 64
#define H_XS_MAX_EVENTS  256
#define H_XS_PATH_MAX    256

#define H_S1_PCI_BE_PATH "/local/domain/0/backend/pci/6/0"
#define H_S1_PCI_BE_STATE H_S1_PCI_BE_PATH "/state"
#define H_S1_PCI_FE_PATH "/local/domain/6/device/pci/0"

typedef struct h_xs_node {
    bool used;
    char path[H_XS_PATH_MAX];
    char *val;
    unsigned int len;
} h_xs_node;

typedef struct h_xs_watch {
    bool used;
    char path[H_XS_PATH_MAX];
    char token[128];
} h_xs_watch;

typedef struct h_xs_event {
    char path[H_XS_PATH_MAX];
    char token[128];
} h_xs_event;

struct xs_handle {
    int pipe_r;
    int pipe_w;
    bool open;
};

static struct xs_handle g_xsh = { .pipe_r = -1, .pipe_w = -1, .open = false };
static h_xs_node g_nodes[H_XS_MAX_NODES];
static h_xs_watch g_watches[H_XS_MAX_WATCHES];
static h_xs_event g_events[H_XS_MAX_EVENTS];
static int g_ev_head = 0;
static int g_ev_tail = 0;
static int g_ev_count = 0;
static xs_transaction_t g_next_tx = 1;
static bool g_actor_enabled = true;

static void normalize_path(const char *in, char *out, size_t outsz)
{
    if (!in || !in[0]) {
        snprintf(out, outsz, "/local/domain/0");
        return;
    }
    if (in[0] == '/')
        snprintf(out, outsz, "%s", in);
    else
        snprintf(out, outsz, "/local/domain/0/%s", in);

    size_t len = strlen(out);
    while (len > 1 && out[len - 1] == '/')
        out[--len] = '\0';
}

static h_xs_node *find_node(const char *norm_path)
{
    for (int i = 0; i < H_XS_MAX_NODES; i++) {
        if (g_nodes[i].used && strcmp(g_nodes[i].path, norm_path) == 0)
            return &g_nodes[i];
    }
    return NULL;
}

static h_xs_node *ensure_node(const char *norm_path)
{
    h_xs_node *n = find_node(norm_path);
    if (n)
        return n;

    if (strcmp(norm_path, "/") != 0) {
        char parent[H_XS_PATH_MAX];
        snprintf(parent, sizeof(parent), "%s", norm_path);
        char *slash = strrchr(parent, '/');
        if (slash) {
            if (slash == parent)
                parent[1] = '\0';
            else
                *slash = '\0';
            ensure_node(parent);
        }
    }

    for (int i = 0; i < H_XS_MAX_NODES; i++) {
        if (!g_nodes[i].used) {
            g_nodes[i].used = true;
            snprintf(g_nodes[i].path, sizeof(g_nodes[i].path), "%s", norm_path);
            g_nodes[i].val = strdup("");
            if (!g_nodes[i].val)
                abort();
            g_nodes[i].len = 0;
            return &g_nodes[i];
        }
    }
    fprintf(stderr, "h_xs: H_XS_MAX_NODES exceeded\n");
    abort();
}

static void queue_watch_event(const char *epath, const char *token)
{
    if (g_ev_count >= H_XS_MAX_EVENTS) {
        fprintf(stderr, "h_xs: watch event queue overflow\n");
        abort();
    }
    snprintf(g_events[g_ev_tail].path, sizeof(g_events[g_ev_tail].path), "%s", epath);
    snprintf(g_events[g_ev_tail].token, sizeof(g_events[g_ev_tail].token), "%s", token);
    g_ev_tail = (g_ev_tail + 1) % H_XS_MAX_EVENTS;
    g_ev_count++;

    if (g_xsh.open && g_xsh.pipe_w >= 0) {
        char b = 'W';
        ssize_t r = write(g_xsh.pipe_w, &b, 1);
        (void)r;
    }
}

static void fire_watches_for_path(const char *norm_path, bool is_rm)
{
    for (int i = 0; i < H_XS_MAX_WATCHES; i++) {
        if (!g_watches[i].used)
            continue;
        if (xs_path_is_subpath(g_watches[i].path, norm_path)) {
            queue_watch_event(norm_path, g_watches[i].token);
        } else if (is_rm && xs_path_is_subpath(norm_path, g_watches[i].path)) {
            queue_watch_event(g_watches[i].path, g_watches[i].token);
        }
    }
}

static void actor_connect_cb(void *arg)
{
    (void)arg;
    if (!g_actor_enabled)
        return;
    h_xs_node *st = find_node(H_S1_PCI_BE_STATE);
    if (!st)
        return;
    if (strcmp(st->val, "1") != 0 && strcmp(st->val, "7") != 0)
        return;

    h_xs_node *nd = find_node(H_S1_PCI_BE_PATH "/num_devs");
    if (nd) {
        int n = atoi(nd->val);
        for (int i = 0; i < n; i++) {
            char p[H_XS_PATH_MAX];
            snprintf(p, sizeof(p), H_S1_PCI_BE_PATH "/state-%d", i);
            h_xs_node *sn = find_node(p);
            if (sn && strcmp(sn->val, "1") == 0) {
                free(sn->val);
                sn->val = strdup("4");
                sn->len = 1;
                fire_watches_for_path(p, false);
            }
        }
    }

    free(st->val);
    st->val = strdup("4");
    st->len = 1;
    fire_watches_for_path(H_S1_PCI_BE_STATE, false);
}

static void write_node_internal(const char *path, const void *data,
                                unsigned int len, bool trigger_watch,
                                bool trigger_actor)
{
    char norm[H_XS_PATH_MAX];
    normalize_path(path, norm, sizeof(norm));
    h_xs_node *n = ensure_node(norm);

    char *copy = malloc((size_t)len + 1);
    if (!copy)
        abort();
    if (len > 0)
        memcpy(copy, data, len);
    copy[len] = '\0';
    free(n->val);
    n->val = copy;
    n->len = len;

    if (trigger_watch)
        fire_watches_for_path(norm, false);

    if (trigger_actor && g_actor_enabled && strcmp(norm, H_S1_PCI_BE_STATE) == 0) {
        if (strcmp(n->val, "1") == 0 || strcmp(n->val, "7") == 0)
            h_loop_schedule_deferred_ms(50, actor_connect_cb, NULL);
    }
}

static void rm_node_internal(const char *path, bool trigger_watch)
{
    char norm[H_XS_PATH_MAX];
    normalize_path(path, norm, sizeof(norm));

    for (int i = 0; i < H_XS_MAX_NODES; i++) {
        if (!g_nodes[i].used)
            continue;
        if (xs_path_is_subpath(norm, g_nodes[i].path)) {
            free(g_nodes[i].val);
            g_nodes[i].val = NULL;
            g_nodes[i].used = false;
        }
    }
    if (trigger_watch)
        fire_watches_for_path(norm, true);
}

void h_xs_reset(void)
{
    for (int i = 0; i < H_XS_MAX_NODES; i++) {
        if (g_nodes[i].used) {
            free(g_nodes[i].val);
            g_nodes[i].val = NULL;
            g_nodes[i].used = false;
        }
    }
    memset(g_watches, 0, sizeof(g_watches));
    g_ev_head = g_ev_tail = g_ev_count = 0;
    g_next_tx = 1;
    g_actor_enabled = true;

    if (g_xsh.pipe_r >= 0) {
        close(g_xsh.pipe_r);
        g_xsh.pipe_r = -1;
    }
    if (g_xsh.pipe_w >= 0) {
        close(g_xsh.pipe_w);
        g_xsh.pipe_w = -1;
    }
    g_xsh.open = false;
}

void h_xs_set_actor_enabled(bool enabled)
{
    g_actor_enabled = enabled;
}

void h_xs_direct_write(const char *path, const char *val)
{
    write_node_internal(path, val, (unsigned int)strlen(val), false, false);
}

void h_xs_direct_rm(const char *path)
{
    rm_node_internal(path, false);
}

const char *h_xs_direct_read(const char *path)
{
    char norm[H_XS_PATH_MAX];
    normalize_path(path, norm, sizeof(norm));
    h_xs_node *n = find_node(norm);
    return n ? n->val : NULL;
}

bool h_xs_direct_exists(const char *path)
{
    return h_xs_direct_read(path) != NULL;
}

void h_xs_dump(const char *prefix)
{
    for (int i = 0; i < H_XS_MAX_NODES; i++) {
        if (!g_nodes[i].used)
            continue;
        if (!prefix || strncmp(g_nodes[i].path, prefix, strlen(prefix)) == 0)
            printf("XS %s = \"%s\"\n", g_nodes[i].path, g_nodes[i].val);
    }
}

void h_xs_seed_common(bool empty_stub)
{
    h_xs_direct_write("/local/domain/0/domid", "0");
    h_xs_direct_write("/local/domain/0/name", "Domain-0");

    h_xs_direct_write("/local/domain/5/domid", "5");
    h_xs_direct_write("/local/domain/5/name", "hvm-guest");
    h_xs_direct_write("/local/domain/5/image/device-model-domid", "6");

    h_xs_direct_write("/local/domain/6/domid", "6");
    h_xs_direct_write("/local/domain/6/name", "hvm-guest-dm");
    h_xs_direct_write("/local/domain/6/target", "5");

    h_xs_direct_write("/local/domain/7/domid", "7");
    h_xs_direct_write("/local/domain/7/name", "hvm-guest2");

    h_xs_direct_write("/libxl/5/type", "hvm");
    h_xs_direct_write("/libxl/5/dm-version", "qemu_xen");
    h_xs_direct_write("/libxl/6/type", "pv");
    h_xs_direct_write("/libxl/7/type", "hvm");
    h_xs_direct_write("/libxl/7/dm-version", "qemu_xen");

    if (!empty_stub) {
        h_xs_direct_write(H_S1_PCI_BE_PATH "/frontend", H_S1_PCI_FE_PATH);
        h_xs_direct_write(H_S1_PCI_BE_PATH "/frontend-id", "6");
        h_xs_direct_write(H_S1_PCI_BE_PATH "/online", "1");
        h_xs_direct_write(H_S1_PCI_BE_PATH "/domain", "hvm-guest-dm");
        h_xs_direct_write(H_S1_PCI_BE_PATH "/state", "4");
        h_xs_direct_write(H_S1_PCI_BE_PATH "/num_devs", "1");
        h_xs_direct_write(H_S1_PCI_BE_PATH "/dev-0", H_P1_BDF);
        h_xs_direct_write(H_S1_PCI_BE_PATH "/key-0", H_P1_BDF);
        h_xs_direct_write(H_S1_PCI_BE_PATH "/state-0", "4");
        h_xs_direct_write(H_S1_PCI_BE_PATH "/opts-0",
                          "msitranslate=0,power_mgmt=0,permissive=0,rdm_policy=strict");

        h_xs_direct_write(H_S1_PCI_FE_PATH "/backend", H_S1_PCI_BE_PATH);
        h_xs_direct_write(H_S1_PCI_FE_PATH "/backend-id", "0");
        h_xs_direct_write(H_S1_PCI_FE_PATH "/state", "4");

        h_xs_direct_write("/libxl/pci/" H_P1_XSP "/domid", "5");
    }
}

struct xs_handle *xs_open(unsigned long flags)
{
    (void)flags;
    int fds[2];
    if (pipe(fds) < 0)
        return NULL;
    fcntl(fds[0], F_SETFL, O_NONBLOCK);
    fcntl(fds[1], F_SETFL, O_NONBLOCK);
    g_xsh.pipe_r = fds[0];
    g_xsh.pipe_w = fds[1];
    g_xsh.open = true;
    return &g_xsh;
}

void xs_close(struct xs_handle *xsh)
{
    if (!xsh)
        return;
    if (xsh->pipe_r >= 0) {
        close(xsh->pipe_r);
        xsh->pipe_r = -1;
    }
    if (xsh->pipe_w >= 0) {
        close(xsh->pipe_w);
        xsh->pipe_w = -1;
    }
    xsh->open = false;
}

int xs_fileno(struct xs_handle *h)
{
    if (!h || !h->open)
        return -1;
    return h->pipe_r;
}

void *xs_read(struct xs_handle *h, xs_transaction_t t,
              const char *path, unsigned int *len)
{
    (void)h;
    (void)t;
    char norm[H_XS_PATH_MAX];
    normalize_path(path, norm, sizeof(norm));
    h_xs_node *n = find_node(norm);
    if (!n) {
        errno = ENOENT;
        return NULL;
    }
    char *buf = malloc((size_t)n->len + 1);
    if (!buf) {
        errno = ENOMEM;
        return NULL;
    }
    memcpy(buf, n->val, n->len);
    buf[n->len] = '\0';
    if (len)
        *len = n->len;
    return buf;
}

bool xs_write(struct xs_handle *h, xs_transaction_t t,
              const char *path, const void *data, unsigned int len)
{
    (void)h;
    (void)t;
    write_node_internal(path, data, len, true, true);
    return true;
}

bool xs_mkdir(struct xs_handle *h, xs_transaction_t t, const char *path)
{
    (void)h;
    (void)t;
    char norm[H_XS_PATH_MAX];
    normalize_path(path, norm, sizeof(norm));
    if (!find_node(norm)) {
        ensure_node(norm);
        fire_watches_for_path(norm, false);
    }
    return true;
}

bool xs_rm(struct xs_handle *h, xs_transaction_t t, const char *path)
{
    (void)h;
    (void)t;
    rm_node_internal(path, true);
    return true;
}

char **xs_directory(struct xs_handle *h, xs_transaction_t t,
                    const char *path, unsigned int *num)
{
    (void)h;
    (void)t;
    char norm[H_XS_PATH_MAX];
    normalize_path(path, norm, sizeof(norm));
    if (!find_node(norm)) {
        errno = ENOENT;
        if (num)
            *num = 0;
        return NULL;
    }

    const char *names[H_XS_MAX_NODES];
    unsigned int count = 0;
    size_t total_str = 0;
    size_t plen = strlen(norm);

    for (int i = 0; i < H_XS_MAX_NODES; i++) {
        if (!g_nodes[i].used)
            continue;
        const char *p = g_nodes[i].path;
        const char *child = NULL;
        if (strcmp(norm, "/") == 0) {
            if (p[0] == '/' && p[1] != '\0')
                child = p + 1;
        } else {
            if (strncmp(p, norm, plen) == 0 && p[plen] == '/' && p[plen + 1] != '\0')
                child = p + plen + 1;
        }
        if (!child || strchr(child, '/') != NULL)
            continue;

        bool dup = false;
        for (unsigned int j = 0; j < count; j++) {
            if (strcmp(names[j], child) == 0) {
                dup = true;
                break;
            }
        }
        if (!dup) {
            names[count++] = child;
            total_str += strlen(child) + 1;
        }
    }

    for (unsigned int i = 1; i < count; i++) {
        const char *key = names[i];
        unsigned int j = i;
        while (j > 0 && strcmp(names[j - 1], key) > 0) {
            names[j] = names[j - 1];
            j--;
        }
        names[j] = key;
    }

    size_t ptrs_sz = ((size_t)count + 1) * sizeof(char *);
    char **res = malloc(ptrs_sz + total_str);
    if (!res) {
        errno = ENOMEM;
        return NULL;
    }
    char *dst = (char *)res + ptrs_sz;
    for (unsigned int i = 0; i < count; i++) {
        size_t sl = strlen(names[i]) + 1;
        memcpy(dst, names[i], sl);
        res[i] = dst;
        dst += sl;
    }
    res[count] = NULL;
    if (num)
        *num = count;
    return res;
}

xs_transaction_t xs_transaction_start(struct xs_handle *h)
{
    (void)h;
    xs_transaction_t tx = g_next_tx++;
    if (tx == XBT_NULL)
        tx = g_next_tx++;
    return tx;
}

bool xs_transaction_end(struct xs_handle *h, xs_transaction_t t, bool abort_tx)
{
    (void)h;
    (void)t;
    (void)abort_tx;
    return true;
}

bool xs_set_permissions(struct xs_handle *h, xs_transaction_t t,
                        const char *path, struct xs_permissions *perms,
                        unsigned int num_perms)
{
    (void)h;
    (void)t;
    (void)path;
    (void)perms;
    (void)num_perms;
    return true;
}

char *xs_get_domain_path(struct xs_handle *h, unsigned int domid)
{
    (void)h;
    char buf[64];
    snprintf(buf, sizeof(buf), "/local/domain/%u", domid);
    return strdup(buf);
}

bool xs_path_is_subpath(const char *parent, const char *child)
{
    if (!parent || !child)
        return false;
    if (strcmp(parent, "/") == 0)
        return child[0] == '/';
    size_t plen = strlen(parent);
    if (strncmp(parent, child, plen) != 0)
        return false;
    return child[plen] == '\0' || child[plen] == '/';
}

bool xs_watch(struct xs_handle *h, const char *path, const char *token)
{
    (void)h;
    char norm[H_XS_PATH_MAX];
    normalize_path(path, norm, sizeof(norm));

    for (int i = 0; i < H_XS_MAX_WATCHES; i++) {
        if (!g_watches[i].used) {
            g_watches[i].used = true;
            snprintf(g_watches[i].path, sizeof(g_watches[i].path), "%s", norm);
            snprintf(g_watches[i].token, sizeof(g_watches[i].token), "%s", token);
            queue_watch_event(norm, token);
            return true;
        }
    }
    errno = ENOSPC;
    return false;
}

bool xs_unwatch(struct xs_handle *h, const char *path, const char *token)
{
    (void)h;
    char norm[H_XS_PATH_MAX];
    normalize_path(path, norm, sizeof(norm));
    for (int i = 0; i < H_XS_MAX_WATCHES; i++) {
        if (g_watches[i].used &&
            strcmp(g_watches[i].path, norm) == 0 &&
            strcmp(g_watches[i].token, token) == 0) {
            g_watches[i].used = false;
            return true;
        }
    }
    errno = ENOENT;
    return false;
}

char **xs_check_watch(struct xs_handle *h)
{
    if (!h || !h->open || g_ev_count == 0) {
        errno = EAGAIN;
        return NULL;
    }

    char dummy;
    ssize_t r = read(h->pipe_r, &dummy, 1);
    (void)r;

    h_xs_event ev = g_events[g_ev_head];
    g_ev_head = (g_ev_head + 1) % H_XS_MAX_EVENTS;
    g_ev_count--;

    size_t lp = strlen(ev.path) + 1;
    size_t lt = strlen(ev.token) + 1;
    char **vec = malloc(2 * sizeof(char *) + lp + lt);
    if (!vec) {
        errno = ENOMEM;
        return NULL;
    }
    char *s = (char *)vec + 2 * sizeof(char *);
    memcpy(s, ev.path, lp);
    vec[XS_WATCH_PATH] = s;
    memcpy(s + lp, ev.token, lt);
    vec[XS_WATCH_TOKEN] = s + lp;
    return vec;
}
