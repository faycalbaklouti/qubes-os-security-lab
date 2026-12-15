# PLAN: description of QubesOS/qubes-core-admin#1036 (lane RESUBMIT-PROSE-core-admin)

Written 15 Dec 2026 by Claude Opus 5.5 (the model this lane runs on), before any text.

## Problem

The code lane kept the runtime change byte for byte, trimmed the test and wrote a new commit message (commit e5cb6ef3, tree dbab1ff6). The published live proof stands because qubes/api/internal.py is identical. The body is written again to the 14 Dec rules. There is no issue; the PR carries the explanation.

## What goes where

Visible: the symptom (after a suspend a temporary firewall rule stays enforced in the firewall qube for as long as the system slept, at most the time it had left, while qvm-firewall list no longer shows it); "Security grounds:" (software in a qube the user restricts with firewall rules controls only its own traffic; the firewall qube keeps forwarding it to destinations the rules forbid after the end of a temporary rule dom0 already shows as ended; precondition: a temporary rule, which Qube Settings writes for "Allow full access for N min", is active when the system suspends, otherwise default settings; shown live: the rule stayed in the firewall qube's QubesDB 191.4 s after the wake-up and 1829 UDP packets and 366 TCP SYNs only it allowed reached the upstream qube after its end; what keeps the priority low: the qube gets no more network time than the user granted, it gets the rest after the wake-up); cause (the timer that removes such a rule counts on a clock that stops during suspend); change (before the qubes resume, save the firewall of every qube that has an expiring rule; saving already drops expired rules, updates the net qube's QubesDB and re-arms the timer; no new expiry logic, independent of QubesOS/qubes-core-admin#999); verification (three arms: 191.4 s, 0.9 s, 187.1 s) with the proof permalink; the one limit (with the fix 17 UDP packets and 4 TCP SYNs still passed until the resumed firewall qube applied the update 29.6 s after the wake-up in that lab; dom0 can't shorten that part; not measured on real hardware).

Folded: the key lines of the three arms (verbatim from the proof), the must-keep-working list, unit arms and CI on the final tree (from the code lane), release 4.3 affected and the cherry-pick.

Left out: lab names and build tags, the first form of the commit beyond one clause, the lab's slow resume analysis (proof README has it).

Size target: 150 to 180 visible words.

## Model line

finding by Claude Opus 5.5 (attribution.json); verification by Claude Fable 5.2 (attribution.json, the live proof; this revision's unit arms and CI also Fable, FACTS.md); patch by Claude Fable 5.2; review by Claude Opus 5.5 and Gemini 4 Neon (attribution.json) and GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (shape rounds 1 and 2) plus this text's critics; text by Claude Opus 5.5.

## Shared choices (all four PRs of this lane)

Reader: marmarek, who merges every core-admin PR, and ben-grande. Both read the commit message first; the description adds verification and disclosure (qubes-description-quality D2.8). The repository guide (qubes-code-quality references/repos/qubes-core-admin.md, section 6) measures human PR bodies at a median of 37 visible words, other contributors 61, and gives ours a reference of about 90 typical and 180 long. Its section 7 quotes the two complaints that matter here: AI "tends to generate very verbose descriptions" (#905) and "write the PR description and commit messages instead of making AI do it" (#1006).

Text options:
- A. Reuse the commit body, add the security grounds and one verification sentence, then the folds. The project does this often (41% of norm PRs repeat the commit body; #972 says only "See commit message"). Against it: the commit bodies name code (vif, default_netvm, PROTECTED_TAG_PREFIXES-like terms), and a sec item must open with the user-visible effect and the four grounds (D2.1, D4.1, the user's rule of 14 Dec).
- B. A new text in the D2.1 order, written from FACTS.md and the final diff: what the user sees (no code names), the security grounds, cause and change in one or two sentences, the one limit, one verification sentence with the proof link, then the folds and the trailer. Sentences stay consistent with the commit message, so the two never disagree.
- C. A pointer text: "See commit message", the grounds, the proof link, everything else folded. Shortest, but it fails the 30-second test from the visible text alone (D6 row 14).

Choice: B. Evidence: the guide's good examples are cause, consequence and fix in a few sentences (#915, 55 words; #834, 59 words, with a reproducer); the user's rules require the four grounds in the first lines and the folded traces; maintainers object to length and repetition, not to a short explanation.

Fold options:
- F1. Paste the complete raw logs of each arm.
- F2. One fold per run (signed package, with the change, signed package again, the regression list, unit tests and CI), each quoting the decisive log sections verbatim, with [...] where lines are left out, plus the raw-log links.
- F3. Only the proof README's table and the link.
Choice: F2. The raw logs carry lane-derived build tags and helper names (D6 row 8 forbids internal vocabulary in folds too) and, for some runs, error lines of a helper counter that a script failed to create, which would mislead a reviewer. F3 drops the traces the user asked to keep ("Keep folded traces"). The complete logs stay one click away on the proof page.

Title: none of these PRs changes its kind tag (no entry for them or their issues in SEC-KIND-XFAM/final; the issue 11358 entry confirms [sec:low], which #1032 already carries). So this lane writes no title.txt; the judge sets the title from the code lane's push.md (the new commit subject plus the unchanged tag).

Model line: earlier steps from RESUBMIT-ATTRIB/attribution.json; this revision's steps from the code lane's FACTS.md and council records; text by Claude Opus 5.5, the model this lane actually runs on (the writer gate moved it from Fable 5.2; AGENTS.md rule of 15 Dec says to name the model actually used).

Question for the critics: from the visible text alone, can a maintainer say in 30 seconds what breaks, why this fix and how it was verified? Is anything visible that belongs in a fold or nowhere, or anything missing that a maintainer would ask first?


## Decision after round 1 (15 Dec 2026, Claude Opus 5.5)

Option B, as all three valid critics chose. The commit body opens with the event-loop timer, not with what the user meets, and it has no security grounds or verification, so A doesn't fit; C fails the 30-second test.

Folds: one per run, byte for byte from tracker commit a66993cb: the complete event log, sleep record and three watcher logs of each run, and the analyzer summary from its fourth line on (its first three lines name the run, the test system with the lab name and KSM, and the packages with the build tag; the fold says so). The three earlier runs with the first form of the commit get one fold of their summaries. The final commit's unit and CI checks are not in any published record, so their output is pasted in full. A last fold holds the other limits from FACTS.md.

Visible: the symptom; the grounds (attacker, kept access through the net qube, the precondition, the limit on network time, what was shown in words); cause and change; one table of three rows with the QubesDB removal and the packets; the 29.6 s step with the untested hardware; unit test, 4.3 and the cherry-pick; the proof link. No issue line.

No size target. Reference sizes, information only: guide section 6 about 60 typical and long past 120; `style-check` prints 90 and 180 from repo_style.json. Title: no title.txt (no kind change); the code lane's push.md gives `Drop expired firewall rules on resume [sec:low]`. Answers: COUNCIL/RESUBMIT-PROSE-core-admin-1036/round-1/RESPONSES.md.
