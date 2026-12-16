/* gui-fuzz fuzz harness: interface between the runtime (u22_rt.c, never sees the redirect
 * header) and the glue that is compiled together with the code under test. */
#ifndef U22_H
#define U22_H
#include <stdint.h>
#include <stddef.h>
#include <setjmp.h>
#include <X11/Xlib.h>

extern sigjmp_buf u22_top;       /* back to the fuzz driver: the daemon "process" ended */
extern sigjmp_buf u22_xerr;      /* back into our X error handler wrapper */
extern int u22_in_target;        /* 1 while code under test runs for an input */
extern int u22_in_xerr;          /* 1 while the X error handler of the code under test runs */
extern int u22_x_fatal_pending;  /* code under test called exit() from its X error handler */
extern int u22_faithful;         /* replay mode: exit() really ends the process */

void u22_check_fatal(void);      /* ends the input if u22_x_fatal_pending (safe points only) */
void *u22_fake_vchan(void);
void u22_out_begin(unsigned prefix_len);
void u22_at_eof(void);

/* glue (daemon side) */
void u22g_init(int argc, char **argv, int in_dom0);
void u22g_handshake(void);
void u22g_messages(void);
int u22g_events(int max);
void u22g_flush(void);
void u22g_reload(void);
void u22g_reset(void);
Display *u22g_display(void);
unsigned u22g_window_count(void);
int u22g_window(unsigned idx, Window *local, int *x, int *y, unsigned *w, unsigned *h,
                int *mapped, int *docked);
unsigned u22g_proto(void);
int u22g_clipboard_requested(void);

/* glue (agent side) */
void u22a_init(int argc, char **argv);
void u22a_handshake(void);
void u22a_messages(void);
int u22a_events(int max);
void u22a_reset(void);
Display *u22a_display(void);
#endif
