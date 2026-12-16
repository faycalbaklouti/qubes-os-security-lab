# QubesOS/qubes-core-admin#1032: only dom0 can change `backup-restore-*` tags

Record of the revised pull request, 16 Dec 2026. For QubesOS/qubes-issues#11358. The live test of 14 Dec ran on the change that ships. This page names the two commits that replace the PR's commit, the checks run on each of them, and the model behind each step.

**Result: the change stops a qube from handing out the restore tags, and one kind of backup now fails to restore in paranoid mode.** With the signed package, a paranoid restore of a backup whose qube carries `backup-restore-mgmt` left that tag on the restored qube, which could then list all qubes and create one. With the change qubesd refuses the tag, so the restored qube has no such rights. That restore then stops with an error, because the client doesn't skip these tags yet. A paranoid restore of an ordinary backup still completes.

## What ships

| | |
|---|---|
| Base | qubes-core-admin `main` 54618967 |
| Commit 1 | `Let only dom0 change backup-restore-* tags` (`qubes/ext/admin.py`) |
| Commit 2 | `tests: check that only dom0 can change backup-restore-* tags` (`qubes/tests/ext_admin.py`: `backup-restore-mgmt` joins the tags of the existing `test_001_derived_tags_permission`) |
| Tree of commit 2 | `cae9b0d63e92ae0fae5527dd2afe06afd3a0707d` |

Signing the commits changes their hashes but not the tree. `qubes/ext/admin.py` is the same file as in the revision the live test of 14 Dec was built from (blob 2c3b2436); the live package was the 4.3 branch plus this same one-line change. Only the test and the commit messages changed since, so the run is not repeated. Both commits are in `commits.patch`.

## The live test of 14 Dec

Full record, scripts and logs: [proofs/QubesOS__qubes-core-admin__1032-r2](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/README.md).

| | Signed 4.3.55-1 | With the change | Signed 4.3.55-1 again |
|---|---|---|---|
| A qube tagged `backup-restore-mgmt` adds `backup-restore-mgmt` or `backup-restore-storage` to a qube that is being restored | exit 0, tag set | refused, tag not set | exit 0, tag set |
| The same qube adds the tags `work` and `backup` | exit 0 | exit 0 | exit 0 |
| Paranoid restore, started in dom0, of a backup whose qube carries `backup-restore-mgmt` | exit 0, the restored qube has the tag | exit 1, the restored qube exists without the tag | exit 0, the restored qube has the tag |
| What that restored qube can do through the Admin API | lists all qubes | `qvm-ls` fails, creating a qube fails | lists all qubes, creates a qube |
| Paranoid restore, started in dom0, of a backup whose qube has only the tag `work` | not run | exit 0, `work` restored, no restore tag | not run |

The system was a nested Qubes OS 4.3.2 (Xen 4.19.6-7, KSM on in the host and off in dom0), not real hardware, with `qubes-core-admin-client` 4.3.36-1 and the restore disposable from `default-mgmt-dvm`. The patched package was the 4.3 branch (4.3.55) plus the change, built with `rpmbuild` from the repository's spec.

The decisive lines (`logs/run1/s1032-stock.log` and `s1032-patched.log` of the record above):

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

Why the tagged restore stops: qubesd refuses the tag, then the client asks whether the tag is there anyway, and the restore policy has no rule for that call (`logs/run1/s1032-patched.journal-tag-calls.txt`):

```
qubesd: WARNING: permission denied for call b'admin.vm.tag.Set'+b'backup-restore-mgmt' (b'disp-backup-restore' -> b'test-src') with payload of 0 bytes
qrexec: admin.vm.tag.Get+backup-restore-mgmt: disp-backup-restore -> test-src: denied: no matching rule found
qvm-backup-restore: error: Service call error: Request refused
```

The client already skips the four prefixes qubesd protects today, and it needs to skip `backup-restore-` as well. Until then such a backup restores only without paranoid mode, or with that qube left out.

## Checks on each commit, 16 Dec

CI's commands (`./run-tests`, pylint, mypy, black `-l80`) ran in the Fedora 41 test container on the base and on each commit (`ci.md`):

| Commit | Tests | pylint, mypy, black |
|---|---|---|
| base 54618967 | 1072 passed; 50 ids fail or error (`failed-ids-base.txt`) | clean |
| 1, the fix | 1072 passed; the same 50 ids | clean |
| 2, the tests | 1072 passed; the same 50 ids | clean |

The count stays at 1072 with commit 2 because the test is an existing one with one more tag. The 50 ids are storage and pool tests that need loop devices, LVM or ZFS, which the container lacks.

The three arms of `test_001_derived_tags_permission` (`arms.txt`): it fails on the base with the extended test (`PermissionDenied not raised` for the new tag), passes on commit 2, and fails with `qubes/ext/admin.py` reverted. The branch merges into `main` fb2b66d8 without conflict, and `qubes/tests/ext_admin.py` passes on the merged tree.

## Not covered

- Real hardware.
- A paranoid restore started from a qube other than dom0, such as a GUI domain with its own policy. qubesd now refuses that qube's tag calls. Under the default policy such a qube was already refused the calls it needs first (part D of the record above).
- `main` itself was not run live, because it needs a 4.4 dom0. The unit test and CI's commands ran on `main`.
- After the ordinary restore, the qube that holds the backup still carried `backup-restore-storage`: the 4.3.36 client never removes it, and the client's `main` branch does.

## Models used for each step

| Step | Model |
|---|---|
| Finding | Claude Opus 5.5 and Gemini 4 Neon |
| The PR's first commit (replaced) and its verification | Claude Opus 5.5 wrote the changed line of `qubes/ext/admin.py`, which ships; Gemini 4 Neon wrote part of the first test and verified it, and none of that ships |
| Patch (14 Dec): the earlier test and the fix commit message | Claude Fable 5.2 |
| Revision (16 Dec): the tag moved into the existing test, one sentence of the fix message corrected, the split into two commits | Claude Opus 5.5 |
| Live test (14 Dec) | Claude Opus 5.5 wrote the scripts and ran the first run; Claude Fable 5.2 read every log, ran the second run and wrote the record linked above |
| Unit arms and CI | Claude Fable 5.2 (14 Dec); Claude Opus 5.5 (16 Dec, each commit) |
| Code review | 14 Dec, four rounds: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5; 16 Dec, a shape round (shrink: the test copied an existing one), then plan, patch and shape rounds on the revision: GPT 6.3 Astra |
| PR text | Claude Opus 5.5, written in a clean context from the fact sheet; cut-only review: PROSE_CRITIC |
| This page | Claude Opus 5.5 |

No person checked these steps by hand.

## Files

- `commits.patch`: the two commits, as `git format-patch` writes them.
- `ci.md`, `failed-ids-base.txt`: CI's commands on the base and on each commit.
- `arms.txt`: the three arms of the extended test.
