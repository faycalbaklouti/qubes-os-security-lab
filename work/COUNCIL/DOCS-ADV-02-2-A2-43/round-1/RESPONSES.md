# Page 43, round 1 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Accepted: REPLACE "On Qubes OS 4.3, a qube's popups, such as its menus, can appear above the xfce4-screensaver lock screen.".
1. Accepted: REPLACE "The GUI daemon keeps qube popups below the lock screen only for screen lockers on its list, and that list names only `xscreensaver`.".
2. Accepted with a change: REPLACE "The fix is the open pull request [qubes-gui-daemon#201][gd201]. This page's own patch, which only extends the list, is not enough.", applied as "The fix is the open pull request [qubes-gui-daemon#201][gd201]. This page's patch only extends the list, which isn't enough.". "the open pull request" stays, so the sentence has its noun.
3. Accepted: DELETE "The other fixes cover the optional `i3` and `awesome` window managers, `xfwm4`, the GUI agent, the input proxy and markup escaping in the...".
4. Rejected: REPLACE "None of these is a security vulnerability under the Qubes threat model, as the hostile review found.". The verdict paragraph is rewritten instead, to answer reader point 5: it now gives a reason for the lock-screen item, not only for the window-manager items.
5. Rejected: REPLACE "They are still worth fixing: a locked screen should hide every qube window, and in `awesome` a `black`-labelled qube's border looks like ...". The brief asks each page to say why it is still worth fixing.
6. Rejected: DELETE "| Shown by | Real compiled Xorg, `xfwm4`, `qubes-guid`, `i3` and `awesome`, and a live test on the Qubes OS 4.3.2 lock screen for the pul...". Every page of this folder has a Shown by row, so readers can compare pages at a glance.
7. Accepted: DELETE "The first audit saw only a brief popup flicker of up to 2 ms.".
8. Accepted: REPLACE "The live test for [qubes-gui-daemon#201][gd201], on Qubes OS 4.3.2 on real hardware with `xfwm4` and the xfce4-screensaver lock screen, f...".
9. Accepted: REPLACE "The pull request's second commit searches the whole stack, and with it the popup was above in none of 18,209 samples ([proof][p201]).".
10. Accepted: REPLACE "The sudoers rule of `qubes-input-proxy` (`qubes-app-linux-input-proxy`) rejected input devices from `event10` up.".
11. Accepted: REPLACE "The fix permits multi-digit `/dev/input/event10`–`event999`, together with fixes in `src/common.c`.".
12. Rejected: REPLACE "The patches are the `22` files in [`patches/verified/saturation/s4-dom0-wm-gui/`](../../patches/verified/saturation/s4-dom0-wm-gui/), in ...". Other pages of this folder name the patch folder in the link text, which helps readers who browse the repository.
13. Rejected: REPLACE "A separate check asked whether these GUI daemon and window-manager bugs could give control of an instruction pointer (`RIP`). It found th...". The sentence attributes the finding to the check, which is what the proof supports.
14. Accepted: REPLACE "<summary>What the check found, the proof files and the command to re-run it</summary>".
15. Accepted with a change: REPLACE "The proof files its result as Class A1: `PC` control is structurally absent, before and after the fixes (`PC_CONTROLLED = 0`).", applied as "The proof files its result as Class A1, which means that `PC` control is structurally absent.". "The proof files its result as", as on the other pages, with the meaning of Class A1 that the cut adds.
16. Accepted: REPLACE "On 18 December 2026 the page was corrected. It described the lock-screen problem as a brief popup flicker of up to 2 ms.".
17. Accepted: DELETE "It found that only dom0's own `qubes-guid` writes `_QUBES_LABEL` and `_QUBES_VMNAME`, and caught the four regressions of the first version.".

## Reader

The reader restated the lead. Answer 5: (a) The verdict gave the reason for the window-manager items only. It now says that the lock-screen test showed qube popups drawn over the lock screen, not input reaching a qube or an unlock, and that the fix went upstream tagged `[bug:mid]`. (b) The complete lock-screen fix is in the pull request, not in this repository's patch, as the lead and the Fix row say. (c) Affected versions: no released `qubes-gui-daemon` has the fix, because #201 is open; the Am I affected? section now says so. (d) The pull request's test didn't cover `xscreensaver`, other screen lockers, `sys-gui` or notifications, from its body; the Fix section now says so.

## Other changes after this round

The verdict paragraph, the version sentence and the test-scope sentence under answer 5. Round 2 reviews the result.
