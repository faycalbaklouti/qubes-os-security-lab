# Fact lists for the eight bodies (D1.1), with the source of each claim

Tracker = faycalbaklouti/qubes-os-security-lab. Snapshot = GITHUB-SNAPSHOT of 14 Dec 19:17 UTC. "PR fold 1" = the first `<details>` of the PR body in that snapshot. Every excerpt in a body was cut by script from the named file and line range; renamed strings are listed.

## #11358 ([bug:mid] to [sec:low])

- Kind: SEC-KIND-XFAM final manifest (confirmed sec:low; held until QubesOS/qubes-core-admin-client#543 can be retitled with it). The grounds follow its paragraph, in new words.
- Restore copies the backup's tags except four prefixes: qubes-core-admin-client v4.3.36 `qubesadmin/backup/restore.py` lines 2150-2164 (shared by normal and paranoid restore; in a normal restore dom0 adds the tags itself, which was not run). `finalize_tags()` removes only `backup-restore-in-progress`; `clear_old_tags()` removes the tag at the start of the next paranoid restore: `dispvm.py` lines 162-167 and 244-258.
- Rights of the tag: qubes-core-admin v4.3.53 `qubes-rpc-policy/85-admin-backup-restore.policy` lines 4-12 (create AppVM, StandaloneVM, TemplateVM on dom0; `admin.vm.List` on dom0 and on any qube; two property reads). The header line 4 says the policy is for the DisposableVM that performs the restore.
- Run quoted: tracker fd4738b `proofs/QubesOS__qubes-core-admin-client__543/raw/run-c543c.log` (bare-metal Qubes OS 4.3.2, stock 4.3.36 client). Actual = log lines 29-32 with `e2e-l1-bk3` shown as `test-appvm` (3 occurrences). The log cuts the `admin.vm.List` reply after dom0 and the start of a template entry, so the body does not say "all qubes" for the observed reply.
- Steps: 4 and 5 are the commands of the proof README "What was run". Steps 1 to 3 are standard commands for what the README says in words (tagged in dom0 before `qvm-backup -d`; the log restores the qube under its own name, so it was removed before). Option names checked in `qvm_backup.py`, `qvm_backup_restore.py`, `qvm_tags.py` and `qvm_run.py` of v4.3.36.
- Proof link: the body says PROOF_URL. The proof README at fd4738b still has the sentence "A backup whose qubes.xml carries the tag ... was not tried", which contradicts the run. The corrected folder (one sentence changed, as the SEC-KIND-XFAM manifests ask) is in this lane's proof-for-publish/QubesOS__qubes-core-admin-client__543/, and the queue item asks the judge to publish it, to apply the held items for #543, and to apply this body and title in the same step.
- QubesOS/qubes-core-admin#1026 (open, ours) is linked in the timeline because it mentions this issue. It fixes QubesOS/qubes-issues#8481, not this issue, so the body doesn't list it.
- Finding in the model line: attribution.json gives Claude Opus 5.5 and Gemini 4 Neon through lane EXP-U23 (12-14 Dec), inherited from QubesOS/qubes-core-admin#1032. The issue was opened on 10 Dec, before that lane, so the line adds "unknown (original)".
- Not tested: creating a qube from the restored qube; a normal restore of the same backup; a restore with a modified restore disposable.
- Fold (cut by script, carriage returns removed): tracker fd4738b `proofs/QubesOS__qubes-core-admin-client__543/raw/run-c543c.log`, lines 20-32; a `[...]` line marks each gap. Renamed in the excerpt: `e2e-l1-mgmtdvm` to `mgmt-dvm` (1), `e2e-l1-tpl` to `mgmt-template` (1), `e2e-l1-store` to `backup-qube` (1), `e2e-l1-bk3` to `test-appvm` (4).

## Round-3 changes (Claude Opus 5.5, 15 Dec 2026), with sources

- Setup: `management_dispvm` must name a disposable template. qubes-core-admin v4.3.53 `qubes/app.py` line 897 (`default=None`); the run set it (fold line 1, proof README "What was run"). `default-mgmt-dvm` is an example name only.
- Step 2 `--yes`: qubes-core-admin-client v4.3.36 `qubesadmin/tools/qvm_backup.py` line 43 (`--yes`, `-y`); lines 56 and 63 for `--dest-vm` and `--passphrase-file`.
- Full-log link: tracker fd4738b (on origin/main) `proofs/QubesOS__qubes-core-admin-client__543/raw/run-c543c.log`, unchanged in the corrected folder.
- Corrected README: proof-for-publish/QubesOS__qubes-core-admin-client__543/README.md differs from tracker main only in lines 45-46, the "Not covered" sentence (diff -r on 15 Dec).
- Removed: the normal-restore sentence. Review list: only models with a record (RESPONSES-round-2.md NB12).

## Round-4 changes (Claude Opus 5.5, 15 Dec 2026), with sources

- Steps: only the two commands of the recorded run (proof README "What was run"); the preparation as the README describes it (tag set in dom0 before `qvm-backup`). Preconditions from the code: a taken name makes the restore rename or skip the qube (qubes-core-admin-client v4.3.36 `qubesadmin/backup/restore.py` lines 1649-1660, default `rename_conflicting = True` at line 880); `management_dispvm` has no default (qubes-core-admin v4.3.53 `qubes/app.py` line 897).
- "meant to defend against an untrusted backup": `qvm_backup_restore.py` v4.3.36, help of `--paranoid-mode`: "Isolate restore process in a DispVM, defend against untrusted backup".
- "The next paranoid restore clears it": `qubesadmin/backup/dispvm.py` v4.3.36 `clear_old_tags()` (line 162).
- Expected: policy header line "## Allow selected DisposableVM perform "paranoid backup restore"" (85-admin-backup-restore.policy v4.3.53).

## Round-5 changes (Claude Opus 5.5, 15 Dec 2026), with sources

- Restore command: proof README of QubesOS/qubes-core-admin-client#543, line 19 ("qvm-backup-restore --paranoid-mode --auto-close --passphrase-file pass -d e2e-l1-store /home/user/bk/qubes-backup-2026-12-12T094930"); the log line omits the passphrase option.
- Step 2 `qvm-tags test-appvm list`: syntax "qvm-tags VMNAME {list,ls,l,add,a,set,del,d,unset,u}" checked read-only with `qvm-tags --help` and `qvm-tags dom0 list` on e2e1-lab3-dom0 (boot_id 33e4926b-c98c-44f0-89a8-6bf69224af8b), 15 Dec about 15:35 UTC; nothing changed on the lab. The run listed the tags with its harness (log line 29).
- "From the code, I expect the next paranoid restore to clear it": restore code checked on 14 Dec (restore.py v4.3.36 lines 2150-2164, dispvm.py clear_old_tags); not observed in the run.
- Raw-log link `PROOF_BASE/raw/run-c543c.log`: proof_step.py replaces PROOF_BASE with the folder of the published README, so the raw log and the README link the same corrected commit.
- Model line: Gemini 4 Carbon from plan council round 3 (its B2 set the title decision).
