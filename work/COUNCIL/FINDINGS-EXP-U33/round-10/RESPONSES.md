# FINDINGS-EXP-U33, round 10: responses

Written on 15 December 2026, about 15:35 UTC, by anthropic/claude-opus-5-5. The writer gate started this run on Opus 5.5 because Fable 5.2 and Fable 5.1 did not answer, which the 15 December writer rule allows.

`git diff --shortstat` against the base `497ba4f4`: 28 files changed, 4195 insertions, both before and after this revision. Every change replaced text within existing lines. `r10-to-r11.diff` shows each changed line.

## A. GPT 6.3 Astra (actual: gpt-6.3-astra)

| # | Point | Outcome |
|---|---|---|
| A1 (blocking) | Advisory step 2: "This audit tested no other version" is false, because runs 4 and 5 tested the prototype version <version>. | Fixed: "This audit tested no other released version." The prototype set was test-signed and never released. |
| A2 (blocking) | Audit page: the head check was at 14:44 UTC, not 14:45. | Fixed: "at 14:44 UTC". The session transcript shows the cell with the `git ls-remote` calls starting at 14:43:23 and returning at 14:44:13 UTC. SUMMARY.md uses 14:44 too. |
| A3 | Advisory step 2: "Windows listed a `Xen PV Storage Host Adapter` there" presents a PowerShell device list as a Device Manager observation. | Fixed. The bullet now gives the check and its two outcomes first, then: "The QWT-NG test qube had such an adapter, `Xen PV Storage Host Adapter` (test log), but this audit didn't check the file or the version of its driver." |
| A4 | Audit page: "At the revisions read" is ambiguous, because the paragraph also uses a later revision. | Fixed: "The affected function is `guest_run_ps`. At the audited commit, `ad7da1c68d90`, only the helper's `office-*` commands call it. The same holds at `f30bc100`." The caller lists for both commits are in `facts-r10.txt`. |
| A5 | Advisory: state the affected configuration directly, in the form QSBs use, instead of "The precondition is opt-in and uncommon". | Fixed: "The issue affects only a Windows qube that uses the Xen PV storage driver, `xenvbd.sys`, and has a block device attached from the attacker's qube. That setup is opt-in and uncommon: Qubes OS creates no Windows qubes by default." |
| A6 | Audit page: the three-passes narrative comes before the findings. | Fixed. The intro keeps two sentences: "The verdicts below come from the final review, the last of three passes, which How describes. Where a later pass corrected an earlier one, this page uses the later verdict and lists the correction." The removed sentences repeated what the How section already says about each pass. The corrections table stays. |
| A7 | Keep the advisory's order and the split between the advisory and the proof pages. | Kept. |
| A8 | Keep the evidence labels, negative results, the missing-runner limitation and the unpublished-prototype caveats. | Kept. |
| CHOICE | One `sec:mid` advisory in folder `02`, nine `bug:low`, U33-F06 refuted, prototypes unpublished. | Agreed, unchanged. |

## B. Gemini 4 Neon (actual: gemini/gemini-4-neon)

| # | Point | Outcome |
|---|---|---|
| B1 | The head check minute differs from `facts-r10.txt`. | Fixed with A2. |
| B2 | "It changes only the `relocate-dir` tool": the pronoun follows a sentence about the fork. | Fixed: "That commit changes only the `relocate-dir` tool, which this audit didn't read." |
| B3 | The U33-F08b paragraph names no revisions, and the revision paragraph doesn't point back to the caller and account changes. | Fixed. The U33-F08b paragraph names the revisions (A4). The revision paragraph now adds "Its callers and the account it runs under from dom0 did change, as the U33-F08b paragraph says", linked to that section. |
| B4 | "two in each driver" comes before the drivers are named. | Fixed: "The second pass re-checked four of them, in two drivers." The next sentence names both. |
| B5 | The relay proof stops its commit check at `f30bc100`. | Fixed: "The audit notes page says what changed in the relay and the helper after `f30bc100`", linked to What was audited. I didn't write "on 15 December": `3407b7c9`, which changed the account, is from 15:27 UTC on 14 December. |
| CHOICE | Publish as packaged. | Agreed. |

## C. Failed slot

Gemini 4 Carbon timed out after 900 seconds and is counted as failed.

## D. Checks after the revision

`style-check --kind issue`: 0 FAIL on all five pages, and the one WARN on each is S6 on the `Models used:` line, which keeps the disclosure's fixed form. `render_md.py --check`: 0 errors, so the three new anchors resolve, and the warnings are the same as before.
