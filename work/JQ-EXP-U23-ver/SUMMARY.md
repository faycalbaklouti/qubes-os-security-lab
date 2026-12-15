# JQ-EXP-U23-ver: judge for EXP-U23-ver items 01 and 04 (2026-12-14, 07:03-07:40 UTC)

Separate judge (maintainer view, clarity, priority, duplicates) for the two verified qubes-core-admin security fixes from lane EXP-U23-ver (its STATUS was `done`). Both items passed after fixes and were posted.

| Item | Decision | Posted | Signed commit | Priority | Issue |
|---|---|---|---|---|---|
| EXP-U23-ver-01-default-dispvm | posted after a packaging fix | https://github.com/QubesOS/qubes-core-admin/pull/1033 | `90386348bde9aaaff53fabd5f11452039dc172c1` | `[sec:low]` (kept) | new: https://github.com/QubesOS/qubes-issues/issues/11414 (Minor bug report, `P: minor`, Bug) |
| EXP-U23-ver-04-backup-restore-tags | posted as PR only, priority corrected | https://github.com/QubesOS/qubes-core-admin/pull/1032 | `7b820853b6ca84bfd2667c3b28c3c27196770a41` | `[sec:low]` (was `[sec:mid]`) | none; `Fixes QubesOS/qubes-issues#11358` (ours) |

Records: `JUDGE-QUEUE/done/EXP-U23-ver-01-default-dispvm.md`, `JUDGE-QUEUE/done/EXP-U23-ver-04-backup-restore-tags.md`. Final texts as sent: `texts/` in this lane dir.

## What the judging changed

- Item 01 would have broken the package build: the new test module was missing from `rpm_spec/core-dom0.spec.in`, which lists every test file. Proven with rpmbuild (Fedora 41 container with core-dom0 build deps): the verifier's commit fails with an unpackaged-file error, the posted tree builds, and its `qubes/ext/backup_restore.py` digest equals the file used in the live arms (`6af925ac`). The verifier had only swapped the file into an installed package.
- Item 04's planned text said the default `sys-gui` setup was affected. The shipped pillars set `admin-global-permissions: 'rwx'` (full control already), as marmarek explained when closing QubesOS/qubes-issues#11323. Only limited GUI domains (`ro` or no global rights) and the paranoid-restore path (#11358) are affected, so `[sec:low]`, and the proof README was corrected publicly.
- Both PRs now state the trade-offs a maintainer has to judge: item 01 drops a legitimate `default_dispvm` naming an existing disposable template in paranoid restores; item 04 makes paranoid restore dom0-only (the client sets these tags itself).
- Two interactions with our own open PRs were found and disclosed in the PR bodies (see follow-ups).

## Gates

- Duplicates: searched live twice (qubes-issues and qubes-core-admin, open and closed, plus our 21 open core-admin PRs, client #543, #11358). None for item 01. For item 04, our own #11358 covers the restore path, so no second issue.
- Maintainer steer: `matrix-inbox.jsonl` has no invisiblethingslab.com message after 2026-12-13T00:25Z (only ben on 12 Dec).
- Proof: live three-arm runs on bare metal (KSM off), five plus three regression checks, three-arm unit tests, and the RPM build (item 01); full traces folded in the PR bodies; untested scope stated (headless wrapper for the restore; item 04's live arm used the 4.3.53 equivalent of the check).
- Overlaps: `git merge-tree` of both commits against all 21 open core-admin PRs: item 04 conflicts with #1010 (`qubes/tests/ext_admin.py`); #1006 and #1018 conflicts come from those branches' own drift from main; item 01 merges cleanly with #1016 (also edits the spec and test list).
- Proof folders republished with `publish_and_push.py`: tracker `0ea25f9` (item 04), `a909faa` (item 01); secret scans passed, lab host names scrubbed.
- Verified through the API after posting: titles, bodies identical to what was sent, last line "Written with AI assistance.", heads equal the signed SHAs, GitHub verification verified/valid, `policy/qubesos/code-signing` success on both; CI and maintainer-tag pending (normal).
- Public actions logged in ACTIONS.md (issue, issue edit, two PRs). No Matrix post (orchestrator's job).

## Follow-ups owed (orchestrator), both promised in the PR bodies

1. QubesOS/qubes-core-admin#1026 (ours): as written it lets the restore DisposableVM call `admin.vm.Create.DispVM` with any existing disposable template, the same exposure as #1033 by another call. Limit it to templates tagged `backup-restore-in-progress` (or drop that part) before it can be merged; consider converting it to draft meanwhile. Security-relevant.
2. QubesOS/qubes-core-admin#1010 (ours): merged together with #1032 it would break paranoid restore (it drops protected-prefix tags from `tag-created-vm-with` of non-dom0 creators, including the restore DisposableVM's dom0-set `backup-restore-in-progress`). Rework, for example letting only dom0 set `tag-created-vm-with`, and resolve the textual conflict in `qubes/tests/ext_admin.py`.
3. From the verifier, unchanged: four halted throwaway qubes and `/root/e2e/EXP-U23-ver` remain on the second bare-metal host until its lock is free (cleanup command in `EXP-U23-ver/SUMMARY.md`).
4. Matrix: one Finished note for the two PRs and the issue is the orchestrator's call.

## Housekeeping

- Local clone and scratch under `/tmp/opencode/JQ-EXP-U23-ver/` deleted after the push; the lab-host git clone in `build/` deleted; RPM build logs and the built RPM kept in `build/rpms/`, proof folders in `proof/`.
- Model: anthropic/claude-opus-5-5 (this judge wrote and polished all public prose itself).
