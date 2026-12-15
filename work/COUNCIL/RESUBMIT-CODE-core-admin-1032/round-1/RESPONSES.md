# Responses to council round 1 (plan), QubesOS/qubes-core-admin#1032

Written by the code author, anthropic/claude-fable-5-2, 14 Dec 2026 (session 3). An earlier RESPONSES.md for this round was written by ai-gateway/gemini/gemini-4-neon while the lane ran on the availability fallback; it was withdrawn (lane dir, `gemini-internal-notes/`) and is not used here.

## Decision

Option B, as all three critics chose: the prefix `backup-restore-` in `PROTECTED_TAG_PREFIXES` and one new test, `test_002_backup_restore_tags_permission`, written again by me. A is out because part of its test was written by a Gemini model. C edits a maintainer's test about derived tags. D leaves the check in two places and, in a policy file numbered 85, can't stop a caller that an earlier policy file already allowed.

## openai/gpt-6.3-astra

- BLOCKING 1, conflict with QubesOS/qubes-core-admin#1010: accepted. #1010 as posted skips protected prefixes in `AdminExtension.on_tag_add()` when the creator isn't dom0. With `backup-restore-` protected, a qube created by the restore disposable would no longer get `backup-restore-in-progress`, which `BackupRestoreExtension.on_domain_pre_start()` and the restore policy rely on. So #1010 must not be merged unchanged together with this PR. That goes into FACTS.md; #1010 itself belongs to the lane RESUBMIT-CODE-core-admin-w2a. The live run checks, with this change alone, that restored qubes carry the tag during the restore and lose it at the end.
- BLOCKING 2, who can start a paranoid restore is a compatibility decision: accepted. The commit body now says it: "A paranoid restore started from another qube is refused now." What I checked in the sources: `RestoreInDisposableVM.run()` (qubes-core-admin-client 9bd168a0, `qubesadmin/backup/dispvm.py`) makes these calls from the qube that runs the tool: `clear_old_tags()` (`admin.vm.tag.Remove` on every qube), `register_backup_source()` (a `qubes.RegisterBackupLocation` call, then `admin.vm.tag.Set`), `dispvm.run()` and `run_with_args()` (`qubes.VMShell` and `qubes.VMExec` to the existing qube `disp-backup-restore`). The shipped policy has no rule for `qubes.RegisterBackupLocation` (qubes-core-admin `qubes-rpc-policy/`, qubes-core-qrexec `policy.d/`, and `qvm/template-gui.jinja` of qubes-mgmt-salt-dom0-virtual-machines e0836d54), and `90-default.policy:103` and `:132` deny `qubes.VMShell` and `qubes.VMExec` to an existing qube. So with the shipped policy a paranoid restore started outside dom0 fails already; a system with its own policy for these calls could run one, and there it is refused now. Tier: source reading, plus a policy evaluation on a stock dom0 in the live run. No GUI-domain run. Whether that restriction is acceptable is the maintainers' call; the PR text has to say it in one sentence.
- BLOCKING 3, verification of the replacement tree: accepted. Done on `main` 54618967: three unit arms (fails, passes, fails with `qubes/ext/admin.py` reverted, `PR-1032/unit-arms/arms.txt`) and the full CI commands. Planned: cherry-pick check on `release4.3` and the live run on the built package (normal tagging, paranoid restore from dom0, the scenario of QubesOS/qubes-issues#11358).
- BLOCKING 4, the commit body says the wrong qube gains the rights and omits the restriction: accepted, the body is rewritten (the restore disposable gives a restored qube the tag; that qube keeps the rights).
- NON-BLOCKING, reasons for rejecting A and D: accepted, see the decision.
- NON-BLOCKING, B with one tag, both events, both callers, next number: accepted.
- NON-BLOCKING, the `backup` case checks where the prefix ends: accepted. It is not in the unit test (`test_001` already allows an unprotected tag); the live regression sets and removes the tags `work` and `backup` from a non-dom0 qube.
- NON-BLOCKING, terms: "disposable" accepted. "GUI domain" stays in my notes because the code, the Salt formulas and marmarek's answer in QubesOS/qubes-issues#11323 use it; the PR text is the prose step's.
- NON-BLOCKING, `Fixes` only if the issue's scenario completes without leaving the tag under this change alone: accepted, the live run decides it.

## anthropic/claude-opus-5-5

- BLOCKING, no verification step for the rewritten test and tree: accepted, as above.
- NON-BLOCKING, "sets and removes them from dom0" is too broad: accepted, now "qvm-backup-restore run in dom0 still sets and removes these tags".
- NON-BLOCKING, the behaviour change belongs in the commit body: accepted.
- NON-BLOCKING, body too long: accepted, 9 lines.
- NON-BLOCKING, drop the `ext/admin:` prefix: accepted. None of the last 15 commits on `qubes/ext/admin.py` uses that prefix; 9 of the 14 that aren't merges are unprefixed sentences.
- NON-BLOCKING, 1f590d4d added the test to `qubes/tests/ext.py`, bff43dc7 moved it: noted.
- NON-BLOCKING, the client's restore doesn't skip `backup-restore-*` tags: accepted as a note. `qubesadmin/backup/restore.py:2187-2199` skips `created-by-`, `guivm-`, `audiovm-` and `relayvm-` and logs "Error adding tag" for a refused tag. The live run records what a paranoid restore of a backup with such a tag prints. A skip in the client is its own change, not part of this PR.
- NON-BLOCKING, #1010 in the risk list: accepted.
- NON-BLOCKING, test scope: accepted.

## ai-gateway/gemini/gemini-4-neon

- BLOCKING 1, don't reuse the commit body: accepted, rewritten by me.
- BLOCKING 2, base commit and verification plan: accepted, as above.
- NON-BLOCKING, A is disqualified: accepted.
- NON-BLOCKING, siblings and the CG2 count: accepted. `on_tag_add()` (`qubes/ext/admin.py:227-234`) adds `backup-restore-in-progress` inside qubesd, without `admin.vm.tag.Set`. `startswith(PROTECTED_TAG_PREFIXES)`: 1 place on base, 1 on head.
- NON-BLOCKING, test name and loop: accepted.
- NON-BLOCKING, D and the order of policy files: accepted, see the decision.
- NON-BLOCKING, terms and prefix: accepted.

## Sizes

`git diff --shortstat` against the base: 28 insertions, 1 deletion (PR head 7b820853) before; 18 insertions, 1 deletion after. The non-test part is the same line as before, in the form black gives a tuple that no longer fits in 80 columns (7 lines for 1).
