# Round 4 (issue) responses: QubesOS/qubes-issues#11358

Author: anthropic/claude-opus-5-5. Critic: GPT 6.3 Astra (cut and reader, body and title). Granted by the orchestrator (GRANT-ROUND-4, 16 Dec 04:20Z).

## Inputs
- body.md: body.r4-candidate.md from round 3, with one change: the proof permalink now points at tracker commit e6eca9895, which the publisher used in the queued body at 04:20Z (it adds the per-step model list; the page is otherwise unchanged).
- title.txt: round 3's cut-title.txt, unchanged.

## Cuts (4 on the body, 0 on the title)
- Kept: "This requires the opt-in `qvm-backup-restore --paranoid-mode` for untrusted backups." (the four grounds stay in the first paragraph), "The restored qube keeps the tag and can list all qubes.", and the cause point without its "Cause:" label.
- Reverted: "The restored qube has no `backup-restore-mgmt` tag and gets `Request refused` from `admin.vm.List`." The style checker flags that merge (W11 identifier density, [high]), as it did for a similar cut in round 3. The body keeps the input's two sentences: "The restored qube has no `backup-restore-mgmt` tag. Its `admin.vm.List` call gets `Request refused`." This is the only change to the cut text.

## Readers
- Body reader: clean, lead restated. Its questions (failed or interrupted restores, each fix on its own) are for the fix PRs, QubesOS/qubes-core-admin-client#543 and QubesOS/qubes-core-admin#1032. No change.
- Title reader: clean under the 04:19Z gate (a title answers question 1 only). No change.

## Style check
0 failures, 0 warnings after the revert (1 W11 warning on the plain cut text).
