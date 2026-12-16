A malicious qube controls every GUI message its agent sends to qubes-guid, so it can draw over the frame and title bar that dom0 draws around the qube's own window. I reproduced this on Qubes OS 4.3.2 with xfwm4: a test program that replaced the GUI agent covered the qube name and most of the frame of its window, with no user action. A thin strip at the top of the frame stayed visible. I did not show a fake title bar that names another qube.

qubes-guid allows changing override-redirect of a window that the qube has unmapped, but the window manager can still hold that window in a frame. For example, xfwm4 keeps a minimized window in its frame. If the qube unmaps the window before the window manager handles the MapRequest, XUnmapWindow() has no effect. The window manager can still frame and map the window later. Moves of an override-redirect window bypass the window manager, so the qube can then move its window over its own frame.

qubes-guid already keeps override-redirect unchanged while a window is mapped. As you suggested, this change does the same while the window is in a frame, or while the window manager may still handle a MapRequest from qubes-guid. qubes-guid then maps the window as a managed window. After XMapWindow() of a window without override-redirect, the map counts as pending until a MapNotify with the serial of that request or a later one arrives. An older MapNotify may still be queued, so it compares request serials.

Two behaviours change. Sometimes a qube withdraws a window and maps it again with override-redirect right away, while the window manager still holds it in its frame. That window now comes up as a managed window instead of a popup. I saw this with a real X client under the qube's own GUI agent, too. If the remap comes 1 s later, the window is still a popup.

The other case: the qube unmaps a window while it is minimized, the user restores it from the taskbar, and the qube then maps it. That map has no effect and sends no MapNotify, so the pending flag stays set until the next map, and the next override-redirect remap of that window is managed too. The remap after that is a popup again.

<details><summary><strong>Testing and verification</strong></summary>

I built RPMs of `main` and of this commit from the package spec and installed them in dom0 on Qubes OS 4.3.2 in a KVM virtual machine, with xfwm4 and then with i3. On `main`, the qube's window ended up override-redirect inside its frame in every minimized try and in most race tries. With this commit it did so in none, and the window stayed managed with its title bar. With the qube's own GUI agent, normal windows, menus, large override-redirect windows, a tray icon and `xfwm4 --replace` passed the same 13 checks as `main`. I did not run this commit on bare metal, and I did not test KDE, other window managers, or an interface qube other than dom0. Full logs, screenshots and the test kit are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/proofs/QubesOS__qubes-gui-daemon__193-r3/README.md).

</details>

<details><summary>Decisive log lines</summary>

`final` is this commit. Runs 1 and 3 are from earlier runs of the same test: run 1 on bare metal, run 3 in the virtual machine with i3.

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

Screenshots of the minimized case: [`main`](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/main/proofs/QubesOS__qubes-gui-daemon__193-r3/screenshots/main-minimized-then-override-redirect.png), [this commit](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/main/proofs/QubesOS__qubes-gui-daemon__193-r3/screenshots/this-commit-minimized-then-override-redirect.png).

</details>

Fixes QubesOS/qubes-issues#11351

Written with AI assistance: AI models found the bug by reading the code, wrote the patch, the test programs and this text, built the packages and ran the tests, with nothing checked by hand.
