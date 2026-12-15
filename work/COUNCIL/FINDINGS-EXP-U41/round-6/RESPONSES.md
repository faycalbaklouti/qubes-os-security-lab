# Round 6 responses (FINDINGS-EXP-U41, prose)

Author of the revisions: Claude Opus 5.5, 15 Dec 2026 15:12-15:20 UTC.
Artifact: the Markdown part of docs.patch (the seven pages). The other 56 files are still byte for byte the same as in the round-4 artifact (checked again after these revisions).
Diff size: 63 files, 7667 insertions before and after (changes within existing lines).
Checks of the revised text: `lane/checks-round8.txt` (style-check 0 failures on all seven pages, one S6 warning each on the `Models used:` line; render_md.py `--check` 0 errors and 0 warnings).

## GPT 6.3 Astra

BLOCKING

- Advisory 69, step 3 of the check against step 2 of the workaround. Accepted, fixed. Step 3 now reads: "In that case, go through the workaround again from step 1, and recreate the VFs in step 2 even if the host had already set their MAC addresses." So an inconclusive result always ends in recreated VFs, also on a host that set the MAC addresses before the test.

NON-BLOCKING

- Audit page, finding 2, "The feature is opt-in". Accepted. The parent proof says "The user doesn't need to have set `sriov-pool`". New text: "Paranoid mode is opt-in, and the backup supplies the feature without the user setting it. The attack also needs a free VF in dom0 with the PCI vendor and device ID that the backup names, and a user who creates a disposable from the restored disposable template." The preconditions are the ones the advisory lists.
- Advisory 67, "Who is affected", repetition. Accepted: "On a system that runs that code, the attack needs all of the following:".
- Functional proof, opening paragraph. Accepted: "The first pass used container tests, a spec check and two CI jobs of the pull request."
- Round 5 corrections and evidence placement. Kept, no change.
- CHOICE (advisory 67 neutral). Agreed, no change.

## Gemini 4 Neon

- BLOCKING: none. NON-BLOCKING: the round-5 fixes verified; no change asked. VERDICT: ready.

## Gemini 4 Carbon

- BLOCKING: none. NON-BLOCKING: round-5 fixes, placement, ordering, D0 checks and the single-line disclosure verified; no change asked. VERDICT: ready.
