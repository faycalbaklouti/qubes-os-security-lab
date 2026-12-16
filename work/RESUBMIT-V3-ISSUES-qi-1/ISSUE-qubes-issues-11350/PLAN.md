# Plan: answer to the pre-judge hold on the edit of QubesOS/qubes-issues#11350

Author: anthropic/claude-opus-5-5 (writer gate: Fable unavailable at lane start). Item RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11350, round 1 of its council was a clean prose round on the body alone.

## Problem
The pre-judge held the edit for three reasons. Two claims aren't on the linked proof page: that the R4.2 image 4.2.0-202309141139 has the same file, and that all 8 published Arch template RPMs for R4.2, R4.3 and devel hold a key. The council record has no PLAN.md and no round that covered the new title. The proof page's model list describes its own test run and text, not this issue text.

## Options for the two claims
A. Drop both sentences. The release line names only the R4.3 template that was installed and booted, and Additional information says that only that template was checked. The scope sentence in Brief summary ("built since f077e5e") stays: it follows from the cause, which the linked build-script permalink shows and which the Arch Linux maintainer confirmed in this thread.
B. Run the check again on all 8 RPMs (download, unpack, look under the ramfs path) and publish the output.
C. Keep the sentences and link our comment of 11 Dec, which states the count.

## Trade-offs
- A: the body claims only what a linked page shows. A reader still learns which builds are affected, from the cause. It loses the explicit R4.2 confirmation. R4.2 isn't the current release.
- B: hours of downloads and a new public log for a count that changes no decision. The fix PRs already cover every build.
- C: that comment's check has no public log. The 14 Dec rework of this issue found the same and dropped the count for that reason.

## Options for the model list
D. A new, small proof page proofs/QubesOS__qubes-issues__11350-v3: each claim of the body with the lines that show it, links to the full record at its existing permalink, the Arch maintainer's confirmation, and the model for each step of this issue text. The body's proof link becomes PROOF_URL.
E. Republish proofs/QubesOS__qubes-issues__11350 with a section added. The publisher replaces the folder, and that page records the test run, not the issue text.

## Maintainers' preference (evidence)
- An Arch Linux maintainer (Antiz96) found the first AI prose hard to follow, so the body stays plain and short. Option A removes two sentences and adds nothing.
- marmarek (15 Dec): texts are for the package maintainer, and test detail stays behind a link.
- The user, 15 Dec: "One sentence + proof page" for the model disclosure.

## Title
"The published Arch Linux template contains the pacman master secret key [sec:high]". It states the symptom, has no component prefix, and keeps [sec:high]: maintainers labelled the issue security and P: major. marmarek's comment rules out a QSB, not the kind. It goes through the prose round together with the body.

## Choice
A and D. Then round 3: one cut-only prose round with reader test on body.md and title.txt. Round 3 is the last round the council allows.

## Decision after round 2 (16 Dec 2026, claude-opus-5-5)
A and D. Visible: the grounds with the precondition (the community template and its clones) in Brief summary, the observed result in Actual. Under Additional information: the cause, the maintainer's confirmation of f077e5e, the limit to the R4.3 template, workaround, fixes, the proof link (PROOF_URL to proofs/QubesOS__qubes-issues__11350-v3) and one fold with the decisive lines. Title: "The published Arch Linux template contains its pacman master secret key [sec:high]". Disclosure in one sentence. Every point is answered in round-2/RESPONSES.md.
