# QubesOS/qubes-core-admin#1032: only dom0 can change `backup-restore-*` tags

Someone who gives the user a malicious backup controls the tags of each qube in it. A paranoid restore with `qvm-backup-restore --paranoid-mode` is meant for backups the user doesn't trust, yet it can leave the tag `backup-restore-mgmt` on a restored qube. That tag gives the qube the Admin API rights of `85-admin-backup-restore.policy`, so it can list every qube and create new ones. I showed this on Qubes OS 4.3.2. The change in QubesOS/qubes-core-admin#1032 lets only dom0 set or remove these tags. For QubesOS/qubes-issues#11358.

**Result: the change stops a qube from handing out the restore tags, and one kind of backup now fails to restore in paranoid mode.** With the signed package, a paranoid restore of a backup whose qube carries `backup-restore-mgmt` left that tag on the restored qube. That qube could then list all qubes and create one. With the change, qubesd refuses the tag, so the restored qube has no such rights. That restore then stops with an error, because the client doesn't skip these tags yet. A paranoid restore of an ordinary backup still completes.

## What ships

| | |
|---|---|
| Base | qubes-core-admin `main` 54618967 |
| Commit 1 | `Let only dom0 change backup-restore-* tags` |
| Commit 2 | `tests: check that only dom0 can change backup-restore-* tags` |
| Tree of commit 2 | `cae9b0d63e92ae0fae5527dd2afe06afd3a0707d` |

Commit 1 adds the prefix to the protected tags in `qubes/ext/admin.py`. Commit 2 adds the tag `backup-restore-mgmt` to the existing protected-tags test. Signing the commits changes their hashes but not the tree. The changed file outside the tests is the same git blob as in the revision the live package was built from. Only the test and the commit messages changed since, so the live run of 14 Dec covers the code that ships. Both commits are in `commits.patch`.

## The live test of 14 Dec

The full record with scripts and logs is [proofs/QubesOS__qubes-core-admin__1032-r2](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/README.md).

| | Signed 4.3.55-1 | With the change | Signed 4.3.55-1 again |
|---|---|---|---|
| A qube tagged `backup-restore-mgmt` adds `backup-restore-mgmt` or `backup-restore-storage` to a qube that is being restored | exit 0, tag set | refused, tag not set | exit 0, tag set |
| The same qube adds the tags `work` and `backup` | exit 0 | exit 0 | exit 0 |
| Paranoid restore, started in dom0, of a backup whose qube carries `backup-restore-mgmt` | exit 0, the restored qube has the tag | exit 1, the restored qube exists without the tag | exit 0, the restored qube has the tag |
| What that restored qube can do through the Admin API | lists all qubes | `qvm-ls` fails, creating a qube fails | lists all qubes, creates a qube |
| Paranoid restore, started in dom0, of a backup whose qube has only the tag `work` | not run | exit 0, `work` restored, no restore tag | not run |

The test ran on a nested Qubes OS 4.3.2 system with Xen 4.19.6-7 and `qubes-core-admin-client` 4.3.36-1, not on real hardware. It is a functional test, so KSM, which was on in the host and off in dom0, doesn't matter: no result here depends on timing or memory. The restore disposable came from `default-mgmt-dvm`. The patched package is the 4.3 branch, version 4.3.55, plus the change. It was built with `rpmbuild` from the spec file of the repository.

The decisive lines come from `logs/run1/` of that record:

```
# signed 4.3.55-1: the paranoid restore, then the restored qube
    restore exit 0
    tags of the restored test-src: audiovm-dom0 backup-restore-mgmt created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-14 work 
    test-src: qvm-ls --raw-list -> anon-whonix debian-13-xfce qubes listed: 29 
# with the change: a qube tagged like the restore disposable, then the paranoid restore
    test-mgmt: qvm-tags test-tgt add backup-restore-mgmt -> qvm-tags: error: Got empty response from qubesd. See journalctl in dom0 for details. exit=1 
    restore exit 1
    tags of the restored test-src: audiovm-dom0 created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-14 work 
```

The tagged restore stops because qubesd refuses the tag. The client then asks whether the tag is there anyway, and the restore policy has no rule for that call:

```
qubesd: WARNING: permission denied for call b'admin.vm.tag.Set'+b'backup-restore-mgmt' (b'disp-backup-restore' -> b'test-src') with payload of 0 bytes
qrexec: admin.vm.tag.Get+backup-restore-mgmt: disp-backup-restore -> test-src: denied: no matching rule found
qvm-backup-restore: error: Service call error: Request refused
```

The client already skips the four prefixes that qubesd protects today. It needs to skip `backup-restore-` as well. Until then, such a backup restores only without paranoid mode, or with that qube left out.

## Checks on each commit, 16 Dec

The commands of the repository's CI ran in a Fedora 41 container on the base and on each commit. They are the test suite, pylint, mypy and black. The results are in `ci.md`.

| Commit | Tests | pylint, mypy, black |
|---|---|---|
| base 54618967 | 1072 passed; 50 ids fail or error | clean |
| 1, the fix | 1072 passed; the same 50 ids | clean |
| 2, the tests | 1072 passed; the same 50 ids | clean |

The count stays at 1072 with commit 2, because the test is an existing one with one more tag. The 50 ids are storage and pool tests. They need loop devices, LVM or ZFS, which the container lacks. Their list is in `failed-ids-base.txt`.

The extended test fails on the base, where `PermissionDenied` is not raised for the new tag. It passes on commit 2 and fails again with the fix reverted, as `arms.txt` shows. The branch merges into `main` fb2b66d8 without conflict, and its test module passes on the merged tree.

## Not covered

- Real hardware.
- A paranoid restore started from a qube other than dom0, such as a GUI domain with its own policy. qubesd now refuses the tag calls of such a qube. Under the default policy, such a qube was already refused the calls it needs first.
- `main` itself was not run live, because it needs a 4.4 dom0. The unit test and the CI commands ran on `main`.
- After the ordinary restore, the qube that holds the backup still carried `backup-restore-storage`. The 4.3.36 client never removes it, and the `main` branch of the client does.

## Files

- `commits.patch`: the two commits, as `git format-patch` writes them.
- `ci.md` and `failed-ids-base.txt`: the CI commands on the base and on each commit.
- `arms.txt`: the three arms of the extended test.

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, the replaced first commit by Claude Opus 5.5 and Gemini 4 Neon, of which only the one line in qubes/ext/admin.py by Claude Opus 5.5 ships, patch by Claude Fable 5.2 and Claude Opus 5.5, live test by Claude Opus 5.5 and Claude Fable 5.2, unit arms and CI by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Opus 5.5, cut-only text review and reader test by GPT 6.3 Astra.

Written with AI assistance: AI models found the bug, wrote the patch and this page and ran the tests, with no check by hand.

<!-- models: QubesOS/qubes-core-admin#1032 -->
## Models used for each step of QubesOS/qubes-core-admin#1032

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Opus 5.5 and Gemini 4 Neon (lane EXP-U23) |
| first head replaced | Claude Opus 5.5 (the changed line of qubes/ext/admin.py, which ships) and Gemini 4 Neon (part of the first test and its verification, which don't ship) |
| patch | Claude Fable 5.2 (the earlier test and the fix commit message, 14 Dec); Claude Opus 5.5 (16 Dec: the tag moved into the existing test, one sentence of the fix message corrected, the split) |
| live test | Claude Opus 5.5 (scripts, first run) and Claude Fable 5.2 (second run, log reading, r2 proof README), 14 Dec |
| unit arms ci | Claude Fable 5.2 (14 Dec); Claude Opus 5.5 (16 Dec, per commit) |
| review | 14 Dec council: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5; 16 Dec: shape round 1 (shrink), then plan, patch and shape rounds: GPT 6.3 Astra |
| text | Claude Opus 5.5 (prose_writer.py in a clean context, claude-opus-5-5); cut-only round: GPT 6.3 Astra (cuts and the fresh-reader test, round 1 clean) |
| decision facts push item | Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-core-admin#1032 -->
