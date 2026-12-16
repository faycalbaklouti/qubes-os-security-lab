A malicious qube controls every GUI message its agent sends to qubes-guid, so it can draw over the frame and title bar that dom0 draws around the qube's own window. I reproduced this on Qubes OS 4.3.2 with xfwm4: a test program replacing the GUI agent covered the qube name and most of its window's frame without user action. A thin strip of the frame stayed visible at the top. I did not show a fake title bar that names another qube.

qubes-guid allows changing override-redirect of a window that the qube has unmapped, but the window manager can still hold that window in a frame. xfwm4 keeps minimized windows in their frames. If the qube unmaps the window before the window manager handles the MapRequest, XUnmapWindow() has no effect. The window manager can still frame and map the window later. Moves of an override-redirect window bypass the window manager, so the qube can then move its window over its own frame.

qubes-guid now refuses to change override-redirect not only while a window is mapped, but also while it is framed or the window manager may still handle a MapRequest from qubes-guid. It then maps the window as managed. A map without override-redirect stays pending until a MapNotify arrives with the same or a later request serial. This excludes older notifications still in the queue.

If a qube withdraws a window and immediately remaps it with override-redirect while it is still framed, it now opens as a managed window instead of a popup. Remapping 1 s later still gives a popup.

If the qube unmaps a minimized window and the user restores it from the taskbar, the qube then maps it again. That map has no effect and sends no MapNotify. The pending flag stays set until the next map, so the next override-redirect remap is managed too. The remap after that is a popup again.

<details><summary><strong>Testing and verification</strong></summary>

I built RPMs for `main` and this commit from the package spec and installed them in dom0 on Qubes OS 4.3.2 in KVM, first with xfwm4, then i3. On `main`, the qube's window ended up override-redirect inside its frame in every minimized try and in most race tries. With this commit it did so in none, and the window stayed managed with its title bar. With the qube's own GUI agent, normal windows, menus, large override-redirect windows, a tray icon and `xfwm4 --replace` passed the same 13 checks as `main`. I did not test this commit on bare metal, with KDE or other window managers, or with an interface qube other than dom0. Full logs, screenshots and the test kit are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8abb59f5913f2e27279d0884cf280db6c7ec0003/proofs/QubesOS__qubes-gui-daemon__193-r3/README.md).

</details>

<details><summary>Decisive log lines</summary>

`final` is this commit. Earlier runs of the same test used bare metal (run 1) and the virtual machine with i3 (run 3).

```text
[main] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 5/5
[main] SUMMARY race: framed+override-redirect (BAD) 88/105
[main-i3] SUMMARY race: framed+override-redirect (BAD) 101/105
[main-again] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 5/5
[main-again] SUMMARY race: framed+override-redirect (BAD) 30/30
[final] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 0/5
[final] SUMMARY race: framed+override-redirect (BAD) 0/105
[final-i3] SUMMARY race: framed+override-redirect (BAD) 0/105
```

Screenshots of the minimized case: [`main`](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/8abb59f5913f2e27279d0884cf280db6c7ec0003/proofs/QubesOS__qubes-gui-daemon__193-r3/screenshots/main-minimized-then-override-redirect.png), [this commit](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/8abb59f5913f2e27279d0884cf280db6c7ec0003/proofs/QubesOS__qubes-gui-daemon__193-r3/screenshots/this-commit-minimized-then-override-redirect.png).

</details>

Fixes QubesOS/qubes-issues#11351

Written with AI assistance: AI models found the bug by reading the code, wrote the patch, the test programs and this text, built the packages and ran the tests, with nothing checked by hand.
