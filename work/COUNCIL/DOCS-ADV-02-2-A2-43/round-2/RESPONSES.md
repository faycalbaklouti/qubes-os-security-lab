# Page 43, round 2 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: DELETE "The GUI daemon recognises only `xscreensaver` by default.". The lead should give the cause in one sentence; the section has the details.
1. Accepted with a change: REPLACE "The fix is the open pull request [qubes-gui-daemon#201][gd201]. This page's patch only extends the list, which isn't enough.", applied as "The open pull request [qubes-gui-daemon#201][gd201] fixes this. Extending the list alone, as this page's patch does, isn't enough.". "the open pull request", so the sentence has its noun.
2. Accepted: REPLACE "None of these was shown to be a security vulnerability under the Qubes threat model.".
3. Accepted with a change: REPLACE "The lock-screen test showed qube popups drawn over the lock screen, but not input reaching a qube or the screen unlocking, and the fix we...", applied as "The test showed qube popups above the lock screen, but no input reaching a qube and no unlock.". "qube popups" and "no unlock" keep both halves exact.
4. Rejected: REPLACE "For the other items, the hostile review found that only dom0's own `qubes-guid` writes". "For the other items" keeps the scope of the reason, and the attribution says who found it.
5. Rejected: REPLACE "They are still worth fixing: a locked screen should hide every qube window, and in `awesome` a `black`-labelled qube's border looks like ...". The brief asks each page to say why it is still worth fixing.
6. Accepted: REPLACE "The default list had only `xscreensaver`, and left out Qubes 4.3's default `xfce4-screensaver`, as well as `i3lock` and `kscreenlocker_gr...".
7. Accepted: REPLACE "The lock-screen problem concerns Qubes OS 4.3 with its default xfce4-screensaver.".
8. Accepted: REPLACE "The patches are the `22` files in".
9. Rejected: REPLACE "The hostile review caught four regressions in the first version of the patches:". Round 1 removed the review records' mention of the four regressions, so this sentence is the only place left that says a hostile review caught them.
10. Accepted with a change: REPLACE "[qubes-gui-daemon#201][gd201] is open. It was opened on 13 December 2026, and its rebased branch was tested on 17 December ([proof][p201]).", applied as "[qubes-gui-daemon#201][gd201] has been open since 13 December 2026. Its rebased branch was tested on 17 December ([proof][p201]).". "has been open since" instead of "remains open since".
11. Rejected: REPLACE "A separate check asked whether these GUI daemon and window-manager bugs could give control of an instruction pointer (`RIP`). It found th...". As in round 1: the sentence attributes the finding to the check.
12. Rejected: REPLACE "The proof files its result as Class A1, which means that `PC` control is structurally absent.". As in round 1: "The proof files its result as", as on the other pages.
13. Rejected: REPLACE "To re-run it from a clone of this repository:". Pages 28, 30 and 34 to 42 use "To re-run it from a clone of this repository:" before this kind of command.
14. Rejected: REPLACE "The first version's claim of a 3-byte out-of-bounds read in `i3` was retracted, because `libxcb` pads replies to at least 36 bytes.". The page doesn't speak as "we".

## Reader

The reader restated the lead. Answer 5: (a) The proof covers the rebased branch of the current pull request, tested on 17 December 2026. (b) The lead and the Upstream table say that the pull request, not this page's patch, fixes the lock-screen problem. (c) The package versions: no released `qubes-gui-daemon` has the fix, so every version the check prints is affected, as the Am I affected? section says. (d) The memory claim now says "in no tested case", which is what the check supports.

## Other changes after this round

The control-flow summary under answer 5. Round 3 reviews the result and is the last round for this page.
