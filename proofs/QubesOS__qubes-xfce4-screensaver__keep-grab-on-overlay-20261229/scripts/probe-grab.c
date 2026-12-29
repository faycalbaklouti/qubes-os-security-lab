/*
 * Print whether another client holds the keyboard and pointer grabs: a grab
 * request fails with AlreadyGrabbed while they are held.
 */
#include <stdio.h>
#include <X11/Xlib.h>

static const char *status_name (int status) {
    return status == GrabSuccess ? "GrabSuccess" : status == AlreadyGrabbed ? "AlreadyGrabbed" : "other";
}

int main (void) {
    Display *dpy = XOpenDisplay (NULL);
    Window root;
    int kbd, ptr;

    if (dpy == NULL) {
        fprintf (stderr, "cannot open display\n");
        return 2;
    }
    root = DefaultRootWindow (dpy);
    kbd = XGrabKeyboard (dpy, root, False, GrabModeAsync, GrabModeAsync, CurrentTime);
    ptr = XGrabPointer (dpy, root, False, ButtonPressMask, GrabModeAsync, GrabModeAsync,
                        None, None, CurrentTime);
    printf ("probe_kbd=%s probe_ptr=%s\n", status_name (kbd), status_name (ptr));
    XCloseDisplay (dpy);
    return 0;
}
