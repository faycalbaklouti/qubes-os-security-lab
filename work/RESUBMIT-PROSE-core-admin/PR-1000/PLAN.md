# PLAN: description of QubesOS/qubes-core-admin#1000 (lane RESUBMIT-PROSE-core-admin)

Written 15 Dec 2026 by Claude Opus 5.5 (the model this lane runs on), before any text.

## Problem

The PR's body describes a head that no longer ships: the code lane replaced it with commit 7c22a020 (tree f8a23152), one handler in DispVM and one test. The new body has to say what a user meets (a disposable loses its template's firewall rules after a qubesd restart and gets the default accept), give the four security grounds, and show the r2 live proof, under the rules of 14 Dec.

## What goes where

Visible (in this order): the symptom with no code names; "Security grounds:" with who (software in a disposable whose template the user restricted, controlling only its own traffic), the boundary (the firewall qube enforces the default accept instead of the user's rules), the precondition and how common it is (a template with non-default rules; a named disposable outlives a qubesd restart at every reboot and every qubes-core-dom0 update), and what was shown (live, Qubes OS 4.3.2); the cause in one sentence (rules cloned in memory before the directory exists, never written); the change in one sentence (save once the directory exists, unless a load from disk gives the same rules, so default-rule disposables still get no firewall.xml); the one limit (disposables created before the fix are not repaired); one verification sentence (three arms: accept, drop, accept; pings 3, 0, 3; release 4.3 affected) with the proof permalink; then "Fixes QubesOS/qubes-issues#11318".

Folded: the three arms of run 1 (decisive sections of each log), the must-keep-working results of the patched arm, run 2 (temporary rules: a disposable that inherits an expire= rule now gets its timer, so removing it early logs the same two qubesd errors that any removed qube with a pending temporary rule logs today), unit arms and CI.

Left out: the three defects of the first run's script (proof README has them), why not save unconditionally (one clause at most if a critic thinks a maintainer would ask: it gives every disposable a firewall.xml and fails 16 existing tests), lab and lane names, the PR's history.

Size target: 130 to 170 visible words; the grounds take about half.

## Model line (sources in model_line_sources)

finding by Gemini 4 Carbon (attribution.json, transcript evidence); verification by Kimi K3 and Claude Opus 5.5 (attribution.json: the finding's verifier and the earlier live proof) and by Claude Opus 5.5 and Claude Fable 5.2 (this revision's live runs, unit arms and CI, FACTS.md); patch by Claude Fable 5.2 (nothing of the earlier heads ships; attribution.json keeps their models); review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (code council rounds 1 to 4) plus this text's critics; text by Claude Opus 5.5.

Open point for the priority judge, not for this text: #11318 carries P: default from the maintainers while both titles carry [sec:high].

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

Option B, as all three valid critics chose. The commit body opens with the symptom, but it has no security grounds, no verification and no limit, so it can't be the description on its own (option A); "See commit message" (C) fails the 30-second test from the visible text.

Folds: the content of F1 in the structure of F2. One fold per run, each with the complete published log byte for byte from tracker commit d3629c55, the command that made it, links to the script, the raw log and the package swaps, and one or two sentences on its noise lines. No `[...]` cuts.

Visible text: the symptom; the four grounds, with the live results of the three packages as the "shown" part (no second verification paragraph); cause and change; the inherited temporary rule's timer; the unit test, the one untested case and the one limit; the proof link. Trailer after the folds.

No size target. Reference sizes, information only: the repository guide (section 6) says about 60 words typical and long past 120 for our PRs; `style-check` prints 90 and 180 from repo_style.json.

Title: no title.txt (no kind change in SEC-KIND-XFAM/final); the title is the commit subject plus the tag recorded by the code lane. Model line from attribution.json and the council records, deduplicated. Answers to every point: COUNCIL/RESUBMIT-PROSE-core-admin-1000/round-1/RESPONSES.md.
