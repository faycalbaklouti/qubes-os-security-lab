A malicious qube controls every GUI message its agent sends to qubes-guid, so it can draw over the frame and title bar that dom0 draws around the qube's own window. On Qubes OS 4.3.2 with xfwm4, a test program replacing the GUI agent covered the qube name and most of its window's frame without user action. A thin strip of the frame stayed visible at the top. I did not show a fake title bar that names another qube.

qubes-guid allows changing override-redirect of a window that the qube has unmapped, but the window manager can still hold that window in a frame. xfwm4 keeps minimized windows in their frames. If the qube unmaps the window before the window manager handles the MapRequest, XUnmapWindow() has no effect. The window manager can still frame and map the window later. Moves of an override-redirect window bypass the window manager, so the qube can then move its window over its own frame.

qubes-guid now refuses to change override-redirect not only while a window is mapped, but also while it is framed or the window manager may still handle a MapRequest from qubes-guid. It then maps the window as managed. A map without override-redirect stays pending until a MapNotify arrives with the same or a later request serial. This excludes older notifications still in the queue.

If a qube withdraws a window and immediately remaps it with override-redirect while it is still framed, it now opens as a managed window instead of a popup. A real X client using the qube's own GUI agent behaved the same way. Remapping 1 s later still gives a popup.

If the qube unmaps a minimized window and the user restores it from the taskbar, the qube may map it again. That map has no effect and sends no MapNotify. The pending flag stays set until the next map, so the next override-redirect remap is managed too. The remap after that is a popup again.

[collapsed: Testing and verification]

[collapsed: Decisive log lines]

Fixes QubesOS/qubes-issues#11351

Written with AI assistance: AI models found the bug by reading the code, wrote the patch, the test programs and this text, built the packages and ran the tests, with nothing checked by hand.
