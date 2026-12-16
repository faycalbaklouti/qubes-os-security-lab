/* gui-fuzz: glue compiled in one translation unit with the unmodified gui-agent/vmside.c.
 * u22_redirect_agent.h is force-included before this file.  main() keeps its Ghandles in a
 * local variable, so the start-up sequence between mkghandles() and the event loop is
 * repeated here statement for statement (u22a_init). */
#define main agent_real_main
#include "vmside.c"
#undef main

#include "u22.h"

static Ghandles ag, ag_saved;

void u22a_init(int argc, char **argv)
{
    int i;

    memset(&ag, 0, sizeof ag);
    ag.x_pid = 424243;
    if (getenv("U22_AGENT_UINPUT")) {
        ag.uinput_fd = open("/dev/null", O_WRONLY);
        ag.created_input_device = 1;
    }
    optind = 1;
    parse_args(&ag, argc, argv);
    ag.clipboard_wipe = getenv("U22_AGENT_WIPE") != NULL;
    ghandles_for_vchan_reinitialize = &ag;

    mkghandles(&ag);
    for (i = 0; i < ScreenCount(ag.display); i++)
        XCompositeRedirectSubwindows(ag.display,
                RootWindow(ag.display, i),
            (ag.composite_redirect_automatic ?
              CompositeRedirectAutomatic :
              CompositeRedirectManual));
    for (i = 0; i < ScreenCount(ag.display); i++)
        XSelectInput(ag.display, RootWindow(ag.display, i),
                SubstructureNotifyMask);
    if (!XDamageQueryExtension(ag.display, &damage_event,
                &damage_error)) {
        perror("XDamageQueryExtension");
        exit(1);
    }
#ifdef U22_AGENT_HAS_CURSORS
    qsort(supported_cursors,
          NUM_SUPPORTED_CURSORS, sizeof(supported_cursors[0]),
          compare_supported_cursors);
    if (XFixesQueryExtension(
            ag.display, &xfixes_event, &xfixes_error)) {
        for (i = 0; i < ScreenCount(ag.display); i++)
            XFixesSelectCursorInput(ag.display, RootWindow(ag.display, i),
                                    XFixesDisplayCursorNotifyMask);
    } else
        fprintf(stderr, "XFixes not available, cursor shape handling off\n");
#endif
    XAutoRepeatOff(ag.display);
    windows_list = list_new();
    embeder_list = list_new();
    XSetErrorHandler(dummy_handler);
    XSetSelectionOwner(ag.display, ag.tray_selection,
            ag.stub_win, CurrentTime);
    if (XGetSelectionOwner(ag.display, ag.tray_selection) ==
            ag.stub_win) {
        XClientMessageEvent ev;
        memset(&ev, 0, sizeof(ev));
        ev.type = ClientMessage;
        ev.send_event = True;
        ev.message_type = XInternAtom(ag.display, "MANAGER", False);
        ev.window = DefaultRootWindow(ag.display);
        ev.format = 32;
        ev.data.l[0] = CurrentTime;
        ev.data.l[1] = ag.tray_selection;
        ev.data.l[2] = ag.stub_win;
        ev.display = ag.display;
        XSendEvent(ev.display, ev.window, False, NoEventMask,
                (XEvent *) & ev);
    }
    ag.vchan = u22_fake_vchan();
    vchan_register_at_eof(u22_at_eof);
    XSync(ag.display, True);
    ag_saved = ag;
}

void u22a_handshake(void)
{
    u22_out_begin(4);
    handshake(&ag);
#ifdef U22_AGENT_XCONF_SEPARATE
    /* 4.3.21: handshake() only negotiates the version; main() then reads struct msg_xconf */
    ag.x_pid = get_xconf_and_run_x(&ag);
#endif
}

/* the body of main()'s loop */
void u22a_messages(void)
{
    while (libvchan_data_ready(ag.vchan))
        handle_message(&ag);
}

int u22a_events(int max)
{
    int n = 0;
    while (n < max && XPending(ag.display)) {
        process_xevent(&ag);
        n++;
    }
    return n;
}

Display *u22a_display(void) { return ag.display; }
Window u22a_stub(void);
Window u22a_stub(void) { return ag.stub_win; }

/* back to the state of a freshly started agent */
void u22a_reset(void)
{
    struct genlist *l, *n;

    for (l = embeder_list->next; l != embeder_list; l = n) {
        n = l->next;
        XDestroyWindow(ag.display, (Window)l->key);
        free(l->data);
        free(l);
    }
    free(embeder_list);
    for (l = windows_list->next; l != windows_list; l = n) {
        n = l->next;
        free(l->data);
        free(l);
    }
    free(windows_list);
    windows_list = list_new();
    embeder_list = list_new();
    free(ag.clipboard_data);
#ifdef U22_AGENT_HAS_IMAGE
    free(ag.incr_data);
    free(ag.incr_send_data);
#endif
    ag = ag_saved;
#ifdef U22_AGENT_HAS_CURSORS
    hashed_cursors = NULL;
    num_hashed_cursors = 0;
#endif
    XSetSelectionOwner(ag.display, XA_PRIMARY, None, CurrentTime);
    XSetSelectionOwner(ag.display, ag.clipboard, None, CurrentTime);
    XDeleteProperty(ag.display, ag.stub_win, ag.qprop);
    XUnmapWindow(ag.display, ag.stub_win);
    XSetInputFocus(ag.display, PointerRoot, RevertToPointerRoot, CurrentTime);
    XSync(ag.display, True);
}
