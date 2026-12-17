# Responses, council REBASE-GUI-DAEMON-201-20261217 round 1 (plan)

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (actual gpt-6.3-astra), choice A, 3 blocking points. `git diff --shortstat` against `main` is not changed by this round (no code yet; the planned branch keeps the PR's 1 file, 18+ 16-).

## Blocking

1. The test doesn't separate the two commits. **Accepted, plan changed.** A fourth arm installs the RPMs of the rebased commit 1 alone (`main` plus the default name), with the same lock screens, popup loop and unlocked control as the other arms. The arms are `main`, commit 1, branch, `main` again. Each arm records whether the popup is above the lock window in the stacking samples (the popup is the same window mapped again every 100 ms, so every sample after the first map is a remap) and in the frames.

2. Invariant 8 claims more than the code shows. **Accepted, narrowed.** It was a conclusion from reading `validate_override_redirect()`, not something the resolution relies on: `restack_windows()` on `main` and on the branch searches only the root's children, and a window it doesn't find is left as it is (`current_pos` stays -1). The plan now says that, and the run records the popup's parent (the root window, or not) in each arm. No guard is added.

3. The GUI proof stops at counting frames. **Accepted.** The run keeps full-screen frames of the real display: every frame with the popup on `main` and commit 1 (up to 40 per case) and samples of the others. A visually checked pair goes into the Testing fold: `main` locked with the popup over the lock screen, and the branch locked with only the lock screen, one caption each. The text reports frames (what was seen) apart from stacking samples (where the window was).

## Non-blocking

1. Default names and `--help` stay in commit 1. **Accepted.** `--help` of each installed build is logged. The explicit `--screensaver-name` path is the unchanged `if (screensaver_name_num == 0)` branch; `xscreensaver` stays entry 0. `xscreensaver` isn't installed on R4.3 and stays in the untested scope.
2. Wording "one restack per map". **Accepted:** "one stacking check per override-redirect map". The already-below case is the remap case of blocking point 1; the unlocked raise is the unlocked control (popup above other windows).
3. Nothing between `XNextRequest()` and `XMapWindow()`. **Accepted, already true:** both stay inside `map_vm_window()`, and the restack runs before the call. The hunk's formatting and comment stay as in the PR.
4. Two commits, messages, author dates, C3.1. **Accepted.** Messages and author dates kept; the 34 changed lines have the reasons recorded on 16 Dec (13 comment lines, 6 to move the raise before the map, 6 for the default name and `--help`, 9 for the search and the `assert()` turned into a condition). The judge signs and compares the signed tree with the shape-reviewed tree.
5. Exact build, unittest and black commands on both trees; sanitizers as supporting evidence only. **Accepted.** The unit test needs qubes-core-admin's Python dependencies in the container; they are installed for it.
6. #193 baseline from run 7. **Accepted in part.** Same host and boot as run 7 (boot_id 7824a2b8), same kernel, Xen, Xorg and xfwm4; only qubes-core-dom0 and qubes-manager were updated since. The withdraw check and the override-redirect reproducer run again on `main` and on the branch in this session; the must-keep list runs on the branch, with run 7 (tree 04b30a80 = `main`) as its baseline, linked. Each arm logs the SHA-256 of the running `qubes-guid` (`/proc/<pid>/exe`) and the installed release.
7. #193 sentence and #194. **Accepted.** #194 is open and still changes the same default list (`kscreenlocker_greet`), so its mention stays. The title and thread were re-read today: no comment, review or label.
8. Testing fold layout. **Accepted:** bold Testing and verification fold first (results, caveats, the screenshot pair, proof link), then plain folds with the decisive lines, then the issue line and the disclosure.
9. "Reviewed and tested" for the new tree. **Accepted.** The plan now says the earlier runs tested the original tree and the rebased branch gets its own run; the body reports only this run's results for the branch.

## Choice

A, as the critic chose.
