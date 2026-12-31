/* Builds the real handle_wmflags() of qubes-guid for a mapped window and
 * records the requests it sends to the window manager.
 *
 * Expected: base FAIL, fixed PASS. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include <X11/Xatom.h>
#include "xside.h"
#include "harness.h"

#define XSendEvent mock_XSendEvent
#define XIconifyWindow mock_XIconifyWindow
#define read_struct(vchan, dest) ((void) (vchan), (dest) = harness_message)
#define VERIFY(x) do if (!(x) && ask_whether_verify_failed(g, #x)) return; while (0)

static Ghandles g;
static struct windowdata vm_window;
static struct msg_window_flags harness_message;
static int sent;
static long sent_op[4], sent_atom[4];

static int ask_whether_verify_failed(Ghandles *gh, const char *cond)
{
    (void) gh;
    fprintf(stderr, "VERIFY failed: %s\n", cond);
    return 1;
}

static int mock_XSendEvent(Display *d, Window w, Bool propagate, long mask,
        XEvent *ev)
{
    (void) d; (void) w; (void) propagate; (void) mask;
    if (sent < 4) {
        sent_op[sent] = ev->xclient.data.l[0];
        sent_atom[sent] = ev->xclient.data.l[1];
    }
    sent++;
    return 1;
}

static int mock_XIconifyWindow(Display *d, Window w, int screen)
{
    (void) d; (void) w; (void) screen;
    return 1;
}

#include "handle_wmflags.inc"

static void send_flags(uint32_t set, uint32_t unset)
{
    memset(&g, 0, sizeof(g));
    memset(&vm_window, 0, sizeof(vm_window));
    g.wm_state = 200;
    g.wm_state_fullscreen = 201;
    g.wm_state_demands_attention = 202;
    g.allow_fullscreen = 1;
    vm_window.is_mapped = 1;
    harness_message.flags_set = set;
    harness_message.flags_unset = unset;
    sent = 0;
    handle_wmflags(&g, &vm_window);
}

static void case_unset_demands_attention(void)
{
    send_flags(0, WINDOW_FLAG_DEMANDS_ATTENTION);
    CHECK(sent == 1, "%d requests sent, expected 1", sent);
    CHECK(sent_op[0] == 0 && sent_atom[0] == (long) g.wm_state_demands_attention,
          "request is op %ld atom %ld, expected op 0 for the attention atom",
          sent_op[0], sent_atom[0]);
}

static void case_set_demands_attention(void)
{
    send_flags(WINDOW_FLAG_DEMANDS_ATTENTION, 0);
    CHECK(sent == 1, "%d requests sent, expected 1", sent);
    CHECK(sent_op[0] == 1 && sent_atom[0] == (long) g.wm_state_demands_attention,
          "request is op %ld atom %ld, expected op 1 for the attention atom",
          sent_op[0], sent_atom[0]);
}

static void case_unset_fullscreen(void)
{
    send_flags(0, WINDOW_FLAG_FULLSCREEN);
    CHECK(sent == 1, "%d requests sent, expected 1", sent);
    CHECK(sent_op[0] == 0 && sent_atom[0] == (long) g.wm_state_fullscreen,
          "request is op %ld atom %ld, expected op 0 for the fullscreen atom",
          sent_op[0], sent_atom[0]);
}

static void case_no_change(void)
{
    send_flags(0, 0);
    CHECK(sent == 0, "%d requests sent, expected none", sent);
}

int main(void)
{
    int failed = 0;

    failed |= run_case("unset DEMANDS_ATTENTION reaches the window manager",
            case_unset_demands_attention);
    failed |= run_case("set DEMANDS_ATTENTION still works",
            case_set_demands_attention);
    failed |= run_case("unset fullscreen still works", case_unset_fullscreen);
    failed |= run_case("no flags sends nothing", case_no_change);
    return failed;
}
