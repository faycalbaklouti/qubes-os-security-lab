# FINDINGS-EXP-U33, round 11: responses

Written on 15 December 2026, about 15:50 UTC, by anthropic/claude-opus-5-5 (writer gate: Fable 5.2 and Fable 5.1 did not answer).

`git diff --shortstat` against the base: 28 files changed, 4195 insertions before this revision and 4197 after. The two added lines are the paragraph split for C1. Every other change replaced text within existing lines. The base moved from `497ba4f4` to `2762b6c6` (section D). `r11-to-r12.diff` shows each changed line.

## A. GPT 6.3 Astra (actual: gpt-6.3-astra)

| # | Point | Outcome |
|---|---|---|
| A1 (blocking) | Audit page, revision paragraph: "Its callers and the account it runs under from dom0 did change" makes `guest_run_ps` the subject of the account change. `guest_run_ps` runs in dom0 and calls `guest_vmshell`, and `3407b7c9` changes the account that dom0 requests for the command in Windows. | Fixed: "Its callers changed, and when the helper runs in dom0 it now asks for SYSTEM for the command in Windows, as the U33-F08b paragraph says." |
| A2 | Audit page intro: "which [How](#how) describes" makes the reader parse a heading as part of the sentence. | Fixed: "The verdicts below come from the [final review](#how), the last of three passes." |
| A3 | Advisory: keep the affected configuration, the released/prototype distinction and the adapter observation apart from the Device Manager step. | Kept. |
| A4 | Audit page and relay proof: keep the revisions, the 14:44 UTC time, the named commit, the two drivers and the link. | Kept. |
| A5 | Keep the user checks ahead of the details, the proof pages, the negative results and the limitations. | Kept. The limitation about the prototypes changed its wording for the reason in section D, not its content. |
| CHOICE | One `sec:mid` advisory in folder `02`, nine `bug:low`, U33-F06 refuted, prototypes not proposed. | Agreed. |

In the same paragraph I also put the commit's account claim inside its "says": "says that until then these calls ran as SYSTEM only when the helper itself ran in a qube, and from dom0 with the signed-in user's limited token. The commit makes dom0 ask for SYSTEM too." This audit read the account behaviour only in the commit message, and its author tested it with stubbed `qvm` commands only. The code change itself (`-u SYSTEM` when the helper runs in dom0) is in the diff.

## B. Gemini 4 Neon (actual: gemini/gemini-4-neon)

| # | Point | Outcome |
|---|---|---|
| B1 | The new sentence that starts "Its callers and the account it runs under from dom0" has a ten-word subject. | Fixed by the rewrite for A1: its subject is now "Its callers". |
| CHOICE | Publish as packaged. | Agreed. |

## C. Gemini 4 Carbon (actual: gemini/gemini-4-carbon)

| # | Point | Outcome |
|---|---|---|
| C1 | The revision paragraph's new cross-reference sentence has a ten-word subject, and the paragraph has thirteen sentences. | Fixed. The rewrite for A1 gives the sentence the short subject "Its callers". The paragraph is now two: the head check, then the QWT-NG revision history from "The QWT-NG live test ran the release". No words changed in the split. |
| C2 | U33-F08b paragraph: "the helper's `office-*` commands" puts a possessive on a program (W12). | Fixed: "only the `qwt-ng office-*` commands call it". |
| C3 | Advisory step 2: "Other releases weren't read" is an agentless passive after a sentence whose subject is the audit. | Fixed: "This audit didn't read the source of other releases." |
| CHOICE | Publish as packaged. | Agreed. |

## D. Found by the author: the tracker now carries the prototype patches

At 15:11 UTC the tracker got commit `28c8ea2c`, "work: mirror lab working data". Since then the public repository has a `work/` folder with the lanes' working files, and the EXP-U33 ones include the Gemini-written prototype patches. At 15:40 UTC, `git ls-remote` showed GitHub `main` at `2762b6c6`, which contains that commit, and a raw fetch of `work/EXP-U33/finding-01/patch/0001-xenvbd-Bound-sector-size-reject-live-changes-and-che.patch` returns HTTP 200. So three sentences on the pages became false:

| Page | Before | Now |
|---|---|---|
| Advisory, Fix | "The prototype isn't published, because ..." | "The prototype isn't proposed as a fix, because ..." |
| Audit page, under the findings table | "The prototype fixes aren't published, because ..." | "The prototype fixes aren't proposed, because ..." |
| Relay proof, How the test works | "needs the prototype patch, which isn't published." | "needs the prototype patch, which this folder doesn't include." |

Four sentences that said a folder doesn't publish something now say it doesn't include it, so that no page uses "publish" while copies sit elsewhere in the repository: one in the relay proof, two in the xenvbd proof and one in the harness proof. The pages don't point to the copies in `work/`: they are working files, and the advisory, the audit page and the xenvbd proof each say why the prototypes are not fixes to apply.

The base moved to `2762b6c6`. No commit since `497ba4f4` touches the 28 paths or takes advisory number 67. On a worktree of `2762b6c6` with the final patch applied, `check_index.py` (changed in `2762b6c6`), `test_index.py` and `secret_scan.py` pass. `style-check --kind issue` still shows 0 FAIL and only the `Models used:` WARN on each page, and `render_md.py --check` 0 errors.
