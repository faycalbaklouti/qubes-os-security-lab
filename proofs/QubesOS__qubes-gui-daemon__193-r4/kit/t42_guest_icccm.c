#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <unistd.h>
#include <libvchan.h>
#include <xengnttab.h>
#include <qubes-gui-protocol.h>

static struct msg_configure g_last_cfg;
static uint32_t g_last_cfg_win = 0;
static int g_have_cfg = 0;
static int g_got_dump_ack = 0;
static uint32_t g_dump_ack_win = 0;

static int vchan_write_all(libvchan_t *vc, const void *buf, size_t len) {
    const char *p = (const char *)buf;
    size_t done = 0;
    while (done < len) {
        if (libvchan_is_open(vc) != VCHAN_CONNECTED)
            return -1;
        int r = libvchan_write(vc, p + done, len - done);
        if (r <= 0)
            return -1;
        done += (size_t)r;
    }
    return 0;
}

static int vchan_read_all(libvchan_t *vc, void *buf, size_t len) {
    char *p = (char *)buf;
    size_t done = 0;
    while (done < len) {
        if (libvchan_is_open(vc) != VCHAN_CONNECTED && libvchan_data_ready(vc) <= 0)
            return -1;
        int r = libvchan_read(vc, p + done, len - done);
        if (r <= 0)
            return -1;
        done += (size_t)r;
    }
    return 0;
}

static void poll_vchan_messages(libvchan_t *vc) {
    uint8_t rbuf[512];
    while (libvchan_is_open(vc) == VCHAN_CONNECTED &&
           libvchan_data_ready(vc) >= (int)sizeof(struct msg_hdr)) {
        struct msg_hdr rhdr;
        if (vchan_read_all(vc, &rhdr, sizeof(rhdr)) != 0)
            break;
        uint32_t rem = rhdr.untrusted_len;
        if (rhdr.type == MSG_CONFIGURE && rem == sizeof(struct msg_configure)) {
            struct msg_configure cfg;
            if (vchan_read_all(vc, &cfg, sizeof(cfg)) != 0)
                break;
            g_last_cfg = cfg;
            g_last_cfg_win = rhdr.window;
            g_have_cfg = 1;
            rem = 0;
        } else if (rhdr.type == MSG_WINDOW_DUMP_ACK && rem == 0) {
            g_got_dump_ack = 1;
            g_dump_ack_win = rhdr.window;
        }
        while (rem > 0) {
            size_t chunk = rem > sizeof(rbuf) ? sizeof(rbuf) : (size_t)rem;
            if (vchan_read_all(vc, rbuf, chunk) != 0)
                return;
            rem -= (uint32_t)chunk;
        }
    }
}

static void drain_vchan_ms(libvchan_t *vc, int ms) {
    int loops = ms / 10;
    if (loops < 1)
        loops = 1;
    for (int i = 0; i < loops; i++) {
        poll_vchan_messages(vc);
        usleep(10000);
    }
    poll_vchan_messages(vc);
}

static int ack_configure_if_needed(libvchan_t *vc, uint32_t wid) {
    if (g_have_cfg && g_last_cfg_win == wid) {
        struct {
            struct msg_hdr hdr;
            struct msg_configure cfg;
        } __attribute__((packed)) pkt;
        pkt.hdr.type = MSG_CONFIGURE;
        pkt.hdr.window = wid;
        pkt.hdr.untrusted_len = sizeof(struct msg_configure);
        pkt.cfg = g_last_cfg;
        g_have_cfg = 0;
        if (vchan_write_all(vc, &pkt, sizeof(pkt)) == 0)
            return 1;
    }
    return 0;
}

static void settle_vchan(libvchan_t *vc, uint32_t wid) {
    for (int round = 0; round < 8; round++) {
        drain_vchan_ms(vc, 100);
        if (!ack_configure_if_needed(vc, wid)) {
            drain_vchan_ms(vc, 120);
            if (!ack_configure_if_needed(vc, wid))
                break;
        }
    }
}

static int paint_green(libvchan_t *vc, uint32_t daemon_ver, uint32_t wid,
                       uint32_t w, uint32_t h, const uint32_t *refs, uint32_t max_pages) {
    if (w == 0 || h == 0)
        return -1;
    uint64_t bytes = (uint64_t)w * (uint64_t)h * 4ULL;
    uint32_t npages = (uint32_t)((bytes + 4095ULL) / 4096ULL);
    if (npages == 0 || npages > max_pages)
        return -1;

    g_got_dump_ack = 0;
    g_dump_ack_win = 0;

    struct msg_hdr hdr = {
        .type = MSG_WINDOW_DUMP,
        .window = wid,
        .untrusted_len = (uint32_t)(sizeof(struct msg_window_dump_hdr) + npages * sizeof(uint32_t))
    };
    struct msg_window_dump_hdr wdh = {
        .type = WINDOW_DUMP_TYPE_GRANT_REFS,
        .width = w,
        .height = h,
        .bpp = 24
    };
    if (vchan_write_all(vc, &hdr, sizeof(hdr)) != 0)
        return -1;
    if (vchan_write_all(vc, &wdh, sizeof(wdh)) != 0)
        return -1;
    if (vchan_write_all(vc, refs, npages * sizeof(uint32_t)) != 0)
        return -1;

    if (daemon_ver >= QUBES_GUID_MIN_MSG_WINDOW_DUMP_ACK) {
        for (int i = 0; i < 150; i++) {
            poll_vchan_messages(vc);
            if (g_got_dump_ack && g_dump_ack_win == wid)
                break;
            usleep(10000);
        }
    } else {
        drain_vchan_ms(vc, 120);
    }
    ack_configure_if_needed(vc, wid);

    struct {
        struct msg_hdr hdr;
        struct msg_shmimage shm;
    } __attribute__((packed)) spkt = {
        .hdr = { .type = MSG_SHMIMAGE, .window = wid, .untrusted_len = sizeof(struct msg_shmimage) },
        .shm = { .x = 0, .y = 0, .width = w, .height = h }
    };
    if (vchan_write_all(vc, &spkt, sizeof(spkt)) != 0)
        return -1;
    drain_vchan_ms(vc, 60);
    ack_configure_if_needed(vc, wid);
    return 0;
}

int main(void) {
    xengntshr_handle *xgs = xengntshr_open(NULL, 0);
    if (!xgs) {
        perror("xengntshr_open");
        return 1;
    }

    libvchan_t *vc = libvchan_server_init(0, 6000, 4096, 4096);
    if (!vc) {
        fprintf(stderr, "libvchan_server_init failed\n");
        xengntshr_close(xgs);
        return 1;
    }
    printf("READY_LISTEN\n");
    fflush(stdout);

    while (libvchan_is_open(vc) == VCHAN_WAITING)
        libvchan_wait(vc);

    uint32_t my_ver = QUBES_GUID_PROTOCOL_VERSION;
    if (vchan_write_all(vc, &my_ver, sizeof(my_ver)) != 0)
        return 1;
    uint32_t daemon_ver = 0;
    struct msg_xconf xconf;
    if (vchan_read_all(vc, &daemon_ver, sizeof(daemon_ver)) != 0)
        return 1;
    if (vchan_read_all(vc, &xconf, sizeof(xconf)) != 0)
        return 1;

    uint32_t max_w = xconf.w > 1280 ? xconf.w : 1280;
    uint32_t max_h = xconf.h > 800 ? xconf.h : 800;
    uint32_t max_pages = (uint32_t)(((uint64_t)max_w * (uint64_t)max_h * 4ULL + 4095ULL) / 4096ULL);
    uint32_t *refs = calloc(max_pages, sizeof(uint32_t));
    if (!refs)
        return 1;
    uint32_t *pages = xengntshr_share_pages(xgs, 0, (int)max_pages, refs, 0);
    if (!pages) {
        perror("xengntshr_share_pages");
        free(refs);
        libvchan_close(vc);
        xengntshr_close(xgs);
        return 1;
    }
    for (size_t i = 0; i < (size_t)max_pages * 1024U; i++)
        pages[i] = 0x0000ff00U;

    printf("CONNECTED proto=%u.%u screen=%ux%u depth=%u pages=%u\n",
           daemon_ver >> 16, daemon_ver & 0xffff, xconf.w, xconf.h, xconf.depth, max_pages);
    fflush(stdout);

    char line[256];
    while (fgets(line, sizeof(line), stdin) != NULL) {
        char cmd[32] = {0};
        if (sscanf(line, "%31s", cmd) != 1)
            continue;

        if (strcmp(cmd, "QUIT") == 0) {
            printf("OK QUIT\n");
            fflush(stdout);
            break;
        } else if (strcmp(cmd, "CREATE") == 0) {
            uint32_t wid = 0, w = 0, h = 0;
            int x = 0, y = 0;
            char title[64] = {0};
            if (sscanf(line, "%*s %i %d %d %u %u %63s", (int *)&wid, &x, &y, &w, &h, title) < 6) {
                printf("ERR CREATE_ARGS\n");
                fflush(stdout);
                continue;
            }
            g_have_cfg = 0;
            struct {
                struct msg_hdr hdr;
                struct msg_create mc;
            } __attribute__((packed)) cpkt = {
                .hdr = { .type = MSG_CREATE, .window = wid, .untrusted_len = sizeof(struct msg_create) },
                .mc = { .x = x, .y = y, .width = w, .height = h, .parent = 0, .override_redirect = 0 }
            };
            vchan_write_all(vc, &cpkt, sizeof(cpkt));

            struct {
                struct msg_hdr hdr;
                struct msg_wmname wmn;
            } __attribute__((packed)) npkt;
            memset(&npkt, 0, sizeof(npkt));
            npkt.hdr.type = MSG_WMNAME;
            npkt.hdr.window = wid;
            npkt.hdr.untrusted_len = sizeof(struct msg_wmname);
            snprintf(npkt.wmn.data, sizeof(npkt.wmn.data), "%s", title);
            vchan_write_all(vc, &npkt, sizeof(npkt));

            paint_green(vc, daemon_ver, wid, w, h, refs, max_pages);

            struct {
                struct msg_hdr hdr;
                struct msg_map_info mi;
            } __attribute__((packed)) mpkt = {
                .hdr = { .type = MSG_MAP, .window = wid, .untrusted_len = sizeof(struct msg_map_info) },
                .mi = { .transient_for = 0, .override_redirect = 0 }
            };
            vchan_write_all(vc, &mpkt, sizeof(mpkt));
            settle_vchan(vc, wid);
            printf("OK CREATE wid=0x%x\n", wid);
            fflush(stdout);
        } else if (strcmp(cmd, "MINIMIZE") == 0) {
            uint32_t wid = 0;
            sscanf(line, "%*s %i", (int *)&wid);
            struct {
                struct msg_hdr hdr;
                struct msg_window_flags fl;
            } __attribute__((packed)) fpkt = {
                .hdr = { .type = MSG_WINDOW_FLAGS, .window = wid, .untrusted_len = sizeof(struct msg_window_flags) },
                .fl = { .flags_set = WINDOW_FLAG_MINIMIZE, .flags_unset = 0 }
            };
            vchan_write_all(vc, &fpkt, sizeof(fpkt));
            drain_vchan_ms(vc, 60);
            printf("OK MINIMIZE wid=0x%x\n", wid);
            fflush(stdout);
        } else if (strcmp(cmd, "FULLSCREEN") == 0) {
            uint32_t wid = 0;
            sscanf(line, "%*s %i", (int *)&wid);
            struct {
                struct msg_hdr hdr;
                struct msg_window_flags fl;
            } __attribute__((packed)) fpkt = {
                .hdr = { .type = MSG_WINDOW_FLAGS, .window = wid, .untrusted_len = sizeof(struct msg_window_flags) },
                .fl = { .flags_set = WINDOW_FLAG_FULLSCREEN, .flags_unset = 0 }
            };
            vchan_write_all(vc, &fpkt, sizeof(fpkt));
            settle_vchan(vc, wid);
            printf("OK FULLSCREEN wid=0x%x\n", wid);
            fflush(stdout);
        } else if (strcmp(cmd, "UNMAP") == 0) {
            uint32_t wid = 0;
            sscanf(line, "%*s %i", (int *)&wid);
            struct msg_hdr uhdr = { .type = MSG_UNMAP, .window = wid, .untrusted_len = 0 };
            vchan_write_all(vc, &uhdr, sizeof(uhdr));
            drain_vchan_ms(vc, 60);
            printf("OK UNMAP wid=0x%x\n", wid);
            fflush(stdout);
        } else if (strcmp(cmd, "MAP") == 0) {
            /* MAP <wid> <override_redirect>: one MSG_MAP */
            uint32_t wid = 0, ovr = 0;
            sscanf(line, "%*s %i %u", (int *)&wid, &ovr);
            struct {
                struct msg_hdr hdr;
                struct msg_map_info mi;
            } __attribute__((packed)) mpkt = {
                .hdr = { .type = MSG_MAP, .window = wid, .untrusted_len = sizeof(struct msg_map_info) },
                .mi = { .transient_for = 0, .override_redirect = ovr }
            };
            vchan_write_all(vc, &mpkt, sizeof(mpkt));
            settle_vchan(vc, wid);
            printf("OK MAP wid=0x%x ovr=%u\n", wid, ovr);
            fflush(stdout);
        } else if (strcmp(cmd, "S09") == 0) {
            uint32_t wid = 0;
            sscanf(line, "%*s %i", (int *)&wid);
            struct {
                struct msg_hdr h_map0;
                struct msg_map_info m0;
                struct msg_hdr h_unmap;
                struct msg_hdr h_map1;
                struct msg_map_info m1;
            } __attribute__((packed)) s09 = {
                .h_map0 = { .type = MSG_MAP, .window = wid, .untrusted_len = sizeof(struct msg_map_info) },
                .m0 = { .transient_for = 0, .override_redirect = 0 },
                .h_unmap = { .type = MSG_UNMAP, .window = wid, .untrusted_len = 0 },
                .h_map1 = { .type = MSG_MAP, .window = wid, .untrusted_len = sizeof(struct msg_map_info) },
                .m1 = { .transient_for = 0, .override_redirect = 1 }
            };
            vchan_write_all(vc, &s09, sizeof(s09));
            settle_vchan(vc, wid);
            printf("OK S09 wid=0x%x\n", wid);
            fflush(stdout);
        } else if (strcmp(cmd, "RACE") == 0) {
            /* RACE <wid> <delay_us>: MSG_MAP (managed), MSG_UNMAP, wait, MSG_MAP with override-redirect
             * directly followed by MSG_CONFIGURE to 0,0 (over the title bar if the window is framed) */
            uint32_t wid = 0;
            int delay_us = 0;
            sscanf(line, "%*s %i %d", (int *)&wid, &delay_us);
            struct {
                struct msg_hdr h_map0;
                struct msg_map_info m0;
                struct msg_hdr h_unmap;
            } __attribute__((packed)) r0 = {
                .h_map0 = { .type = MSG_MAP, .window = wid, .untrusted_len = sizeof(struct msg_map_info) },
                .m0 = { .transient_for = 0, .override_redirect = 0 },
                .h_unmap = { .type = MSG_UNMAP, .window = wid, .untrusted_len = 0 },
            };
            struct {
                struct msg_hdr h_map1;
                struct msg_map_info m1;
                struct msg_hdr h_cfg;
                struct msg_configure cfg;
            } __attribute__((packed)) r1 = {
                .h_map1 = { .type = MSG_MAP, .window = wid, .untrusted_len = sizeof(struct msg_map_info) },
                .m1 = { .transient_for = 0, .override_redirect = 1 },
                .h_cfg = { .type = MSG_CONFIGURE, .window = wid, .untrusted_len = sizeof(struct msg_configure) },
                .cfg = { .x = 0, .y = 0, .width = 400, .height = 300, .override_redirect = 1 }
            };
            vchan_write_all(vc, &r0, sizeof(r0));
            if (delay_us > 0)
                usleep((useconds_t)delay_us);
            vchan_write_all(vc, &r1, sizeof(r1));
            settle_vchan(vc, wid);
            printf("OK RACE wid=0x%x delay_us=%d\n", wid, delay_us);
            fflush(stdout);
        } else if (strcmp(cmd, "CREATEU") == 0) {
            /* CREATEU <wid> <x> <y> <w> <h> <title>: like CREATE, without MSG_MAP */
            uint32_t wid = 0, w = 0, h = 0;
            int x = 0, y = 0;
            char title[64] = {0};
            if (sscanf(line, "%*s %i %d %d %u %u %63s", (int *)&wid, &x, &y, &w, &h, title) < 6) {
                printf("ERR CREATE_ARGS\n");
                fflush(stdout);
                continue;
            }
            g_have_cfg = 0;
            struct {
                struct msg_hdr hdr;
                struct msg_create mc;
            } __attribute__((packed)) cpkt = {
                .hdr = { .type = MSG_CREATE, .window = wid, .untrusted_len = sizeof(struct msg_create) },
                .mc = { .x = x, .y = y, .width = w, .height = h, .parent = 0, .override_redirect = 0 }
            };
            vchan_write_all(vc, &cpkt, sizeof(cpkt));
            struct {
                struct msg_hdr hdr;
                struct msg_wmname wmn;
            } __attribute__((packed)) npkt;
            memset(&npkt, 0, sizeof(npkt));
            npkt.hdr.type = MSG_WMNAME;
            npkt.hdr.window = wid;
            npkt.hdr.untrusted_len = sizeof(struct msg_wmname);
            snprintf(npkt.wmn.data, sizeof(npkt.wmn.data), "%s", title);
            vchan_write_all(vc, &npkt, sizeof(npkt));
            paint_green(vc, daemon_ver, wid, w, h, refs, max_pages);
            printf("OK CREATEU wid=0x%x\n", wid);
            fflush(stdout);
        } else if (strcmp(cmd, "CONFIGURE") == 0) {
            uint32_t wid = 0, w = 0, h = 0, ovr = 0;
            int x = 0, y = 0;
            sscanf(line, "%*s %i %d %d %u %u %u", (int *)&wid, &x, &y, &w, &h, &ovr);
            settle_vchan(vc, wid);
            struct {
                struct msg_hdr hdr;
                struct msg_configure cfg;
            } __attribute__((packed)) cpkt = {
                .hdr = { .type = MSG_CONFIGURE, .window = wid, .untrusted_len = sizeof(struct msg_configure) },
                .cfg = { .x = x, .y = y, .width = w, .height = h, .override_redirect = ovr }
            };
            vchan_write_all(vc, &cpkt, sizeof(cpkt));
            settle_vchan(vc, wid);
            printf("OK CONFIGURE wid=0x%x\n", wid);
            fflush(stdout);
        } else if (strcmp(cmd, "PAINT") == 0) {
            uint32_t wid = 0, w = 0, h = 0;
            sscanf(line, "%*s %i %u %u", (int *)&wid, &w, &h);
            settle_vchan(vc, wid);
            paint_green(vc, daemon_ver, wid, w, h, refs, max_pages);
            printf("OK PAINT wid=0x%x w=%u h=%u\n", wid, w, h);
            fflush(stdout);
        } else if (strcmp(cmd, "SETTLE") == 0) {
            uint32_t wid = 0;
            sscanf(line, "%*s %i", (int *)&wid);
            settle_vchan(vc, wid);
            printf("OK SETTLE wid=0x%x\n", wid);
            fflush(stdout);
        } else if (strcmp(cmd, "DESTROY") == 0) {
            uint32_t wid = 0;
            sscanf(line, "%*s %i", (int *)&wid);
            struct msg_hdr dhdr = { .type = MSG_DESTROY, .window = wid, .untrusted_len = 0 };
            vchan_write_all(vc, &dhdr, sizeof(dhdr));
            drain_vchan_ms(vc, 100);
            g_have_cfg = 0;
            printf("OK DESTROY wid=0x%x\n", wid);
            fflush(stdout);
        }
    }

    libvchan_close(vc);
    xengntshr_unshare(xgs, pages, max_pages);
    free(refs);
    xengntshr_close(xgs);
    return 0;
}
