A malicious qube can cover the qube name in the title bar of its own window, and most of the colored frame that dom0 draws around it, with its own pixels. Security grounds: the qube controls the GUI messages its agent sends, and dom0 draws the frame and title bar to show which qube owns a window. I observed it on Qubes OS 4.3.2 with the default xfwm4 desktop, without any user action.

qubes-guid lets the qube turn on override-redirect for a window that the window manager still holds in a frame, or may still frame for a pending map request. Examples are a minimized window in xfwm4, and a window that the qube unmaps before the window manager has handled its MapRequest. Moves of an override-redirect window bypass the window manager, so the window can then move over its own frame.

Keep override-redirect unchanged while the window manager holds the window in a frame or may still handle a pending map request from qubes-guid, as for a mapped window. qubes-guid then maps the window as a managed window. It tracks the pending request by its serial, so that a MapNotify generated before the X server processed that request can't clear it.

Two kinds of remap with override-redirect now give a managed window instead of a popup. The first is a window that the qube withdraws and maps again at once, while the window manager still holds it in its frame. The second is the next remap of a window that the user restored from the taskbar after the qube unmapped it while it was minimized. The qube's own map of that restored window has no effect, so the X server sends no MapNotify and the pending flag stays set until the next map. In both cases the remap after that gives a popup again.

<details><summary><strong>Testing and verification</strong></summary>

I built RPMs of `main` and of this branch from the package spec in a Fedora 41 container: `make all` with `-Werror` has no warnings, and black finds nothing to change. The commit here differs from the built one only in its message, and both have tree `1310f3d9`. Each run installed the RPMs in dom0 in place of the stock 4.3.20 packages and put the stock packages back at the end, with `rpm -V` clean. A test program in a throwaway qube took the place of its GUI agent and sent the message sequences, and the X state of the window was read after each try.

| Tries ending with an override-redirect window inside a frame | stock 4.3.20 | `main` | this commit |
|---|---|---|---|
| xfwm4 on bare metal: a minimized window mapped again with override-redirect (5 tries) | 5 | 5 | 0 |
| xfwm4 on bare metal: map, unmap, map with override-redirect, 7 delays (105 tries) | 87 | 88 | 0 |
| i3 4.25.1 in a KVM virtual machine: the same race (105 tries) | not tested | 101 | 0 |

With this commit every race try ends with a managed window, because its first map request still counts as pending. On `main` with xfwm4, the 15 tries without a wait gave a popup. In the virtual machine, `main` installed again after this commit still failed 5 of 5 minimized tries and 30 of 30 races.

The two compatibility cases, 5 tries each with this commit, in the order above. The test window unmapped and mapped again with override-redirect in one write came up managed, and on `main` it stayed unmapped on the root window. A real client doing the same came up managed, and on `main` it was a popup in the one try of each of two runs. After a redundant map (the qube unmaps a minimized window, dom0 restores it, the qube maps it), the next map with override-redirect came up managed, and on `main` it was a popup. In both cases, the test window's next remap with override-redirect, 1.5 s after its unmap, gave a popup on both builds.

Normal use ran in the virtual machine with the qube's own GUI agent and the `qubes-guid` that `qvm-start-daemon` starts (runs 4 and 5). With this commit, an xterm and a zenity dialog were managed, and the xterm minimized and restored into its frame. Override-redirect popups still mapped on the root window: a menu, a GTK context menu, and a window withdrawn and mapped again with override-redirect 1 s later. Windows as large as the screen, or growing to it, lost override-redirect. A popup mapped again as a normal window was managed, a tray icon docked, and after `xfwm4 --replace` the xterm was framed again.

In run 5 every check passed except the large window, which opened only after its check gave up while qrexec calls to the qube timed out. It passed in run 4, which also saw the full 209x393 GTK menu. Run 5 saw only a 10x10 override-redirect window of that menu. In run 4 the popup menu was not found and the zenity dialog was read before it was mapped, and both passed in run 5. On `main`, runs 4 and 5 stopped at the first check because no xterm window appeared, so the baseline for `main` is an earlier run on bare metal, where all 13 checks passed.

Not tested: KDE and other window managers, and an interface qube other than dom0. The commit cherry-picks cleanly onto `release4.3`.

`main`, after the qube asked for override-redirect on its minimized window and asked to move it to 0,0: the green window covers the qube name and most of the frame. A thin strip stays visible at the top of the frame.

![main: the qube's window covers the qube name and most of its frame](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__193-r2/screenshots/main-minimized-then-override-redirect.png)

This commit, same messages: the window stays managed, with its frame and the `[untrusted-test]` title bar.

![this commit: the window keeps its frame and title bar](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__193-r2/screenshots/this-commit-minimized-then-override-redirect.png)

Full logs, the test kit and all screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__193-r2/README.md

</details>

<details><summary>Run 1, bare metal, xfwm4: stock, main, this commit, stock again</summary>

```text
TRACE_RUN1
```

</details>

<details><summary>Run 3, KVM virtual machine: immediate remap, main again, i3</summary>

```text
TRACE_RUN3
```

</details>

<details><summary>Run 4, KVM virtual machine: normal use, main and this commit</summary>

```text
TRACE_RUN4
```

</details>

<details><summary>Run 5, KVM virtual machine: normal use, main and this commit, waiting for each state</summary>

```text
TRACE_RUN5
```

</details>

<details><summary>Earlier run, bare metal: normal use on main</summary>

```text
TRACE_EARLIER
```

</details>

<details><summary>Build and lint</summary>

```text
TRACE_BUILD
```

</details>

Fixes QubesOS/qubes-issues#11351

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, patch by Claude Opus 5.5 (revised from a first version by Gemini 4 Carbon), review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.
