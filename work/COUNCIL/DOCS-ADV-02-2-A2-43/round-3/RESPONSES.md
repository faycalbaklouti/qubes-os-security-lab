# Page 43, round 3 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: REPLACE "The open pull request [qubes-gui-daemon#201][gd201] fixes this. Extending the list alone, as this page's patch does, isn't enough.". As in rounds 1 and 2: "the open pull request" says that the fix hasn't shipped.
1. Rejected: REPLACE "For the other items, the hostile review found that only dom0's own `qubes-guid` writes `_QUBES_LABEL` and `_QUBES_VMNAME`, so the window-...". As in round 2: "For the other items" keeps the scope, and the attribution says who found it.
2. Rejected: REPLACE "They are still worth fixing: a locked screen should hide every qube window, and in `awesome` a `black`-labelled qube's border looks like ...". The brief asks each page to say why it is still worth fixing.
3. Accepted: REPLACE "| Shown by | Real compiled Xorg, `xfwm4`, `qubes-guid`, `i3` and `awesome`, and a live test on the Qubes OS 4.3.2 lock screen for the pul...".
4. Accepted: DELETE "The default list contained only `xscreensaver`.".
5. Accepted: REPLACE "The live test for [qubes-gui-daemon#201][gd201] ran on real hardware with Qubes OS 4.3.2, `xfwm4` and xfce4-screensaver.".
6. Accepted: REPLACE "A remapped popup is often already below the locker, `restack_windows()` stops at the popup and misses the screensaver, and `handle_map()`...".
7. Rejected: REPLACE "The `22` patches are in [`patches/verified/saturation/s4-dom0-wm-gui/`](../../patches/verified/saturation/s4-dom0-wm-gui/), in 11 reposit...". As in round 1: the link text names the patch folder, as on the other pages.
8. Accepted with a change: REPLACE "The hostile review caught four regressions in the first version of the patches:", applied as "A hostile review found four regressions in the first patches:". "A hostile review", so the sentence has its article and says which kind of review.
9. Accepted: REPLACE "A separate check asked whether these GUI daemon and window-manager bugs could give control of an instruction pointer (`RIP`). It found th...".
10. Rejected: REPLACE "The proof files its result as Class A1, which means that `PC` control is structurally absent.". As in rounds 1 and 2: "The proof files its result as", as on the other pages.
11. Rejected: DELETE " with `0` …". The text the cut names isn't on the page, so there was nothing to apply.
12. Rejected: REPLACE "To re-run it from a clone of this repository:". Pages 28, 30 and 34 to 42 use "To re-run it from a clone of this repository:" before this kind of command.
13. Rejected: REPLACE "Correction, 18 December 2026: this page described the problem as a popup flicker of up to 2 ms.". "Correction," stays, as on pages 26, 27, 33 and 40.
14. Accepted: REPLACE "The first version's claim of a 3-byte out-of-bounds read in `i3` was retracted, because `libxcb` pads replies to at least 36 bytes.".

## Reader

The reader restated the lead. Answer 5: (a) The repository's patch folder has only the list fix; the lead and the Upstream table point to the pull request for the complete fix. (b) The `rpm -q` output: no released `qubes-gui-daemon` has the fix, as the Am I affected? section says. (c) Whether the full-stack search keeps `xscreensaver` working: the pull request's test didn't cover `xscreensaver`, which the Fix section says.

## Other changes after this round

This is the third and last round for this page, and its result was clean.
