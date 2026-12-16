A malicious qube controls every GUI message its agent sends to qubes-guid and can draw over its own window's frame and title bar drawn by dom0. On Qubes OS 4.3.2 with xfwm4, the qube covered its name and most of the frame without user action. A thin strip at the top of the frame stayed visible.

qubes-guid allows changing override-redirect after the qube unmaps a window, even if it remains framed, as minimized windows do under xfwm4. If the qube unmaps the window before the window manager handles the MapRequest, XUnmapWindow() has no effect and the manager can still frame and map it later. Moves of an override-redirect window bypass the window manager, so the qube can then move its window over its own frame.

qubes-guid now keeps override-redirect unchanged while a window is mapped, framed or awaiting a possible response to its MapRequest. qubes-guid then maps the window as a managed window. Since an older MapNotify may still be queued, the map stays pending until a MapNotify carries that request's serial or a later one. 

If the qube withdraws a window and immediately remaps it with override-redirect while it is still framed, it now opens as a managed window instead of a popup. The following remap gives a popup again.

Please check what happens when the user restores from the taskbar a window the qube unmapped while minimized. If the qube then maps it, the map has no effect and sends no MapNotify. The pending flag stays set until the next map, so the next override-redirect remap is managed too.

<details><summary><strong>Testing and verification</strong></summary>

I installed RPMs of `main` and of this commit in dom0 on Qubes OS 4.3.2, on bare metal with xfwm4 and in a KVM virtual machine. In a throwaway qube, a test program took the place of the GUI agent. On `main`, an override-redirect window remained inside a frame in 5/5 minimized tries and 88/105 races with xfwm4, and 101/105 races with i3. With this commit, none did. With this commit and the qube's own GUI agent, an xterm and a zenity dialog are managed, menus and other override-redirect popups still map on the root window, screen-sized ones lose override-redirect, and a tray icon docks. I did not test KDE, other window managers, or an interface qube other than dom0. The full logs, the test kit and the screenshots ([main](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/main/proofs/QubesOS__qubes-gui-daemon__193-r2/screenshots/main-minimized-then-override-redirect.png), [this commit](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/main/proofs/QubesOS__qubes-gui-daemon__193-r2/screenshots/this-commit-minimized-then-override-redirect.png)) are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/proofs/QubesOS__qubes-gui-daemon__193-r2/README.md).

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

Fixes QubesOS/qubes-issues#11351

Written with AI assistance: AI models found the bug by reading the code, wrote the patch, the test programs and this text, built the packages and ran the tests, with nothing checked by hand.
