# qubes-gui-daemon: where the screen locker check runs (main 4d8c2519, read 16 Dec 2026)

Permalink: https://github.com/QubesOS/qubes-gui-daemon/blob/4d8c2519ec7037d4cf7199404505418d343e401d/gui-daemon/xside.c#L3760-L3874

restack_windows() is called only from handle_map(), the handler of the qube's MSG_MAP for an override-redirect window. It moves the newly mapped qube popup below a mapped override-redirect dom0 window whose class matches a screensaver name (should_keep_on_top(), default name xscreensaver). Nothing calls it when a dom0 window appears later.

```c
/* Move a newly mapped override_redirect window below windows that need to be
 * kept on top, i.e. screen lockers. Returns new index (-1 == top of all) */
static int restack_windows(Ghandles *g, struct windowdata *vm_window)
...
        /* force window update to draw colorful frame, even when VM have not
         * sent any content yet */
        do_shm_update(g, vm_window, 0, 0, vm_window->width, vm_window->height);
        if (restack_windows(g, vm_window) == -1) {
            // Ensure override redirect window is raised after mapping
            // But only if no screensaver is active
            XRaiseWindow(g->display, vm_window->local_winid);
        }
        XFlush(g->display);  // Ensure redraw and raise takes effect immediately
```

`grep -n restack_windows gui-daemon/*.c` at 4d8c2519 finds three lines: the definition (3762), a log message inside it (3801) and the one call, in handle_map() (3869). The same handle_map() code draws the coloured frame of the qube on the popup (do_shm_update, comment "draw colorful frame").
