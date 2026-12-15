# PLAN: description of QubesOS/qubes-core-admin#1029 (lane RESUBMIT-PROSE-core-admin)

Written 15 Dec 2026 by Claude Opus 5.5 (the model this lane runs on), before any text.

## Problem

The PR's body describes the earlier head; the code lane replaced it with commit bb91b99f (tree 655b64f8). The bug is user-reported (QubesOS/qubes-issues#6829, labelled security by the maintainers; discussion on #10459): a running HVM on its emulated network card keeps using the old net qube after a netvm change, even to none. The commit is a stopgap that refuses the change while the stubdomain has a network interface.

## What goes where

Visible: the symptom (no code names); "Security grounds:" (software in an HVM without a PV network driver controls only its own traffic; the user's choice of net qube is the boundary, qvm-prefs shows the new value while traffic leaves through the old one; precondition: such an HVM and a netvm change while it runs, otherwise default settings; shown live: 19 of its UDP packets per 20 s still reached the old net qube after both changes, none the new one); cause (the stubdomain backs the emulated card with its own interface, and a netvm change moves only the guest's); change (refuse while that interface exists, the error says to shut down first; PV-driver HVMs still switch because the Linux stubdomain drops its interface; a default_netvm change asks every qube first); why this and not more (the stopgap andrewdavidwong proposed on #10459, the real fix belongs in libxl and the stubdomain per marmarek there, and the xenstore check answers ben-grande's "checking for HVM virt_mode is not enough"); the refusal message as the one example (a 1-line code block); two behaviour changes in one clause each (a default_netvm change is refused while one affected HVM runs on the default; a paused HVM on its emulated card is refused at once, read from the code, not run); verification with the proof link; the limit (not tested with a Windows guest or the MiniOS stubdomain); then the bare line QubesOS/qubes-issues#6829 (the commit does not close the issue).

Folded: the three arms of the issue scenario (decisive lines of each dom0 log, with the packet counts), the default_netvm arms, the must-keep-working list, unit arms (including the three extra arms) and CI, and one line that the package was built from release4.3 plus this change before one test line and one commit-message sentence changed (the two non-test files are the same blobs).

Left out: the failed first run (one clause in a fold at most: an earlier form read an attribute release4.3 doesn't have), lab and lane names, script names in the visible text.

Size target: 170 to 200 visible words; this PR carries the most required facts (grounds, design reason, two behaviour changes).

## Model line

No finding slot: the problem came from users (attribution.json: "a finding that came from a person is left out of the line"). verification by Claude Opus 5.5 (attribution.json, earlier reproduction and proof) and Claude Opus 5.5 and Claude Fable 5.2 (this revision's runs, FACTS.md); patch by Claude Fable 5.2 and Claude Opus 5.5 (Opus wrote about 14 test lines and one docstring word in this revision, FACTS.md); review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (code council) plus this text's critics; text by Claude Opus 5.5.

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

Option B, as all three valid critics chose. Option A would put the commit's code terms (vif, `default_netvm`) before the security grounds; C fails the 30-second test.

Folds: complete published `dom0.log` of each of the seven arms, byte for byte from tracker commit cafd1413, one fold per run (signed package, with the change, regression qubes, signed package again, unit tests and CI), each with its command and links. The tcpdump captures, the setup log and the chain log are linked, because together they exceed GitHub's body limit. The failed first run and the three extra unit arms stay on the proof page.

Visible: the symptom; the four grounds with the signed package's result; cause, the libxl link and the stopgap link; the refusal as one command with its error; why xenstore; the two behaviour changes (`default_netvm`, paused HVM); verification with the change and with the signed package again, the unaffected qubes, the unit tests, 4.3 affected and the cherry-pick; one untested item (Windows guest, MiniOS stubdomain); the proof link. Trailer after the folds with the bare issue line.

No size target. Reference sizes, information only: guide section 6 about 60 typical and long past 120; `style-check` prints 90 and 180 from repo_style.json.

Title: no title.txt (no kind change in SEC-KIND-XFAM/final; #6829 carries the maintainers' `security` label, so `sec` stays). Answers: COUNCIL/RESUBMIT-PROSE-core-admin-1029/round-1/RESPONSES.md.
