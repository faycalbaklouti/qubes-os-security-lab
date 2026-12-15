# REV-193-MARMAREK-A2 round 1 (plan): responses

Valid critiques: GPT 6.3 Astra (3 blocking), Gemini 4 Neon (3 blocking). Gemini 4 Carbon timed out after 900 s and is not counted. No point changes the tree: `git diff --shortstat origin/main` stays 2 files, 27 insertions, 5 deletions (tree 1310f3d9) before and after this round.

## GPT 6.3 Astra

B1. "The one behaviour change" is treated as established; `orclient quick` maps on root with `main` and managed with the revision, and the redundant-map test has a different precondition: accepted. They are two separate costs and the texts now name both: (1) a window that the qube withdraws and maps again with override-redirect at once, while the window manager still holds it, is mapped as a managed window; (2) after the user restores a window that the qube unmapped while it was minimized, the next remap of that window with override-redirect is managed. Run A2-3 (lab dom0, unlocked screen) adds the quick case with its next remap on `main` and on the shipped tree (stub program: unmap and map with override-redirect in one write, then the same remap 1.5 s later); run A2-1 already measured the next remap after the redundant map (the shipped tree: managed 5 of 5, then on root 5 of 5). `orclient quick` is reported with its state and is not counted as a pass.
B2. "the attribute and parent queries are gone" is wrong, `process_xevent_mapnotify()` still calls `XGetWindowAttributes()`: accepted. The reply says that changing override-redirect no longer needs an extra X server query.
B3. The reply plan omits its disclosure: accepted. The reply ends with `Written with AI assistance (...)` with the steps and models from the records.
N1. Keep the policy in `validate_override_redirect()` beside `is_mapped`: kept.
N2. Keep the flag and serial, the shared helper, the early clearing and the comment: kept (option A).
N3. "That is the attribute query marmarek asked to drop" overstates: accepted; PLAN.md now says his condition avoids that query.
N4. Distinguish stock restoration from reverting the patch on `main` (C4.2), name earlier trees and locked runs, i3 race-only: accepted. Run A2-3 adds `main` again after the shipped tree; the proof lists every run with its tree and whether the screen was locked; i3 is reported for the race only (it has no minimized state).
N5. "A malicious VM" and "the MapRequest of its XMapWindow()": the second accepted, the first rejected. The commit message now says "a MapRequest from qubes-guid" and "After XMapWindow() of a window without override-redirect, treat the map as pending until a MapNotify with the serial of that request or a later one arrives." It keeps "VM": marmarek's own commit 9a6c804 in this file says "the malicious VM", and the PR text uses "qube" where it speaks to users.
N6. Regenerated body, `[sec:high]`, the bold Testing spoiler, then plain trace folds and the trailers: accepted.
N7. The reply repeats the PR evidence: accepted. The counts stay in the PR; the reply says yes, why the serial stays, and the measured cost.

## Gemini 4 Neon

B1. The i3 evidence mixes a `main` baseline from run 1 with a locked-screen run of the shipped tree: accepted. Run A2-3 runs `main` and the shipped tree under i3 on one host in one unlocked run (105 race tries each). Runs 1 and 2 stay in the proof as earlier runs only.
B2. Unlocked-screen safeguard and fresh screenshots: accepted. The run scripts inhibit xfce4-screensaver, turn the X screensaver and DPMS off with a keep-alive, unlock the session with `loginctl unlock-session` if it is locked, and stop before any package change unless a root capture is non-black. Run A2-3 takes fresh whole-screen screenshots of `main` and the shipped tree with a role-named qube (`untrusted-test`) and a neutral window title; I check both visually before they go into the text.
B3. Submission order: accepted. The queue notes give the order: publish the proof folder and replace `<PROOF_URL>`; check `git rev-parse HEAD^{tree}` = 1310f3d9 and the author, sign, push with `--force-with-lease` against 63761e0a; re-read the live PR, then update the body and title; post the reply last, in thread 4928925920. The reply cites no commit hash, so the signed hash can differ.
N1. Reply: short, no per-WM counts, disclosure: accepted (see GPT N7 and B3).
N2. PR text: the four security-grounds slots first, Sentence 1 without code names, the exact bold summary tag, no host names, lane IDs, lab qube names or KSM anywhere, the `release4.3` cherry-pick in one clause: accepted.
N3. Commit message nits (W9 VM and qube, T2/T3 connectives, W10 "of ours", W11/W12 the serial sentence): accepted except W9 (see GPT N5). Message-only amend; the tree stays 1310f3d9, and the new message goes into the next round with the PR text.
N4. Size warning: the reason is in NOTES.md (2-line rule; main has no pending-map tracking; 11 of the 32 lines are comments). Both `map_vm_window()` callers are exercised live: `handle_map()` by every map, `moveresize_vm_window()` by `orclient grow` (size protection forces override-redirect off and maps the window again) in the must-keep list.
