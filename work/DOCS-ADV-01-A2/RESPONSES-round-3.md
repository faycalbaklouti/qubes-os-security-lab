# DOCS-ADV-01-A2, round 3: responses

Critic: GPT 6.3 Astra (cut pass and reader test). Result: clean, 0 open reader points. This is the last round (`council.py` stops after round 3). 14 cuts: 10 applied as written, 4 rejected. One sentence that the reader would skip was deleted. No author wording was added after this round, so the delivered `docs.patch` differs from the round's cut text only where a cut was rejected and by that one deletion. No cut touched a verbatim block.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | folder-01 README: "This folder lists the active reports." | applied; the heading right below, "The reports, most important first", states the order |
| 2 | folder-01 README: "Start with the [ranked overview][overview] or the [tested workarounds][workarounds]." | applied |
| 3 | 04-HIGH: "Two comments below overstate what the commands do." | applied |
| 4 | 05-HIGH: "compare stock `v4.3.20` with and without the minimal patch `01`" | rejected: "stock `v4.3.20` with ... the minimal patch" contradicts itself, since stock means without a patch; the wording reviewed in round 2 is exact and matches the column names "Stock" and "With the minimal patch" |
| 5 | 06-MEDIUM: "The live test showed this panic." | applied |
| 6 | 08-MEDIUM: "The read-only check below also shows whether the workaround is configured." | applied |
| 7 | 08-MEDIUM: "Dom0 identifies the window's qube by its colored frame and the `[qube-name]` text in the title bar." | rejected: the sentence says what the frame and the name are for, telling the user which qube owns a window; "Dom0 identifies ... by" reads as if dom0 used them to recognise the qube itself |
| 8 | 08-MEDIUM: "In the test screenshots, only the title bar shows the qube's name." | applied |
| 9 | 08-MEDIUM: delete the sentence that restates the effect in "Why it matters" | applied; the lead states the effect |
| 10 | folder-03 README: "On 9 December 2026 the audit added live captures ..." | applied |
| 11 | folder-03 README: delete "The page records one template difference as well." | rejected, as in round 1: without it the two template sentences that follow have no context |
| 12 | VPN 02: "Each section states the exact scope of its tests or source review." | applied; the page's lead says that the other 14 guides were checked in the model or by source reading, and the table names the evidence of each guide |
| 13 | VPN 03: "The test used neither a real VPN nor a guide's kill switch." | applied; the lead names the dummy tunnel |
| 14 | 11 pages: "Run the proof from a repository clone:" | rejected, as in round 1: the command runs only in a clone of this tracker, and the sections around it name upstream repositories |

## Reader questions

1. Package and repository state against the bulletins: checked in round 1 (question 2), with the bulletin texts and the r4.3 index of 18 December 07:23 UTC. No change.
2. Each verification claim against the right revision: the pages name the version that each test ran. Trace 42 and Trace 52 ran the first version of qubes-gui-daemon#193, and the 193-r4 record ran the merged version. The second bare-metal series of 05-HIGH ran the first version of #198, and the 198-revision record ran the revision. The 14 December run of #1000 used the earlier comparison line. #999's live proof used a backport whose two `qubesd` files equal those of the split pull request. #704 and #705 each have the record of their revision. No change.
3. The comments of the two command blocks (04-HIGH, 08-MEDIUM): both blocks come from `main` and stay byte for byte, as the task requires for every command and trace block. Since round 2 the correcting sentences stand before both blocks ("Two comments below overstate what the commands do." on 04-HIGH; "The comments in the block below are older than that test." and the 4.3.21 note on 08-MEDIUM). Changing the comments inside the blocks is left as a follow-up in SUMMARY.md.

## Sentences the reader would skip (answer 6)

| Sentence | Outcome |
|---|---|
| "No advisory in this repository is an official Qubes Security Bulletin." | kept: the folder is named `01-in-qubes-threat-model-qsb`, and no page may pass for an official bulletin |
| "The proof notes come with a JSON verdict.", "The proof index has the matrix of unusual mechanisms `M1` to `M12`.", "Trace 46 is the recorded run." | kept: they carry the links to the proof notes, the verdicts, the proof index and Trace 46 |
| "The maintainer evidence matrix and the historical ledgers record the full provenance ..." | kept: it carries the links to the matrix and the three ledgers |
| "The model line at the end of this page names the reviewers." (VPN 02) | deleted: a pointer with no fact; the model line names the reviewers |
| "Two models reviewed the placement, and both said "promote, MEDIUM"." (folder-01 README) | kept: it is the result of the placement review |
