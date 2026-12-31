/* Builds the real handle_window_flags() of qubes-gui and feeds it
 * _NET_WM_STATE properties. Xlib hands out buffers of exactly the returned
 * size, so AddressSanitizer sees every overflow.
 *
 * Expected: base FAIL, fixed PASS. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <X11/Xlib.h>
#include <X11/Xatom.h>
#include <qubes-gui-protocol.h>
#include "harness.h"

typedef struct {
    Display *display;
    Atom net_wm_state;
    Atom wm_state_fullscreen;
    Atom wm_state_demands_attention;
    Atom wm_state_hidden;
    void *vchan;
} Ghandles;

#define XGetWindowProperty mock_XGetWindowProperty
#define XChangeProperty mock_XChangeProperty
#define XFree free

static Ghandles g;
static struct msg_window_flags harness_message;
/* the property the "X server" holds for the window */
static Atom prop_type;
static int prop_format;
static unsigned long prop_items;
static Atom prop_atoms[64];
/* what handle_window_flags() wrote back */
static int stored;
static unsigned long stored_items;
static Atom stored_atoms[64];

static void read_data(void *vchan, char *buf, int size)
{
    (void) vchan;
    memcpy(buf, &harness_message, size);
}

static int mock_XGetWindowProperty(Display *d, Window w, Atom prop,
        long offset, long length, Bool del, Atom req_type, Atom *act_type,
        int *act_fmt, unsigned long *nitems, unsigned long *bytes_left,
        unsigned char **data)
{
    /* like Xlib, a format 32 item takes four bytes on the wire and a long in
     * memory */
    size_t wire_size = prop_format / 8;
    size_t item_size = prop_format == 32 ? sizeof(long) : 1;
    unsigned long n = prop_items;

    (void) d; (void) w; (void) prop; (void) offset; (void) del;
    (void) req_type;
    /* return at most length 32-bit units of data */
    if (n * wire_size > (size_t) length * 4)
        n = (size_t) length * 4 / wire_size;
    *act_type = prop_type;
    *act_fmt = prop_format;
    *nitems = n;
    *bytes_left = 0;
    *data = NULL;
    if (n) {
        *data = malloc(n * item_size);
        if (prop_format == 32)
            memcpy(*data, prop_atoms, n * item_size);
        else
            memset(*data, 0x41, n * item_size);
    }
    return Success;
}

static int mock_XChangeProperty(Display *d, Window w, Atom prop, Atom type,
        int format, int mode, const unsigned char *data, int nelements)
{
    (void) d; (void) w; (void) prop; (void) type; (void) mode;
    stored++;
    stored_items = nelements;
    if (format == 32 && nelements <= 64)
        memcpy(stored_atoms, data, nelements * sizeof(Atom));
    return 0;
}

#include "flags_from_atom.inc"
#include "handle_window_flags.inc"

static void setup(unsigned long unrelated_atoms, uint32_t set, uint32_t unset)
{
    unsigned long i;

    memset(&g, 0, sizeof(g));
    g.net_wm_state = 300;
    g.wm_state_fullscreen = 301;
    g.wm_state_demands_attention = 302;
    g.wm_state_hidden = 303;
    prop_type = XA_ATOM;
    prop_format = 32;
    prop_items = unrelated_atoms;
    for (i = 0; i < unrelated_atoms; i++)
        prop_atoms[i] = 1000 + i;
    stored = 0;
    harness_message.flags_set = set;
    harness_message.flags_unset = unset;
}

static void case_ten_atoms_three_flags(void)
{
    setup(10, WINDOW_FLAG_FULLSCREEN | WINDOW_FLAG_DEMANDS_ATTENTION |
            WINDOW_FLAG_MINIMIZE, 0);
    handle_window_flags(&g, 1);
    CHECK(stored == 1, "property written %d times", stored);
    CHECK(stored_items == 13, "%lu atoms written, expected 13", stored_items);
}

static void case_property_in_format_8(void)
{
    setup(40, WINDOW_FLAG_FULLSCREEN, 0);
    prop_format = 8;
    prop_type = XA_ATOM;
    handle_window_flags(&g, 1);
    CHECK(stored == 1 && stored_items == 1,
          "wrong data was kept: %lu atoms written", stored_items);
    CHECK(stored_atoms[0] == g.wm_state_fullscreen, "fullscreen atom is missing");
}

static void case_property_of_wrong_type(void)
{
    setup(3, WINDOW_FLAG_FULLSCREEN, 0);
    prop_type = XA_CARDINAL;
    handle_window_flags(&g, 1);
    CHECK(stored == 1 && stored_items == 1,
          "wrong data was kept: %lu atoms written", stored_items);
}

static void case_no_property(void)
{
    setup(0, WINDOW_FLAG_FULLSCREEN, 0);
    prop_type = None;
    prop_format = 0;
    handle_window_flags(&g, 1);
    CHECK(stored == 1 && stored_items == 1 &&
          stored_atoms[0] == g.wm_state_fullscreen,
          "fullscreen was not set on a window without _NET_WM_STATE");
}

static void case_unset_keeps_other_atoms(void)
{
    setup(2, 0, WINDOW_FLAG_FULLSCREEN);
    prop_atoms[1] = g.wm_state_fullscreen;
    handle_window_flags(&g, 1);
    CHECK(stored == 1 && stored_items == 1 && stored_atoms[0] == 1000,
          "unset did not remove only the fullscreen atom");
}

int main(void)
{
    int failed = 0;

    failed |= run_case("ten atoms and three flags fit", case_ten_atoms_three_flags);
    failed |= run_case("a format 8 property is ignored", case_property_in_format_8);
    failed |= run_case("a property of another type is ignored", case_property_of_wrong_type);
    failed |= run_case("a window without the property gets the flag", case_no_property);
    failed |= run_case("unset removes only the named flag", case_unset_keeps_other_atoms);
    return failed;
}
