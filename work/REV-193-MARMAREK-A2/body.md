A malicious qube can cover the title bar with its name and the colored frame of its own window, and then draw a title bar naming another qube in their place. qubes-guid lets the qube turn on override-redirect for a window that the window manager still holds in a frame. That happens to a minimized window in xfwm4, and to a window that the qube unmaps before the window manager has handled its MapRequest. The window can then move over its own frame.

Security grounds: the attacker is a malicious qube, which controls the GUI messages its agent sends to dom0. It draws over the window decoration that dom0 uses to show which qube a window belongs to. This needs no user action on the default xfwm4 desktop, and on Qubes OS 4.3.2 the qube's window covered its own title bar.

Keep override-redirect unchanged also while the window is in a frame, or while a MapRequest from qubes-guid may still be pending, next to the existing rule for mapped windows. Such a window is mapped as a managed window instead. The pending request is tracked by its serial, so an older MapNotify can't clear it.

In two cases the first map with override-redirect now gives a managed window: a window that is withdrawn and mapped again with override-redirect at once while the window manager still holds it, and a window that the qube unmapped while it was minimized and the user then restored. The map after that is a popup again.

<details><summary><strong>Testing and verification</strong></summary>

RPMs of `main` and of this commit were built from the package's spec (Fedora 41, `make all` with `-Werror` and no warnings, `black` clean) and installed in dom0 in place of the stock 4.3.20 packages. The stock packages were put back after each run, with `rpm -V` clean. A test program in a throwaway qube took the place of its GUI agent and sent the message sequences, and the X state of the window was read after each try.

| Tries ending with an override-redirect window inside a frame | stock 4.3.20 | `main` | this commit |
|---|---|---|---|
| xfwm4: a minimized window mapped again with override-redirect (5 tries) | 5 | 5 | 0 |
| xfwm4: map, unmap, map with override-redirect, 7 delays (105 tries) | 87 | 88 | 0 |
| i3 4.25.1: the same race (105 tries) | | 101 | 0 |

The xfwm4 rows ran on bare-metal Qubes OS 4.3.2 with xfwm4 4.18.0. The i3 row, the screenshots, the cases below and the normal-use checks ran on Qubes OS 4.3.2 in a KVM virtual machine, where `main` installed again after this commit still failed 5 of 5 minimized tries and 30 of 30 races.

The two cases that change, 5 tries each on this commit: a framed window unmapped and mapped again with override-redirect in one write came up as a managed window, while on `main` it ended unmapped on the root window. After a redundant map (the qube unmaps a minimized window, dom0 restores it, the qube maps it), the next remap with override-redirect came up as a managed window, while on `main` it was a popup. In both cases the remap after that was a popup on both builds.

Normal use with the qube's own GUI agent, on `main` and on this commit: MUSTKEEP_RESULT

Not tested: KDE and other window managers, and a GUI domain other than dom0. The commit cherry-picks cleanly onto `release4.3`.

`main`, after the qube asked for override-redirect on its minimized window and moved it to 0,0: the green window covers its own title bar and name.

![main](<PROOF_URL_RAW>/screenshots/main-minimized-then-override-redirect.png)

This commit, same messages: the window stays managed, with its frame and the `[untrusted-test]` title bar.

![this commit](<PROOF_URL_RAW>/screenshots/this-commit-minimized-then-override-redirect.png)

Full logs, the test kit and all screenshots: <PROOF_URL>

</details>

<details><summary>xfwm4 on bare metal: stock, main, this commit, stock again</summary>

```text
TRACE_A2_1
```

</details>

<details><summary>Qubes OS in a KVM virtual machine: quick case, main again, i3</summary>

```text
TRACE_A2_3
```

</details>

<details><summary>Normal use with the qube's own GUI agent</summary>

```text
TRACE_A2_4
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
