#define _GNU_SOURCE 1
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <X11/Xutil.h>
#include "xside.h"
#undef QUBES_CLIPBOARD_FILENAME
#undef QUBES_CLIPBOARD_IMAGE_FILENAME
#undef QREXEC_CLIENT_PATH
#undef QREXEC_CLIENT_VM_PATH
#define QUBES_CLIPBOARD_FILENAME "<lanes>/QUBES-HARNESS-BATCH3/work/tmp_clip/qubes-clipboard.bin"
#define QUBES_CLIPBOARD_IMAGE_FILENAME QUBES_CLIPBOARD_FILENAME ".image"
#define QREXEC_CLIENT_PATH "<lanes>/QUBES-HARNESS-BATCH3/work/tmp_clip/stub-qrexec-client"
#define QREXEC_CLIENT_VM_PATH "<lanes>/QUBES-HARNESS-BATCH3/work/tmp_clip/stub-qrexec-client"

#define main xside_real_main
#include "<lanes>/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c"
#undef main

libvchan_t *libvchan_server_init(int d, int p, size_t r, size_t w) { (void)d;(void)p;(void)r;(void)w; return NULL; }
libvchan_t *libvchan_client_init(int d, int p) { (void)d;(void)p; return NULL; }
int libvchan_is_open(libvchan_t *c) { return c ? c->is_open : 0; }
void libvchan_close(libvchan_t *c) { if (c) c->is_open = 0; }
int libvchan_write(libvchan_t *c, const void *d, size_t s) { (void)c;(void)d; return (int)s; }
int libvchan_send(libvchan_t *c, const void *d, size_t s) { (void)c;(void)d; return (int)s; }
int libvchan_buffer_space(libvchan_t *c) { (void)c; return 65536; }
int libvchan_data_ready(libvchan_t *c) { return c ? (int)(c->rx_len - c->rx_pos) : 0; }
int libvchan_fd_for_select(libvchan_t *c) { (void)c; return -1; }
int libvchan_wait(libvchan_t *c) { (void)c; return 0; }
int libvchan_recv(libvchan_t *c, void *d, size_t s) { return libvchan_read(c, d, s); }
int libvchan_read(libvchan_t *c, void *d, size_t s) {
    c->read_calls++;
    c->last_read_dst = d;
    if (s > c->max_read_call_size) c->max_read_call_size = s;
    if (c->clipboard_requested_ptr)
        c->saw_clipboard_requested_during_read = *c->clipboard_requested_ptr;
    size_t avail = c->rx_len - c->rx_pos;
    if (avail == 0) return 0;
    size_t take = s < avail ? s : avail;
    memcpy(d, c->rx_buf + c->rx_pos, take);
    c->rx_pos += take;
    return (int)take;
}

static char *read_file_str(const char *path, size_t *out_len) {
    FILE *f = fopen(path, "rb");
    if (!f) { if (out_len) *out_len = 0; return NULL; }
    fseek(f, 0, SEEK_END);
    long sz = ftell(f);
    fseek(f, 0, SEEK_SET);
    char *buf = calloc((size_t)sz + 1, 1);
    if (sz > 0) { size_t nr = fread(buf, 1, (size_t)sz, f); (void)nr; }
    fclose(f);
    if (out_len) *out_len = (size_t)sz;
    return buf;
}

static void seed_vault_clipboard(Ghandles *g_vault, int lock_fd, uint32_t ts) {
    memset(g_vault, 0, sizeof(*g_vault));
    strcpy(g_vault->vmname, "vault");
    g_vault->inter_appviewer_lock_fd = lock_fd;
    g_vault->clipboard_buffer_size = 65000;
    g_vault->clipboard_requested = 1;
    g_vault->last_copy_xevent_time = ts;
    g_vault->protocol_version = PROTOCOL_VERSION(PROTOCOL_VERSION_MAJOR, PROTOCOL_VERSION_MINOR);
    const char *vault_txt = "VAULT_FRESH_SECRET_T2";
    libvchan_t vc = {0};
    vc.rx_buf = (unsigned char *)vault_txt;
    vc.rx_len = strlen(vault_txt);
    vc.is_open = 1;
    g_vault->vchan = &vc;
    handle_clipboard_data(g_vault, (unsigned int)strlen(vault_txt));

    FILE *imgf = fopen(QUBES_CLIPBOARD_IMAGE_FILENAME, "wb");
    const char *img_secret = "VAULT_SECRET_IMAGE";
    fwrite(img_secret, 1, strlen(img_secret), imgf);
    fclose(imgf);
}

int main(void) {
    int lock_fd = open("<lanes>/QUBES-HARNESS-BATCH3/work/tmp_clip/appviewer.lock", O_CREAT | O_RDWR, 0600);
    assert(lock_fd >= 0);

    printf("=== PART A: Q44-G-0008-01 (fetch_qubes_clipboard_using_qrexec missing QSB-13/QSB-127 timestamp check) ===\n");
    Ghandles g_vault;
    seed_vault_clipboard(&g_vault, lock_fd, 20000);

    uint32_t ts = 0;
    assert(get_clipboard_xevent_timestamp(1, &ts) == METADATA_OKAY && ts == 20000);
    size_t len_bin = 0, len_src = 0, len_img = 0;
    char *s_bin = read_file_str(QUBES_CLIPBOARD_FILENAME, &len_bin);
    char *s_src = read_file_str(QUBES_CLIPBOARD_FILENAME ".source", &len_src);
    char *s_img = read_file_str(QUBES_CLIPBOARD_IMAGE_FILENAME, &len_img);
    printf("Initial vault clipboard: ts=%u bin='%s' src='%s' image_len=%zu\n", ts, s_bin, s_src, len_img);
    free(s_bin); free(s_src); free(s_img);

    Ghandles g_ctrl = {0};
    strcpy(g_ctrl.vmname, "untrusted");
    g_ctrl.inter_appviewer_lock_fd = lock_fd;
    g_ctrl.clipboard_buffer_size = 65000;
    g_ctrl.clipboard_requested = 1;
    g_ctrl.last_copy_xevent_time = 10000;
    g_ctrl.protocol_version = PROTOCOL_VERSION(PROTOCOL_VERSION_MAJOR, PROTOCOL_VERSION_MINOR);
    const char *stale_txt = "STALE_NORMAL_T1";
    libvchan_t vc_ctrl = {0};
    vc_ctrl.rx_buf = (unsigned char *)stale_txt;
    vc_ctrl.rx_len = strlen(stale_txt);
    vc_ctrl.is_open = 1;
    g_ctrl.vchan = &vc_ctrl;
    handle_clipboard_data(&g_ctrl, (unsigned int)strlen(stale_txt));
    assert(get_clipboard_xevent_timestamp(1, &ts) == METADATA_OKAY);
    s_bin = read_file_str(QUBES_CLIPBOARD_FILENAME, &len_bin);
    printf("Control handle_clipboard_data(stale T1=10000 < T2=20000): ts=%u bin='%s' (PROPERLY DISCARDED)\n", ts, s_bin);
    assert(ts == 20000 && strcmp(s_bin, "VAULT_FRESH_SECRET_T2") == 0);
    free(s_bin);

    Ghandles g_atk = {0};
    strcpy(g_atk.vmname, "untrusted");
    g_atk.in_dom0 = 1;
    g_atk.target_domid = 42;
    g_atk.qrexec_clipboard = 1;
    g_atk.inter_appviewer_lock_fd = lock_fd;
    g_atk.clipboard_buffer_size = 65000;
    g_atk.last_copy_xevent_time = 10000;
    g_atk.protocol_version = PROTOCOL_VERSION(PROTOCOL_VERSION_MAJOR, PROTOCOL_VERSION_MINOR);
    unsetenv("HARNESS_QREXEC_FAIL");
    setenv("HARNESS_QREXEC_OUT", "ATTACKER_STALE_T1_INJECTED", 1);
    int ret1 = fetch_qubes_clipboard_using_qrexec(&g_atk);
    assert(get_clipboard_xevent_timestamp(1, &ts) == METADATA_OKAY);
    s_bin = read_file_str(QUBES_CLIPBOARD_FILENAME, &len_bin);
    s_src = read_file_str(QUBES_CLIPBOARD_FILENAME ".source", &len_src);
    s_img = read_file_str(QUBES_CLIPBOARD_IMAGE_FILENAME, &len_img);
    printf("Attack 1 fetch_qubes_clipboard_using_qrexec(ret=%d, stale T1=10000 < T2=20000): ts=%u (REWOUND!) bin='%s' src='%s' leftover_image_len=%zu\n",
           ret1, ts, s_bin, s_src, len_img);
    assert(ret1 == 1 && ts == 10000 && strcmp(s_bin, "ATTACKER_STALE_T1_INJECTED") == 0 && strcmp(s_src, "untrusted") == 0 && len_img == 18);
    free(s_bin); free(s_src); free(s_img);

    seed_vault_clipboard(&g_vault, lock_fd, 20000);
    setenv("HARNESS_QREXEC_FAIL", "1", 1);
    int ret2 = fetch_qubes_clipboard_using_qrexec(&g_atk);
    assert(get_clipboard_xevent_timestamp(1, &ts) == METADATA_OKAY);
    s_bin = read_file_str(QUBES_CLIPBOARD_FILENAME, &len_bin);
    printf("Attack 2 fetch_qubes_clipboard_using_qrexec(ret=%d fail, stale T1=10000 < T2=20000): ts=%u (REWOUND!) bin_len=%zu (WIPED VAULT CLIPBOARD!)\n",
           ret2, ts, len_bin);
    assert(ret2 == 0 && ts == 10000 && len_bin == 0);
    free(s_bin);
    printf("VERDICT_0008_01: REPRODUCED\n\n");

    printf("=== PART B: Q44-G-0008-03 (Unsolicited MSG_CLIPBOARD_DATA_IMAGE allocates & reads 32 MiB before checking g->clipboard_requested) ===\n");
    const size_t img_bytes = 4096U * 2048U * 4U;
    unsigned char *wire = calloc(1, sizeof(struct msg_clipboard_image) + img_bytes);
    assert(wire != NULL);
    struct msg_clipboard_image hdr_img = { .width = 4096, .height = 2048 };
    memcpy(wire, &hdr_img, sizeof(hdr_img));
    memset(wire + sizeof(hdr_img), 0x41, img_bytes);

    Ghandles g_img = {0};
    strcpy(g_img.vmname, "untrusted");
    g_img.inter_appviewer_lock_fd = lock_fd;
    g_img.protocol_version = QUBES_GUID_MIN_CLIPBOARD_IMAGE;
    g_img.clipboard_image_buffer_size = DEFAULT_CLIPBOARD_IMAGE_BUFFER_SIZE;
    g_img.clipboard_requested = 0;
    libvchan_t vc_img = {0};
    vc_img.rx_buf = wire;
    vc_img.rx_len = sizeof(hdr_img) + img_bytes;
    vc_img.is_open = 1;
    vc_img.clipboard_requested_ptr = &g_img.clipboard_requested;
    g_img.vchan = &vc_img;

    handle_clipboard_data_image(&g_img, (unsigned int)(sizeof(hdr_img) + img_bytes));
    printf("handle_clipboard_data_image(clipboard_requested=0, 4096x2048=32MiB): read_calls=%d max_read_size=%zu bytes (%.1f MiB) clipboard_requested_during_read=%d\n",
           vc_img.read_calls, vc_img.max_read_call_size, (double)vc_img.max_read_call_size / (1024.0 * 1024.0), vc_img.saw_clipboard_requested_during_read);
    assert(vc_img.max_read_call_size == img_bytes && vc_img.saw_clipboard_requested_during_read == 0);
    free(wire);
    close(lock_fd);
    printf("VERDICT_0008_03: REPRODUCED\n");
    return 0;
}
