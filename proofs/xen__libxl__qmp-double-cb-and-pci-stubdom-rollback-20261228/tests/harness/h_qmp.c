#include "h_internal.h"

#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>

#define H_QMP_MAX_CONNS 8
#define H_QMP_BUF_SZ    8192

typedef struct h_qmp_cmd_count {
    char cmd[64];
    int count;
} h_qmp_cmd_count;

typedef struct h_qmp_conn {
    bool active;
    int fd;
    int conn_index;
    uint64_t gen;
    char rx[H_QMP_BUF_SZ];
    size_t rx_len;
    char tx[H_QMP_BUF_SZ];
    size_t tx_off;
    size_t tx_len;
    h_qmp_cmd_count cmd_counts[16];
    int nr_cmd_counts;
} h_qmp_conn;

typedef struct h_qmp_def_arg {
    int slot;
    uint64_t gen;
    char payload[256];
} h_qmp_def_arg;

typedef struct h_qmp_added_dev {
    char qdev_id[64];
    int slot;
    int func;
} h_qmp_added_dev;

static int g_listen_fd = -1;
static char g_sock_path[PATH_MAX];
static h_qmp_policy_fn g_policy = NULL;
static void *g_policy_opaque = NULL;
static h_qmp_conn g_conns[H_QMP_MAX_CONNS];
static h_qmp_stats g_stats;
static uint64_t g_next_gen = 1;
static h_qmp_added_dev g_added_devs[16];
static int g_nr_added_devs = 0;

static void set_nonblock(int fd)
{
    int fl = fcntl(fd, F_GETFL, 0);
    if (fl >= 0)
        fcntl(fd, F_SETFL, fl | O_NONBLOCK);
}

static void conn_close(h_qmp_conn *c)
{
    if (!c->active)
        return;
    if (c->fd >= 0)
        close(c->fd);
    c->fd = -1;
    c->active = false;
    g_stats.closes++;
}

static void conn_queue_tx(h_qmp_conn *c, const char *s)
{
    size_t sl = strlen(s);
    if (c->tx_len + sl > sizeof(c->tx)) {
        fprintf(stderr, "h_qmp: tx buffer overflow\n");
        abort();
    }
    memcpy(c->tx + c->tx_len, s, sl);
    c->tx_len += sl;
}

static void conn_flush_tx(h_qmp_conn *c)
{
    while (c->active && c->tx_off < c->tx_len) {
        ssize_t r = write(c->fd, c->tx + c->tx_off, c->tx_len - c->tx_off);
        if (r > 0) {
            c->tx_off += (size_t)r;
        } else if (r < 0 && errno == EINTR) {
            continue;
        } else if (r < 0 && (errno == EAGAIN || errno == EWOULDBLOCK)) {
            break;
        } else {
            conn_close(c);
            return;
        }
    }
    if (c->tx_off == c->tx_len) {
        c->tx_off = 0;
        c->tx_len = 0;
    }
}

static void deferred_close_cb(void *arg)
{
    h_qmp_def_arg *da = (h_qmp_def_arg *)arg;
    h_qmp_conn *c = &g_conns[da->slot];
    if (c->active && c->gen == da->gen)
        conn_close(c);
    free(da);
}

static void deferred_garbage_cb(void *arg)
{
    h_qmp_def_arg *da = (h_qmp_def_arg *)arg;
    h_qmp_conn *c = &g_conns[da->slot];
    if (c->active && c->gen == da->gen) {
        conn_queue_tx(c, da->payload);
        conn_flush_tx(c);
    }
    free(da);
}

static int bump_cmd_count(h_qmp_conn *c, const char *cmd)
{
    for (int i = 0; i < c->nr_cmd_counts; i++) {
        if (strcmp(c->cmd_counts[i].cmd, cmd) == 0)
            return ++c->cmd_counts[i].count;
    }
    if (c->nr_cmd_counts >= 16)
        abort();
    snprintf(c->cmd_counts[c->nr_cmd_counts].cmd,
             sizeof(c->cmd_counts[c->nr_cmd_counts].cmd), "%s", cmd);
    c->cmd_counts[c->nr_cmd_counts].count = 1;
    c->nr_cmd_counts++;
    return 1;
}

static bool extract_json_str(const char *haystack, const char *key,
                             char *out, size_t out_sz)
{
    char pat[64];
    snprintf(pat, sizeof(pat), "\"%s\"", key);
    const char *p = strstr(haystack, pat);
    if (!p)
        return false;
    p = strchr(p + strlen(pat), ':');
    if (!p)
        return false;
    p++;
    while (*p == ' ' || *p == '\t')
        p++;
    if (*p != '"')
        return false;
    p++;
    const char *q = strchr(p, '"');
    if (!q)
        return false;
    size_t len = (size_t)(q - p);
    if (len >= out_sz)
        len = out_sz - 1;
    memcpy(out, p, len);
    out[len] = '\0';
    return true;
}

static void record_added_dev(const char *line)
{
    const char *args = strstr(line, "\"arguments\"");
    if (!args)
        args = line;
    char qdev_id[64];
    if (!extract_json_str(args, "id", qdev_id, sizeof(qdev_id)))
        return;

    int slot = 5;
    int func = 0;
    char addr[32];
    if (extract_json_str(args, "addr", addr, sizeof(addr))) {
        unsigned int s = 5, f = 0;
        if (sscanf(addr, "%x.%x", &s, &f) == 2) {
            slot = (int)s;
            func = (int)f;
        }
    }

    for (int i = 0; i < g_nr_added_devs; i++) {
        if (strcmp(g_added_devs[i].qdev_id, qdev_id) == 0) {
            g_added_devs[i].slot = slot;
            g_added_devs[i].func = func;
            return;
        }
    }
    if (g_nr_added_devs < 16) {
        snprintf(g_added_devs[g_nr_added_devs].qdev_id,
                 sizeof(g_added_devs[g_nr_added_devs].qdev_id), "%s", qdev_id);
        g_added_devs[g_nr_added_devs].slot = slot;
        g_added_devs[g_nr_added_devs].func = func;
        g_nr_added_devs++;
    }
}

static void build_query_pci_resp(char *resp, size_t resp_sz, long long id)
{
    size_t off = (size_t)snprintf(resp, resp_sz,
                                  "{\"return\": [{\"bus\": 0, \"devices\": [");
    if (g_nr_added_devs == 0) {
        off += (size_t)snprintf(resp + off, resp_sz - off,
                                "{\"bus\": 0, \"slot\": 5, \"function\": 0, "
                                "\"qdev_id\": \"" H_P2_QDEV "\"}");
    } else {
        for (int i = 0; i < g_nr_added_devs; i++) {
            off += (size_t)snprintf(resp + off, resp_sz - off,
                                    "%s{\"bus\": 0, \"slot\": %d, \"function\": %d, "
                                    "\"qdev_id\": \"%s\"}",
                                    i ? ", " : "",
                                    g_added_devs[i].slot,
                                    g_added_devs[i].func,
                                    g_added_devs[i].qdev_id);
        }
    }
    snprintf(resp + off, resp_sz - off, "]}], \"id\": %lld}\r\n", id);
}

static bool parse_qmp_line(const char *line, char *cmd_out, size_t cmd_sz,
                           long long *id_out, bool *has_id_out)
{
    const char *p = strstr(line, "\"execute\"");
    if (!p)
        return false;
    p = strchr(p + 9, ':');
    if (!p)
        return false;
    p++;
    while (*p == ' ' || *p == '\t')
        p++;
    if (*p != '"')
        return false;
    p++;
    const char *q = strchr(p, '"');
    if (!q)
        return false;
    size_t clen = (size_t)(q - p);
    if (clen >= cmd_sz)
        clen = cmd_sz - 1;
    memcpy(cmd_out, p, clen);
    cmd_out[clen] = '\0';

    *has_id_out = false;
    *id_out = 0;
    const char *idp = strstr(line, "\"id\"");
    if (idp) {
        idp = strchr(idp + 4, ':');
        if (idp) {
            idp++;
            while (*idp == ' ' || *idp == '\t')
                idp++;
            char *endp = NULL;
            long long v = strtoll(idp, &endp, 10);
            if (endp != idp) {
                *id_out = v;
                *has_id_out = true;
            }
        }
    }
    return true;
}

static void handle_command(h_qmp_conn *c, int slot, const char *line)
{
    char cmd[64];
    long long id = 0;
    bool has_id = false;
    if (!parse_qmp_line(line, cmd, sizeof(cmd), &id, &has_id)) {
        fprintf(stderr, "h_qmp: failed to parse command: %s\n", line);
        return;
    }

    int nth = bump_cmd_count(c, cmd);
    g_stats.total_cmds++;
    if (g_stats.cmd_log_len < 64) {
        snprintf(g_stats.cmd_log[g_stats.cmd_log_len],
                 sizeof(g_stats.cmd_log[0]), "%s", cmd);
        g_stats.cmd_conn[g_stats.cmd_log_len] = c->conn_index;
        g_stats.cmd_log_len++;
    }

    if (strcmp(cmd, "qmp_capabilities") == 0) {
        g_stats.qmp_caps_cmds++;
        char resp[128];
        if (has_id)
            snprintf(resp, sizeof(resp), "{\"return\": {}, \"id\": %lld}\r\n", id);
        else
            snprintf(resp, sizeof(resp), "{\"return\": {}}\r\n");
        conn_queue_tx(c, resp);
        conn_flush_tx(c);
        return;
    }

    if (strcmp(cmd, "device_add") == 0)
        g_stats.device_add_cmds++;
    else if (strcmp(cmd, "query-pci") == 0)
        g_stats.query_pci_cmds++;
    else if (strcmp(cmd, "query-version") == 0)
        g_stats.query_version_cmds++;

    h_qmp_action act = {
        .reply = H_QMP_REPLY_OK,
        .error_class = "GenericError",
        .error_desc = "mock",
        .close_after_ms = -1,
        .garbage_after_ms = -1,
        .garbage_bytes = NULL,
    };
    if (g_policy)
        act = g_policy(c->conn_index, cmd, nth, g_policy_opaque);

    char resp[1024];
    resp[0] = '\0';
    switch (act.reply) {
    case H_QMP_REPLY_OK:
        if (strcmp(cmd, "device_add") == 0) {
            record_added_dev(line);
            snprintf(resp, sizeof(resp), "{\"return\": {}, \"id\": %lld}\r\n", id);
        } else if (strcmp(cmd, "query-pci") == 0) {
            build_query_pci_resp(resp, sizeof(resp), id);
        } else if (strcmp(cmd, "query-version") == 0) {
            snprintf(resp, sizeof(resp),
                     "{\"return\": {\"qemu\": {\"major\": 8, \"minor\": 2, \"micro\": 0}, "
                     "\"package\": \"mock\"}, \"id\": %lld}\r\n", id);
        } else {
            snprintf(resp, sizeof(resp), "{\"return\": {}, \"id\": %lld}\r\n", id);
        }
        break;
    case H_QMP_REPLY_ERROR: {
        const char *ec = act.error_class ? act.error_class : "GenericError";
        const char *ed = act.error_desc ? act.error_desc : "mock";
        snprintf(resp, sizeof(resp),
                 "{\"error\": {\"class\": \"%s\", \"desc\": \"%s\"}, \"id\": %lld}\r\n",
                 ec, ed, id);
        break;
    }
    case H_QMP_REPLY_GARBAGE:
        snprintf(resp, sizeof(resp), "%s",
                 act.garbage_bytes ? act.garbage_bytes : "{{{not-valid-json\r\n");
        break;
    case H_QMP_REPLY_NONE:
        break;
    }

    if (resp[0]) {
        conn_queue_tx(c, resp);
        conn_flush_tx(c);
    }

    if (act.garbage_after_ms >= 0) {
        h_qmp_def_arg *da = calloc(1, sizeof(*da));
        if (!da)
            abort();
        da->slot = slot;
        da->gen = c->gen;
        snprintf(da->payload, sizeof(da->payload), "%s",
                 act.garbage_bytes ? act.garbage_bytes : "{{{not-valid-json\r\n");
        h_loop_schedule_deferred_ms(act.garbage_after_ms, deferred_garbage_cb, da);
    }

    if (act.close_after_ms >= 0) {
        if (act.close_after_ms == 0) {
            conn_close(c);
        } else {
            h_qmp_def_arg *da = calloc(1, sizeof(*da));
            if (!da)
                abort();
            da->slot = slot;
            da->gen = c->gen;
            h_loop_schedule_deferred_ms(act.close_after_ms, deferred_close_cb, da);
        }
    }
}

static void conn_handle_readable(h_qmp_conn *c, int slot)
{
    for (;;) {
        if (c->rx_len >= sizeof(c->rx) - 1) {
            conn_close(c);
            return;
        }
        ssize_t r = read(c->fd, c->rx + c->rx_len, sizeof(c->rx) - 1 - c->rx_len);
        if (r > 0) {
            c->rx_len += (size_t)r;
            c->rx[c->rx_len] = '\0';
        } else if (r == 0) {
            conn_close(c);
            return;
        } else if (errno == EINTR) {
            continue;
        } else if (errno == EAGAIN || errno == EWOULDBLOCK) {
            break;
        } else {
            conn_close(c);
            return;
        }
    }

    for (;;) {
        if (!c->active)
            return;
        char *eol = memmem(c->rx, c->rx_len, "\r\n", 2);
        if (!eol)
            break;
        size_t line_len = (size_t)(eol - c->rx);
        char line[2048];
        if (line_len >= sizeof(line))
            line_len = sizeof(line) - 1;
        memcpy(line, c->rx, line_len);
        line[line_len] = '\0';

        size_t consumed = (size_t)(eol - c->rx) + 2;
        c->rx_len -= consumed;
        memmove(c->rx, c->rx + consumed, c->rx_len);
        c->rx[c->rx_len] = '\0';

        handle_command(c, slot, line);
    }
}

static void accept_one(void)
{
    int cfd = accept(g_listen_fd, NULL, NULL);
    if (cfd < 0)
        return;
    set_nonblock(cfd);

    for (int i = 0; i < H_QMP_MAX_CONNS; i++) {
        if (!g_conns[i].active) {
            memset(&g_conns[i], 0, sizeof(g_conns[i]));
            g_conns[i].active = true;
            g_conns[i].fd = cfd;
            g_conns[i].conn_index = ++g_stats.accepts;
            g_conns[i].gen = g_next_gen++;
            const char *greeting =
                "{\"QMP\": {\"version\": {\"qemu\": "
                "{\"micro\": 0, \"minor\": 2, \"major\": 8}, "
                "\"package\": \"mock\"}, \"capabilities\": []}}\r\n";
            conn_queue_tx(&g_conns[i], greeting);
            conn_flush_tx(&g_conns[i]);
            return;
        }
    }
    close(cfd);
}

int h_qmp_server_start(uint32_t domid, h_qmp_policy_fn policy, void *opaque)
{
    h_qmp_server_stop();
    memset(&g_stats, 0, sizeof(g_stats));
    memset(g_added_devs, 0, sizeof(g_added_devs));
    g_nr_added_devs = 0;
    g_policy = policy;
    g_policy_opaque = opaque;

    snprintf(g_sock_path, sizeof(g_sock_path), "%s/qmp-libxl-%u", XEN_RUN_DIR, domid);
    unlink(g_sock_path);

    int fd = socket(AF_UNIX, SOCK_STREAM, 0);
    if (fd < 0)
        return -1;
    set_nonblock(fd);

    struct sockaddr_un un;
    memset(&un, 0, sizeof(un));
    un.sun_family = AF_UNIX;
    if (strlen(g_sock_path) >= sizeof(un.sun_path)) {
        fprintf(stderr, "h_qmp: socket path too long: %s\n", g_sock_path);
        close(fd);
        return -1;
    }
    strcpy(un.sun_path, g_sock_path);

    if (bind(fd, (struct sockaddr *)&un, sizeof(un)) < 0) {
        fprintf(stderr, "h_qmp: bind(%s) failed: %s\n", g_sock_path, strerror(errno));
        close(fd);
        return -1;
    }
    if (listen(fd, 8) < 0) {
        fprintf(stderr, "h_qmp: listen(%s) failed: %s\n", g_sock_path, strerror(errno));
        close(fd);
        return -1;
    }
    g_listen_fd = fd;
    return 0;
}

void h_qmp_server_stop(void)
{
    for (int i = 0; i < H_QMP_MAX_CONNS; i++) {
        if (g_conns[i].active)
            conn_close(&g_conns[i]);
    }
    if (g_listen_fd >= 0) {
        close(g_listen_fd);
        g_listen_fd = -1;
    }
    if (g_sock_path[0]) {
        unlink(g_sock_path);
        g_sock_path[0] = '\0';
    }
    g_policy = NULL;
    g_policy_opaque = NULL;
}

int h_qmp_collect_pollfds(struct pollfd *pfds, int max_pfds)
{
    int n = 0;
    if (g_listen_fd >= 0 && n < max_pfds) {
        pfds[n].fd = g_listen_fd;
        pfds[n].events = POLLIN;
        pfds[n].revents = 0;
        n++;
    }
    for (int i = 0; i < H_QMP_MAX_CONNS && n < max_pfds; i++) {
        if (!g_conns[i].active)
            continue;
        pfds[n].fd = g_conns[i].fd;
        pfds[n].events = POLLIN | (g_conns[i].tx_off < g_conns[i].tx_len ? POLLOUT : 0);
        pfds[n].revents = 0;
        n++;
    }
    return n;
}

bool h_qmp_dispatch_pollfds(const struct pollfd *pfds, int nfds)
{
    for (int i = 0; i < nfds; i++) {
        if (pfds[i].revents == 0)
            continue;
        if (pfds[i].fd == g_listen_fd) {
            accept_one();
            return true;
        }
        for (int s = 0; s < H_QMP_MAX_CONNS; s++) {
            if (!g_conns[s].active || g_conns[s].fd != pfds[i].fd)
                continue;
            if (pfds[i].revents & (POLLERR | POLLNVAL)) {
                conn_close(&g_conns[s]);
                return true;
            }
            if (pfds[i].revents & POLLOUT)
                conn_flush_tx(&g_conns[s]);
            if (g_conns[s].active && (pfds[i].revents & (POLLIN | POLLHUP)))
                conn_handle_readable(&g_conns[s], s);
            return true;
        }
    }
    return false;
}

const h_qmp_stats *h_qmp_get_stats(void)
{
    return &g_stats;
}
