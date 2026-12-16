/* gui-fuzz: glue compiled in one translation unit with the unmodified gui-daemon/xside.c,
 * so the daemon's static functions (handle_message, process_xevent, mkghandles, ...) can be
 * driven directly.  u22_redirect.h is force-included before this file. */
#define main guid_real_main
#include "xside.c"
#undef main

#include "u22.h"

void u22_diag(const char *fmt, ...);

static Ghandles u22g_saved;

/* The daemon's X error handler calls exit(1) for every error it does not ignore.  Leaving
 * Xlib with longjmp from inside an error handler corrupts Xlib's reply bookkeeping, so the
 * exit is caught here, remembered, and taken at the next point outside Xlib
 * (u22_check_fatal).  In replay mode (U22_FAITHFUL=1) the daemon's own handler is installed
 * and exit() really ends the process. */
static int u22g_xerror(Display *dpy, XErrorEvent *ev)
{
    if (dpy != ghandles.display || !u22_in_target)
        return 0;
    if (sigsetjmp(u22_xerr, 0) == 0) {
        u22_in_xerr = 1;
        x11_error_handler(dpy, ev);
        u22_in_xerr = 0;
        return 0;
    }
    u22_in_xerr = 0;
    u22_x_fatal_pending = 1;
    return 0;
}

static int u22g_xioerror(Display *dpy)
{
    (void)dpy;
    u22_diag("U22-XSERVER-LOST: X connection broke (X server crashed or closed)\n");
    abort();
}

void u22g_init(int argc, char **argv, int in_dom0)
{
    char shmid_filename[SHMID_FILENAME_LEN];
    char *display_str;
    int display_num;

    /* same order as main() */
    load_default_config_values(&ghandles);
    parse_cmdline_config_path(&ghandles, argc, argv);
    parse_config(&ghandles);
    parse_cmdline(&ghandles, argc, argv);
    TAILQ_INIT(&(ghandles.ebuf_head));

    display_str = getenv("DISPLAY");
    if (!display_str || sscanf(display_str, ":%d", &display_num) != 1) {
        fprintf(stderr, "u22: bad DISPLAY\n");
        exit(1);
    }
    snprintf(shmid_filename, SHMID_FILENAME_LEN, SHMID_FILENAME_PREFIX "%d", display_num);
    int f = open(shmid_filename, O_RDWR|O_NOCTTY|O_NOFOLLOW|O_CLOEXEC);
    if (f < 0) {
        fprintf(stderr, "u22: missing %s; X is not running with shmoverride\n", shmid_filename);
        exit(1);
    }
    ghandles.shm_args = mmap(NULL, SHM_ARGS_SIZE, PROT_READ|PROT_WRITE, MAP_SHARED_VALIDATE, f, 0);
    if (ghandles.shm_args == MAP_FAILED) {
        perror("u22: mmap shm_args");
        exit(1);
    }
    if (chdir("/run/qubes")) {
        perror("chdir /run/qubes");
        exit(1);
    }
    mkghandles(&ghandles);
    if (u22_faithful)
        XSetErrorHandler(x11_error_handler);
    else
        XSetErrorHandler(u22g_xerror);
    default_x11_io_error_handler = XSetIOErrorHandler(u22g_xioerror);
    double_buffer_init();
    ghandles.vchan = u22_fake_vchan();
    ghandles.in_dom0 = in_dom0;
    vchan_register_at_eof(u22_at_eof);
    XSync(ghandles.display, False);
    u22g_saved = ghandles;
}

void u22g_handshake(void)
{
    get_protocol_version(&ghandles);
    u22_out_begin(ghandles.protocol_version >= QUBES_GUID_MIN_BIDIRECTIONAL_NEGOTIATION_VERSION ? 20 : 16);
    send_xconf(&ghandles);
}

/* the body of main()'s loop, split in two so the driver decides the interleaving */
void u22g_messages(void)
{
    while (libvchan_data_ready(ghandles.vchan) >= (int)sizeof(struct msg_hdr))
        handle_message(&ghandles);
}

int u22g_events(int max)
{
    int n = 0;
    if (ghandles.reload_requested) {
        reload(&ghandles);
        ghandles.reload_requested = 0;
    }
    while (n < max && XPending(ghandles.display)) {
        u22_check_fatal();
        process_xevent(&ghandles);
        n++;
    }
    u22_check_fatal();
    if (ghandles.ebuf_max_delay > 0)
        ebuf_release_xevents(&ghandles);
    return n;
}

void u22g_flush(void)
{
    write_data(ghandles.vchan, NULL, 0);
}

void u22g_reload(void)
{
    ghandles.reload_requested = 1;
}

/* Put the daemon back into its just-started state: what a fresh process would have. */
void u22g_reset(void)
{
    struct genlist *l, *n;
    struct ebuf_entry *e;

    for (l = ghandles.remote2local->next; l != ghandles.remote2local; l = n) {
        struct windowdata *w = l->data;
        n = l->next;
        if (w) {
            if (w->local_winid)
                XDestroyWindow(ghandles.display, w->local_winid);
            if (w->shmseg != QUBES_NO_SHM_SEGMENT)
                xcb_shm_detach(ghandles.cb_connection, w->shmseg);
            free(w);
        }
        free(l);
    }
    free(ghandles.remote2local);
    for (l = ghandles.wid2windowdata->next; l != ghandles.wid2windowdata; l = n) {
        n = l->next;
        free(l);
    }
    free(ghandles.wid2windowdata);
    while ((e = TAILQ_FIRST(&ghandles.ebuf_head))) {
        TAILQ_REMOVE(&ghandles.ebuf_head, e, entries);
        free(e);
    }
    ghandles = u22g_saved;
    ghandles.remote2local = list_new();
    ghandles.wid2windowdata = list_new();
    TAILQ_INIT(&ghandles.ebuf_head);
    double_buffer_substract(double_buffer_datacount());
    flock(ghandles.inter_appviewer_lock_fd, LOCK_UN);
    umask(0077);
    XSync(ghandles.display, True);
}

Display *u22g_display(void) { return ghandles.display; }
unsigned u22g_proto(void) { return ghandles.protocol_version; }
int u22g_clipboard_requested(void) { return ghandles.clipboard_requested; }

unsigned u22g_window_count(void)
{
    unsigned c = 0;
    struct genlist *l;
    for (l = ghandles.wid2windowdata->next; l != ghandles.wid2windowdata; l = l->next)
        c++;
    return c;
}

int u22g_window(unsigned idx, Window *local, int *x, int *y, unsigned *w, unsigned *h,
                int *mapped, int *docked)
{
    struct genlist *l;
    for (l = ghandles.wid2windowdata->next; l != ghandles.wid2windowdata; l = l->next) {
        if (idx-- == 0) {
            struct windowdata *d = l->data;
            *local = d->local_winid;
            *x = d->x; *y = d->y; *w = d->width; *h = d->height;
            *mapped = d->is_mapped; *docked = d->is_docked;
            return 1;
        }
    }
    return 0;
}
