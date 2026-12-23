#define _GNU_SOURCE 1
#include <assert.h>
#include <fcntl.h>
#include <inttypes.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>
#include <xcb/xcb.h>
#include <xcb/shm.h>
#include <X11/Xutil.h>
#include "xside.h"

#define main xside_real_main
#include XSIDE_C_PATH
#undef main

enum QubeNameValidationError qubes_pure_is_valid_qube_name(const struct QubesSlice s) { (void)s; return QUBE_NAME_OK; }
static int g_xcb_attach_calls = 0;
static int g_gntdev_openat_calls = 0;
static uint64_t g_total_mfns_mapped = 0;
static uint32_t g_last_type = 0;
static uint32_t g_last_count = 0;
static Ghandles *g_active_ghandles = NULL;

extern int __real_openat(int dirfd, const char *pathname, int flags, ...);
int __wrap_openat(int dirfd, const char *pathname, int flags, ...) {
    if (pathname && strstr(pathname, "gntdev") != NULL)
        g_gntdev_openat_calls++;
    return __real_openat(dirfd, pathname, flags, 0);
}

xcb_void_cookie_t __wrap_xcb_shm_attach_fd_checked(
    xcb_connection_t *c, xcb_shm_seg_t shmseg, int32_t shm_fd, uint8_t read_only) {
    (void)c; (void)shmseg; (void)read_only;
    g_xcb_attach_calls++;
    if (shm_fd >= 0)
        close(shm_fd);
    if (g_active_ghandles && g_active_ghandles->shm_args) {
        struct shm_args_hdr *hdr = g_active_ghandles->shm_args;
        g_last_type = hdr->type;
        if (hdr->type == SHM_ARGS_TYPE_MFNS) {
            struct shm_args_mfns *m = (struct shm_args_mfns *)((uint8_t *)hdr + sizeof(struct shm_args_hdr));
            g_last_count = m->count;
            g_total_mfns_mapped += m->count;
        }
    }
    xcb_void_cookie_t ck = { .sequence = (unsigned int)g_xcb_attach_calls };
    return ck;
}


xcb_void_cookie_t __wrap_xcb_shm_detach(xcb_connection_t *c, xcb_shm_seg_t shmseg) {
    (void)c; (void)shmseg;
    xcb_void_cookie_t ck = { .sequence = 1 };
    return ck;
}
uint32_t __wrap_xcb_generate_id(xcb_connection_t *c) {
    (void)c;
    static uint32_t next_id = 0x3000;
    return next_id++;
}

void __wrap_xcb_aux_sync(xcb_connection_t *c) { (void)c; }

xcb_generic_error_t *__wrap_xcb_request_check(xcb_connection_t *c, xcb_void_cookie_t cookie) {
    (void)c; (void)cookie;
    return NULL;
}

libvchan_t *libvchan_server_init(int d, int p, size_t r, size_t w) { (void)d; (void)p; (void)r; (void)w; return NULL; }
libvchan_t *libvchan_client_init(int d, int p) { (void)d; (void)p; return NULL; }
int libvchan_is_open(libvchan_t *c) { return c ? c->is_open : 0; }
void libvchan_close(libvchan_t *c) { if (c) c->is_open = 0; }
int libvchan_write(libvchan_t *c, const void *d, size_t s) { (void)d; if (c) c->tx_acks++; return (int)s; }
int libvchan_send(libvchan_t *c, const void *d, size_t s) { return libvchan_write(c, d, s); }
int libvchan_buffer_space(libvchan_t *c) { (void)c; return 65536; }
int libvchan_data_ready(libvchan_t *c) { return c ? (int)(c->rx_len - c->rx_pos) : 0; }
int libvchan_fd_for_select(libvchan_t *c) { (void)c; return -1; }
int libvchan_wait(libvchan_t *c) { (void)c; return 0; }
int libvchan_recv(libvchan_t *c, void *d, size_t s) { return libvchan_read(c, d, s); }
int libvchan_read(libvchan_t *c, void *d, size_t s) {
    size_t avail = c->rx_len - c->rx_pos;
    if (avail == 0) return 0;
    size_t take = s < avail ? s : avail;
    memcpy(d, c->rx_buf + c->rx_pos, take);
    c->rx_pos += take;
    return (int)take;
}

static unsigned char *build_mfndump_payload(uint32_t width, uint32_t height, uint32_t num_mfn, uint32_t repeated_mfn, size_t *out_len) {
    size_t mfns_bytes = (size_t)num_mfn * SIZEOF_SHARED_MFN;
    size_t total = sizeof(struct shm_cmd) + mfns_bytes;
    unsigned char *buf = calloc(1, total);
    assert(buf != NULL);
    struct shm_cmd cmd;
    memset(&cmd, 0, sizeof(cmd));
    cmd.width = width;
    cmd.height = height;
    cmd.bpp = 24;
    cmd.off = 0;
    cmd.num_mfn = num_mfn;
    memcpy(buf, &cmd, sizeof(cmd));
    uint32_t *mfns = (uint32_t *)(buf + sizeof(struct shm_cmd));
    for (uint32_t i = 0; i < num_mfn; i++)
        mfns[i] = repeated_mfn;
    *out_len = total;
    return buf;
}

int main(void) {
    double_buffer_init();
    char lock_path[] = "<lanes>/QUBES-HARNESS-BATCH7/work/h10_lock_XXXXXX";
    int lock_fd = mkstemp(lock_path);
    assert(lock_fd >= 0);

    char xen_path[] = "<lanes>/QUBES-HARNESS-BATCH7/work/h10_privcmd_XXXXXX";
    int xen_fd = mkstemp(xen_path);
    assert(xen_fd >= 0);

    struct shm_args_hdr *shm_buf = calloc(1, SHM_ARGS_SIZE);
    assert(shm_buf != NULL);

    libvchan_t vchan;
    memset(&vchan, 0, sizeof(vchan));
    vchan.is_open = 1;

    Ghandles g;
    memset(&g, 0, sizeof(g));
    snprintf(g.vmname, sizeof(g.vmname), "untrusted");
    g.domid = 4;
    g.in_dom0 = true;
    g.protocol_version = 0x00010009;
    g.vchan = &vchan;
    g.inter_appviewer_lock_fd = lock_fd;
    g.xen_fd = xen_fd;
    g.xen_dir_fd = -1;
    g.shm_args = shm_buf;
    g_active_ghandles = &g;

    size_t payload_len = 0;
    unsigned char *payload = build_mfndump_payload(16384, 6144, MAX_MFN_COUNT, 0x12345, &payload_len);

    const int NUM_UNMAPPED_WINDOWS = 50;
    struct windowdata *wins = calloc((size_t)NUM_UNMAPPED_WINDOWS, sizeof(struct windowdata));
    assert(wins != NULL);

    for (int i = 0; i < NUM_UNMAPPED_WINDOWS; i++) {
        wins[i].remote_winid = (XID)(0x1000 + i);
        wins[i].local_winid = (Window)(0x2000 + i);
        wins[i].shmseg = XCB_NONE;
        wins[i].is_mapped = 0;
        vchan.rx_buf = payload;
        vchan.rx_len = payload_len;
        vchan.rx_pos = 0;
        handle_mfndump(&g, &wins[i], (uint32_t)payload_len);
    }

    double virt_gib = ((double)g_total_mfns_mapped * 4096.0) / (1024.0 * 1024.0 * 1024.0);
    double l1_pt_mib = ((double)g_total_mfns_mapped * 8.0) / (1024.0 * 1024.0);
    printf("1. Negotiated protocol=0x%08x (1.9, MSG_MFNDUMP deprecated since 1.2) in_dom0=%d: accepted %d/%d UNMAPPED windows\n",
           g.protocol_version, (int)g.in_dom0, g_xcb_attach_calls, NUM_UNMAPPED_WINDOWS);
    printf("2. shm_args->type=%u (SHM_ARGS_TYPE_MFNS=%u) count_per_win=%u total_foreign_pages=%" PRIu64 " (%.2f GiB virt, ~%.2f MiB dom0 L1 page tables)\n",
           g_last_type, (unsigned)SHM_ARGS_TYPE_MFNS, g_last_count, g_total_mfns_mapped, virt_gib, l1_pt_mib);
    printf("3. gntdev_openat_calls=%d (completely bypassed /dev/xen/gntdev & Xen grant maptrack via privcmd xen_fd!)\n",
           g_gntdev_openat_calls);
    assert(g_xcb_attach_calls == NUM_UNMAPPED_WINDOWS);
    assert(g_last_type == SHM_ARGS_TYPE_MFNS);
    assert(g_last_count == MAX_MFN_COUNT);
    assert(g_total_mfns_mapped == (uint64_t)NUM_UNMAPPED_WINDOWS * (uint64_t)MAX_MFN_COUNT);
    assert(g_gntdev_openat_calls == 0);

    fflush(stdout);
    fflush(stderr);
    pid_t pid = fork();
    assert(pid >= 0);
    if (pid == 0) {
        g.in_dom0 = false;
        vchan.rx_buf = payload;
        vchan.rx_len = payload_len;
        vchan.rx_pos = 0;
        struct windowdata w_non_dom0;
        memset(&w_non_dom0, 0, sizeof(w_non_dom0));
        handle_mfndump(&g, &w_non_dom0, (uint32_t)payload_len);
        _exit(0);
    }
    int status = 0;
    assert(waitpid(pid, &status, 0) == pid);
    printf("4. Control in_dom0=0 (sys-gui): handle_mfndump exited cleanly with WIFEXITED=%d WEXITSTATUS=%d (dom0-only confirmed)\n",
           WIFEXITED(status), WEXITSTATUS(status));
    assert(WIFEXITED(status) && WEXITSTATUS(status) == 1);

    free(wins);
    free(payload);
    free(shm_buf);
    close(xen_fd);
    close(lock_fd);
    unlink(xen_path);
    unlink(lock_path);

    printf("PASS [%s]: Q44-G-0011-02 REPRODUCED (ASan+UBSan clean)\n", TREE_TAG);
    return 0;
}
