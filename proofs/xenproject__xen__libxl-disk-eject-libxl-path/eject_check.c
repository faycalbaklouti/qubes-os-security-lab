#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <signal.h>
#include <libxl.h>
#include <libxl_utils.h>

static void on_alarm(int sig) { (void)sig; printf("TIMEOUT\n"); _exit(3); }

int main(int argc, char **argv) {
    if (argc < 3) return 2;
    uint32_t domid = strtoul(argv[1], NULL, 10);
    const char *vdev = argv[2];
    int wait_ev = (argc > 3 && !strcmp(argv[3], "wait"));
    xentoollog_logger_stdiostream *lg = xtl_createlogger_stdiostream(stderr, XTL_ERROR, 0);
    libxl_ctx *ctx = NULL;
    libxl_evgen_disk_eject *evg = NULL;
    libxl_event *ev = NULL;
    setvbuf(stdout, NULL, _IONBF, 0);
    if (libxl_ctx_alloc(&ctx, LIBXL_VERSION, 0, (xentoollog_logger *)lg)) return 1;
    int rc = libxl_evenable_disk_eject(ctx, domid, vdev, 0, &evg);
    printf("evenable(domid=%u, vdev=%s) rc=%d\n", domid, vdev, rc);
    if (rc || !wait_ev) {
        if (evg) libxl_evdisable_disk_eject(ctx, evg);
        libxl_ctx_free(ctx);
        return rc ? 10 : 0;
    }
    printf("WATCH_READY\n");
    signal(SIGALRM, on_alarm);
    alarm(15);
    for (;;) {
        rc = libxl_event_wait(ctx, &ev, LIBXL_EVENTMASK_ALL, 0, 0);
        if (rc) return 1;
        if (ev->type == LIBXL_EVENT_TYPE_DISK_EJECT) break;
        libxl_event_free(ctx, ev);
    }
    libxl_device_disk *d = &ev->u.disk_eject.disk;
    printf("EVENT: domid=%u backend_domid=%u backend=%s vdev=%s is_cdrom=%d\n",
           ev->domid, d->backend_domid, libxl_disk_backend_to_string(d->backend),
           d->vdev ? d->vdev : "(null)", d->is_cdrom);
    libxl_event_free(ctx, ev);
    libxl_evdisable_disk_eject(ctx, evg);
    libxl_ctx_free(ctx);
    return 0;
}
