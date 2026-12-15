# EXP-U23-ver-04-backup-restore-tags: posted as a PR only (judge JQ-EXP-U23-ver, 2026-12-14)

- PR: https://github.com/QubesOS/qubes-core-admin/pull/1032 "ext/admin: let only dom0 change backup-restore-* tags [sec:low]", head `faycalbaklouti:fix/protect-backup-restore-tags`, base `main` e4f81ba1. Carries `Fixes QubesOS/qubes-issues#11358`.
- No new issue opened (see duplicate decision).
- Signed commit: `7b820853b6ca84bfd2667c3b28c3c27196770a41`, GPG C639016166787AC6, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, tree `6f84e8277ab17e7931bdc4fc24d4457ea6136e41` (identical to the verifier's tested `ed82cb16`; only the message changed). Re-fetched via API: GitHub verification verified/valid, `policy/qubesos/code-signing` success, title and body identical to what was sent, last body line "Written with AI assistance.", 2 balanced folds.
- Proof (republished with corrections): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0ea25f916a5176c6795d8bc7d8d322cc3363e774/proofs/QubesOS__qubes-core-admin__protect-backup-restore-tags/README.md (the verifier's first publication, 6ab79df, claimed the default GUI-domain setup was affected and rated it sec:mid; the new README says that was wrong).

## Priority call: [sec:low], downgraded from the planned [sec:mid]

The planned text said the default `sys-gui` deployment ("default local-rwx") was affected because `85-admin-backup-restore.policy` ships active everywhere. That is wrong: the shipped pillars `pillar/qvm/sys-gui{,-gpu,-vnc}.sls` set `admin-global-permissions: 'rwx'`, which already gives the GUI domain full control. marmarek said exactly this when closing our QubesOS/qubes-issues#11323 as not applicable, so repeating the claim would have repeated that mistake. A default install (dom0 as GUI domain) has no qube that may tag itself. Affected: a GUI domain set up limited (`admin-global-permissions` `ro` or removed; the formula still grants `admin-local-rwx` on itself, and `admin.vm.tag.Set` is a local-scope write method), and paranoid restore of a crafted backup (#11358 path). Gains: list all qubes, create qubes, and rights that matter only while a paranoid restore runs. Both setups are uncommon, hence low; still `sec` because the configured Admin API limit is crossed and this was shown live.

## Duplicate decision: no second issue; the PR fixes our own #11358

Live searches (07:0x and 07:28 UTC) found no report by anyone else of GUI domains self-tagging. Our #11358 describes the dom0-side root cause of the restore path ("AdminExtension protects only created-by-, guivm-, audiovm- and relayvm-"), and this change makes its expected behavior true, so the PR says `Fixes QubesOS/qubes-issues#11358` and explains in its first lines how it differs from our client-side #543 (cleanup at the end of the restore versus not allowing the tag at all) and adds the limited-GUI-domain case. A comment on #11358 was not needed: the PR's Fixes line puts it in the issue's timeline.

## What I changed and why

1. Corrected the security grounds as above and named QubesOS/qubes-issues#11323 so maintainers see we follow the explanation given there.
2. Added the trade-off a maintainer must decide on: `qvm-backup-restore --paranoid-mode` sets these tags itself through the Admin API (`qubesadmin/backup/dispvm.py`), so after the change it works from dom0 (tested live) but would be refused from another management qube.
3. Overlaps checked with `git merge-tree` against all 21 of our open core-admin PRs: #1010 conflicts textually in `qubes/tests/ext_admin.py` and semantically (it filters protected prefixes in `on_tag_add()` for non-dom0 creators, which would drop the restore DisposableVM's dom0-set `tag-created-vm-with=backup-restore-in-progress` and break paranoid restore). #1025 merges cleanly. #1026 touches only the policy. The PR states all of this and says I'll rework #1010 before it can go in together with this one.
4. Visible text shortened; one table with all three arms; decisive lines visible; the live trace and unit tests folded. Commit message: wording about the GUI-domain case corrected, `Fixes QubesOS/qubes-issues#11358` and the Co-authored-by trailer added (tree unchanged).

## Observation (no effect on the claim)

In the patched arm, the GUI domain's `admin.vm.tag.Set` on the out-of-scope qube being restored passed qrexec policy (`rc=0`, refused by qubesd with an empty reply) although the GUI domain had no `backup-restore-mgmt` at that point; with the shipped policies it should have been `Request refused`. Possibly an extra policy file on the shared bare-metal host. The new check refused it either way, and the claim in the PR does not depend on it.

## Follow-up owed (orchestrator)

- Rework QubesOS/qubes-core-admin#1010 so it can be merged together with #1032, for example by letting only dom0 set `tag-created-vm-with` instead of filtering in `on_tag_add()`; resolve the textual conflict in `qubes/tests/ext_admin.py`. Promised publicly in #1032.
