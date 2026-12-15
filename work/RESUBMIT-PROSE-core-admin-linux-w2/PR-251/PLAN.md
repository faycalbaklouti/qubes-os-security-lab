# PLAN: body of QubesOS/qubes-core-admin-linux#251 (prose step, 15 Dec 2026)

Author: Claude Opus 5.5 (lane RESUBMIT-PROSE-core-admin-linux-w2; the writer gate chose Opus 5.5 because Fable 5.2 was unavailable).

## Problem
The body on GitHub was last edited by Gemini 4 Carbon on 12 Dec. It has about 600 visible words, a four-column table, kernel and Xen versions, lab wording ("nested", "KSM on") and test narration, and no Models used line. The code lane kept the tree (5ba87bf2) and rewrote only the commit message (32b4331d), so the body is written again from its FACTS.md and the final diff to the 14 Dec rules.

## What the reader needs first
What the user meets: repeating the kernel option that hides PCI devices from dom0 hides only the devices of the last occurrence, with no warning.

## Options
A. Repository form. The commit message's content with a first sentence in user terms: symptom, one example, cause, fix, and the one behaviour change (an invalid value in an earlier occurrence now stops the boot). Then one verification paragraph: where it ran, before and after, the second check, the one untested item, the two proof links. Then three folds, then `Fixes`, the model line and the disclosure. About 150 visible words.
B. The commit message as the body, plus one verification sentence (D2.1 allows this for a one-commit PR). Its first sentence names a function (`getarg`), which D2.1 forbids in sentence 1, so B needs a new first sentence and turns into A.
C. A, with a two-row table (device, stock, this PR) as the one example instead of a sentence.

## Trade-offs
- A follows how this repository writes one-commit PRs. Guide section 6: "A one-commit PR usually repeats the commit message: what was wrong, the fix, one limitation, then the issue line"; see #210, #179 and #174. The before/after result fits in one sentence.
- B is shortest, but it breaks the sentence-1 rule and has no verification.
- C shows the result at a glance. But none of the 152 merged human PRs here has a table or a code block (guide section 6), and one sentence carries the same two facts.

## Choice
A. Evidence: repository guide section 6 (median 17 to 33 visible words, no tables, the one-commit pattern) and qubes-description-quality D2.1, D2.3 and D2.6.

Left out of the visible text on purpose, because the proof pages hold them: the `rd.qubes.hide_pci=rd.qubes.hide_pci` limitation and the list-then-bare case (table on the 15 Dec page), UKI, the release4.3 cherry-pick, versions, the dracut 107 runs of 10 Dec and the merge checks with other PRs. The no-hostonly fold shows the limitation row as well.

## Folds (between the prose and the trailer)
1. Before: the stock boot log of 12 Dec, verbatim, with only the rpm progress-bar lines, the reboot-polling lines and one header line with lab wording left out (each marked); raw log linked.
2. After: the same for this branch, with the check that unlisted devices keep their drivers.
3. No-hostonly check of 15 Dec: `harness.sh` and its complete output, verbatim from the proof page.

## Model line
Earlier steps from RESUBMIT-ATTRIB/attribution.json, this revision from the code lane's records, review including this lane's prose critics; details in MODEL-SOURCES.md. Verification also names Gemini 4 Carbon. The lane that ran the 12 Dec boot (L8) wrote 487 of its 488 messages with it (attribution.json, the same lane under the text step). The attribution's verification entry counts only the one-message Opus session that wrote the proof folder.

## Title
Unchanged: `dracut: honour repeated rd.qubes.hide_pci options [bug:mid]`. SEC-KIND-XFAM/final has no change for this PR, and QubesOS/qubes-issues#11359 carries the same tag.
