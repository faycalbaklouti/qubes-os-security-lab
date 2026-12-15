# Responses, RESUBMIT-gui-daemon-w2b-201 round 1 (plan)

Author: Claude Opus 5.5 (this lane). Valid critiques: GPT 6.3 Astra, Gemini 4 Neon. Gemini 4 Carbon timed out (900 s) and counts as not done. Choice after this round: A, keep the code; both commit messages reworded on the same tree `6ec1c6d2`.

## GPT 6.3 Astra

- B1 (commit 2 not shown apart from commit 1; repeated mapping of one popup): rejected with evidence that wasn't in the packet. The proof README (tracker commit dff2dc43, `proofs/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/README.md`, now given as context) has the first-commit-only arm: 5 of 2501 frames (blank saver) and 89 of 2635 (animated) with commit 1 alone, 0 of 3030 and 0 of 2769 with both. The test's popup is one Gtk POPUP window shown and hidden in a loop (`scripts/vm-popup.py`), so every map after the first is a repeated mapping of the same window.
- NB1 (default list and `usage()`; explicit names): agreed. An explicit `--screensaver-name` skips the default (`screensaver_name_num > 0`), code unchanged; not run again.
- NB2, NB3, NB4 (keep the full-stack search, the map order, two commits; leave Plasma to #194): agreed.
- NB5 (size reason, tree hash): recorded; the shape round runs on `6ec1c6d2`.
- NB6 ("the repository's limit is 60"): accepted; DECISION.md now says the commit-message checker fails the 63-character subject, and 91.7% of this repository's human subjects are at most 60 characters (guide, section 5).
- NB7 (subject wording): accepted with Neon NB1: "Keep qube popups below the lock screen when they are mapped" (59 characters) covers first and later maps and uses the users' terms.
- NB8, NB10 (opening sentence, table): for FACTS.md and the prose step.
- NB9 (claims): the code comment "so it never shows up above a screensaver, not even for a moment" is kept. It holds for a locker that is already active, which is the case the restack handles, and changing it would change the tree for no change in behaviour (Neon NB6 agrees). The texts describe the ordering and the measured frames.

## Gemini 4 Neon

- NB1 (subject covers first map too): accepted, see GPT NB7.
- NB2 (issue lines): accepted; both commits now end with the bare `QubesOS/qubes-issues#10465`, the repository's usual form. The PR relates to the report without a confirmed fix for the reporter's setup, so no `Fixes`.
- NB3 (#194 as maintainer evidence): accepted; replaced by the guide, section 5 (13 of 35 merged non-version commits use unprefixed sentence case).
- NB4 (Option B size): accepted; B would remove 11 changed lines in `handle_map()`, leaving 23. The 34 lines are 13 comment lines, 6 that move the raise, 6 for the default name and its `--help` text and 9 for the search.
- NB5 (verification steps): accepted. `main` `4d8c2519`; a test merge with #193's queued revision (39ccffe8) is clean and builds with `-Werror`; a test merge with #194 conflicts on the two default-list lines, as the PR says. The shape critics are GPT and Gemini, other families than the code's author (Claude Opus 5.5). `make all` generates `qubes-guid.1` from `--help` with help2man (make log line 11). The earlier proof covers unlocked popups over a qube window, notifications, and lock and unlock with a window open; xscreensaver and an explicit name list weren't run and stay in the PR's untested list.
- NB6 (comment overstatement): agreed, tree unchanged.
- NB7 (D0 in PLAN.md): fixed.
