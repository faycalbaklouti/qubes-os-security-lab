A malicious qube, which controls every GUI message its agent sends to qubes-guid, can draw over the frame and the title bar that dom0 draws around its own window. On Qubes OS 4.3.2 with xfwm4, a test program that replaced the GUI agent covered the qube name and most of the frame, with no user action. A thin strip at the top of the frame stayed visible ([main](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/main/proofs/QubesOS__qubes-gui-daemon__193-r2/screenshots/main-minimized-then-override-redirect.png), [this commit](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/main/proofs/QubesOS__qubes-gui-daemon__193-r2/screenshots/this-commit-minimized-then-override-redirect.png)).

qubes-guid allows changing override-redirect of a window that the qube has unmapped, but the window manager can still hold that window in a frame. For example, xfwm4 keeps a minimized window in its frame. If the qube unmaps the window before the window manager handles the MapRequest, XUnmapWindow() has no effect. The window manager can still frame and map the window later. Moves of an override-redirect window bypass the window manager, so the qube can then move its window over its own frame.

As you suggested, qubes-guid now keeps override-redirect unchanged while the window is in a frame (`local_frame_winid`), or while the window manager may still handle a MapRequest from qubes-guid (`map_request_pending`). That is in addition to the existing check for mapped windows. qubes-guid then maps the window as a managed window. The map counts as pending until a MapNotify arrives with the serial of that request or a later one. An older MapNotify may still be queued, so it compares request serials. A window that gets too big still loses override-redirect.

One behaviour change: suppose the qube withdraws a window and maps it again with override-redirect at once, while the window manager still holds it in its frame. The window now comes up as a managed window instead of a popup. The remap after that gives a popup again.

Please check one case of the pending flag. The user may restore from the taskbar a window that the qube unmapped while it was minimized. If the qube then maps that window, the map has no effect, so no MapNotify arrives. The flag then stays set until the next map, so the next override-redirect remap is managed too.

Fixes QubesOS/qubes-issues#11351

<details><summary><strong>Testing and verification</strong></summary>

I installed RPMs of `main` and of this commit in dom0 on Qubes OS 4.3.2, on bare metal with xfwm4 and in a KVM virtual machine. In a throwaway qube, a test program took the place of the GUI agent. On `main`, the window ended up override-redirect inside a frame in 5 of 5 minimized tries. With xfwm4 it did so in 88 of 105 race tries, and with i3 in 101 of 105. With this commit it did so in none of them. With this commit and the qube's own GUI agent, an xterm and a zenity dialog are managed, menus and other override-redirect popups still map on the root window, screen-sized ones lose override-redirect, and a tray icon docks. I did not test KDE, other window managers, or an interface qube other than dom0. The full logs, the test kit and the screenshots are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/proofs/QubesOS__qubes-gui-daemon__193-r2/README.md).

</details>

<details><summary>Decisive lines from the logs</summary>

`final` is this commit.

```text
[main] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 5/5
[main] SUMMARY race: framed+override-redirect (BAD) 88/105
[final] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 0/5
[final] SUMMARY race: framed+override-redirect (BAD) 0/105
[main-i3] SUMMARY race: framed+override-redirect (BAD) 101/105
[final-i3] SUMMARY race: framed+override-redirect (BAD) 0/105
```

</details>

AI models found the bug by reading the code, wrote the patch, the test programs and this text, built the packages, and ran the tests. Nothing was checked by hand. The proof page lists the model used for each step.
