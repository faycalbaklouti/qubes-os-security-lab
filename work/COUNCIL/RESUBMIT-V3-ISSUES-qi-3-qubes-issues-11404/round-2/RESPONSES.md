# Responses: RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11404, round 2 (prose, title and body)

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra (cut pass and reader test on title.txt and body.md). Result: clean, 0 open reader points.
This round answers the pre-judge hold: the new title and the held body, exactly as queued, were both judged here.

## title.txt

No cuts. The reader restated it (fresh R4.3 installs trust the devel and community-templates RPM keys in dom0). Its questions (what the trust allows, whether it is intended) are answered in the body's first paragraph; a title states the symptom only (D3.3). Title unchanged.

## body.md cuts (8 applied by the tool)

1. "The UpdateVM can't sign anything, but it chooses which files dom0 receives as updates." -> "The UpdateVM can't sign packages but chooses which ones dom0 receives." - accepted.
2. "For many dom0 packages, Qubes has already signed devel builds newer than the R4.3 builds." -> "Many dom0 packages already have newer Qubes-signed devel builds than their R4.3 versions." - accepted.
3. "On R4.3, dom0 accepts an update package signed by any key in its RPM database." -> "Dom0 accepts updates signed by any key in its RPM database." - rejected. "On R4.3" is a fact: QubesOS/qubes-core-admin-linux#254, merged into main on 15 Dec, changes this on main, and the body says so further down. Without the release the sentence is false for main.
4. Delete "set up a stand-in for a compromised UpdateVM." in step 2 - rejected. It tells a maintainer pasting the steps why an UpdateVM script is bind-mounted: the step simulates the compromise that is the precondition, and isn't a second bug in the UpdateVM.
5. "Then bind-mount it" -> "Bind-mount it" - accepted.
6. "This is #8632 again: `qubes-release` now imports keys by name, ..." -> "Since #8632, `qubes-release` imports keys by name, ..." - rejected. The cut changes the claim: the original says this issue is a repeat of #8632; the cut says #8632 introduced importing by name, which the facts don't establish.
7. "It limits dom0's package signature checks to keys from the repositories used for that update." -> "It limits dom0's signature checks to keys from that update's repositories." - rejected: two possessives in one sentence (D0 W12), and "package" says which signature checks change.
8. "With the two keys removed, dom0 refused the same devel build and still accepted the normal R4.3 build." -> "After removal, dom0 refused ... and accepted ..." - rejected. "With the two keys removed" says what was removed, and "still" marks the normal-update check that the workaround doesn't break.

## Reader (body)

1-4. Restated correctly, including that the test showed acceptance and an upgrade offer, not installation. Nothing to change.
5. Questions: does the cleanup keep the devel key for users who installed `qubes-repo-devel` on purpose; were fresh installs and upgrades tested; will #254 reach R4.3. The workaround line already says to keep `1cbe626c` in that case. How the fixes themselves were tested belongs to their PRs (QubesOS/qubes-anaconda#42, QubesOS/qubes-qubes-release#38), which carry their own verification; the issue points to them (maintainers' steer, 12 Dec: the PR carries the explanation). Whether #254 is backported is the maintainers' decision; the body states only what was merged. No change.
6. Sentences the reader would skim: cut 2 above shortened the first; "This is #8632 again" stays (it links the earlier report); "R4.3.2 as released still accepts the devel build" stays (it tells the reader the merged fix isn't in any release yet); the disclosure sentence always stays.
7. No Testing and verification fold: that spoiler is for PR bodies (D2.6). An issue carries the observed trace in Actual behavior and links the proof page (D3.7). No change.

## Outcome

Queued body = held body with cuts 1, 2 and 5 applied; title unchanged from title.txt.
