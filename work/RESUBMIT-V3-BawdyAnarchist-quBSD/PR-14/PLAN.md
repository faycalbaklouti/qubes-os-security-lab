# PLAN: BawdyAnarchist/quBSD#14, bring the PR to the 15 Dec standard

Claude Opus 5.5, lane RESUBMIT-V3-BawdyAnarchist-quBSD, 16 Dec 2026. Reasons and evidence are in DECISION.md (context file).

## Problem

In quBSD's Xephyr clipboard broker, the key-release branch of `process_x_events()` sets `ctrl_dn` and `shift_dn` to 1 instead of 0. After one Ctrl (or Shift) press, a plain `v` (or `Insert`) in the focused nest opens the 50 ms paste gate, so a program in that jail's nest can read what the user copied in another jail's nest without a paste. The PR (one commit, +2/-2) fixes the two constants. Its body carries PR history, names code in its first sentence, has no security-grounds opening, and ends in the old disclosure form.

## Code: options

- A. Keep commit `286891d` as it is (`pr-keep`), with only a new body. The file I write again here is byte-identical, so the code that ships is verifiably this lane's. But the commit message stays the one written by lanes without a readable transcript, and its subject keeps the `xephyr-xclip:` prefix.
- B. Same fix, written again in this lane on the same parent `ff1a077`, committed again with a message written here. The subject has no component prefix: "Reset Ctrl/Shift state on key release in xephyr-xclip". The tree stays `30ed3291`, the tested and shape-reviewed one. Kind `pr-revision`: the judge signs and force-pushes one new commit, with no review on the PR to disturb.
- C. B, rebased onto `main` `19a380f`. The PR already merges cleanly and `main` hasn't touched `c_code/`. It would change the tree for no reader's benefit.
- D. Another design: query the modifier state from the server when `v` arrives, or track left and right keys separately. Either needs more code and changes behaviour beyond the bug.

## Code: trade-offs and what the maintainer would prefer

- The maintainer's first broker version (`605900a`) cleared both flags on release. The 1s came with their rewrite `7f33a8b`, whose comment still says "Reset after release". Two constants in the owner is the fix.
- Their spec asks LLM help for small changes in their style: "You will NEVER spit out dozens or hundreds of lines of code on your own", "Maintain my comments, stylism, spacing" (`c_code/xephyr-xclip-spec.md` line 127). D is out.
- Their log has no component prefixes (5 of 1,774 subjects carry `Word:`, all "Bugfix:" or "Overhaul:"), and most subjects are capitalised. The one outside PR they merged (#11) went in through a merge commit, so PR commits land as written. B fits their history better than A.
- A avoids a force-push, but B's force-push costs nothing on a PR with no review, and only B makes every shipped line traceable to one readable transcript. C is churn.
- The repository has no tests or CI, so the PR stays one fix commit, with no test commit to split out.

## Text: options

- T1. Edit the current body in place. Rejected: D2.9 says regenerate, and the body has PR history and text by models that may not write submitted prose.
- T2. Regenerate it with `prose_writer.py` from FACTS.md and the final diff. quBSD has no merged PR with a body (#11's is empty), so the examples are the closest texts the maintainer wrote: four of their commit messages, named by hash (all of their messages are subject-only, and the long subjects carry the explanation), their comment on #9 describing the broker, and their short technical answer on #2.

## Text: what the reader needs, and where

- Visible, first: the security grounds. A program in the focused Xephyr display (a jail's GUI) can read text the user copied in another display without a paste, which is the isolation the broker's spec promises (permalink to line 123; the jail boundary is the design, the test used displays). Then the precondition: the opt-in broker is running, the copy is under 20 seconds old (implementation lines 70 and 169), Ctrl has been pressed once since the broker started (Ctrl+C counts), and the user types a plain `v` into that window; Shift then `Insert` is the same mistake. Then one short clause of what was shown: with the real broker, the second display read the first one's copy after a Ctrl tap and a plain `v`.
- Visible: the cause and the fix in one or two sentences.
- Bold Testing and verification fold: 3 to 5 plain sentences (FreeBSD 14.5; served 3 of 3 before and denied 3 of 3 after, for both Ctrl and Shift; Ctrl+V and Shift+Insert still served; untested: jailed apps under a real Xorg, middle-click paste and lease expiry; the proof link).
- Plain folds: before and after, each with its command (`sh clip-test.sh main`, `sh clip-test.sh fix`) and the decisive verbatim lines from `clip-main.log` and `clip-fix.log`: the Ctrl and Shift cases plus Ctrl+V and Shift+Insert. The full logs stay on the proof page.
- Trailer: `Related to #13` (the queued edit of #13 may land after this body). Then one sentence: `Written with AI assistance: ...`, saying that AI models found the bug, wrote the patch and the text, and ran the FreeBSD tests, and that no manual check was recorded.
- Title: the new subject plus `[sec:low]` (kind and priority unchanged; #13 carries the same tag).

## Choice

B for the code, then T2 for the text with the placement above. After the code: one shape round on the final tree, before FACTS.md and the body. Then one cut-only prose round on body.md, with title.txt as a second file.

Round 1 (plan, GPT 6.3 Astra) chose B and T2 as well and blocked on five corrections to the plan. This file now carries them: the release and the counts go into the testing fold, the observation is framed as display to display with the jail boundary from the spec, the regression lines go into the folds, and the trailer is `Related to #13`. The proof-page point is rejected, because the pipeline writes the models table from the item's `models` field. Every point is answered in `round-1/RESPONSES.md`.
