# QubesOS/qubes-core-admin-client#543: proof for the revised commit

After a paranoid restore of an untrusted backup, a restored qube could keep a permission tag of the restore disposable. With that tag it could list every qube and create qubes through the Admin API in dom0. With this change dom0 removes the tag when the restore ends. The revised commit has the same code lines as the commit tested live on 12 Dec, so that run still covers what ships. This page says what ran, on what, and what didn't.

## What the commit changes

`RestoreInDisposableVM.finalize_tags()` runs in dom0 when a paranoid restore ends, failed restores included. It now also removes the two permission tags, `backup-restore-mgmt` and `backup-restore-storage`, from every qube that is still marked as being restored.

The revised commit is 4dcd78da on `main` e0746d6. Its lines in `qubesadmin/backup/dispvm.py` are the same as in the posted commit 8df821b6. Only the test listing and the commit message differ.

## Live run (12 Dec 2026, bare-metal Qubes OS 4.3.2)

Evidence tier: live, bare metal, as a 4.3 backport. The client from `main` needs a 4.4 dom0, so the commit was cherry-picked onto the 4.3.36 client, where it applies cleanly, and built as RPMs with the repository's spec. dom0 ran the signed qubes-core-dom0 4.3.53 with Xen 4.19.6 and kernel 6.18.64. KSM was off in dom0. The template of the restore disposable had the signed client 4.3.36, so the code that read the backup was unmodified in both arms. Only the client in dom0 differed.

How the backup was made: the source qube was tagged `backup-restore-mgmt` in dom0 before `qvm-backup`, so the backup lists that tag for the qube. The unmodified restore code in the restore disposable sets the tags a backup lists. So it set this one on the restored qube through `admin.vm.tag.Set`, which a modified restore disposable could also call.

These are the commands of each arm, with the qubes called by role. `source` is the qube that was backed up and restored. `backup-store` holds the backup, and `mgmt-dvm` is the template of the restore disposable. The raw log uses lab names for them.

```
qubes-prefs management_dispvm mgmt-dvm
qvm-backup-restore --paranoid-mode --auto-close --passphrase-file pass -d backup-store /home/user/bk/qubes-backup-2026-12-12T094930
qvm-run -p source 'qrexec-client-vm dom0 admin.vm.List'
```

| | stock 4.3.36 in dom0 | 4.3.36 with the commit in dom0 |
|---|---|---|
| restore | exit 0 | exit 0 |
| tags of the restored qube | `audiovm-dom0 backup-restore-mgmt created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-12` | the same without `backup-restore-mgmt` |
| `admin.vm.List` from the restored qube | allowed: lists `dom0 class=AdminVM ...` and the other qubes | `Request refused` |

The restore itself was the normal-use check. It exited 0 in both arms, and the restored qube kept its other tags. Both arms left `backup-restore-storage` on the qube that holds the backup, because the commit changes only restored qubes. The script removed that tag between the arms. At the end it reinstalled the signed 4.3.36 packages, and `rpm -V` was clean.

Full log: `raw/run-c543c.log`. The attempts made earlier that day failed inside the restore disposable for lack of memory. The first proof folder describes them: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fd4738b4c79bb6e577852dd62aece31ed8cc2d2c/proofs/QubesOS__qubes-core-admin-client__543/README.md

## Unit test and CI on the revised commit (15 Dec 2026)

These ran in the CI image GitLab uses (qubesos-ci, digest 01037ac482d8), with the commands of `.gitlab-ci.yml`:

| Run | Result |
|---|---|
| `qubesadmin.tests.backup.dispvm` on `main` with the new test | test_060_finalize_tags fails: the expected Remove calls aren't made |
| the same module on the commit | 17 tests OK |
| on the commit with `dispvm.py` reverted | test_060_finalize_tags fails |
| checks:pylint | 10.00/10 |
| checks:tests (ENABLE_SLOW_TESTS=1) | 893 tests, 2 errors: both are test_300_r4_no_space, which needs `sudo mount` and fails the same way on `main` in that container |

Logs: `ci/`.

## Not covered

- The client from `main` was not installed live, because it needs a 4.4 dom0. The live run used the same code lines on 4.3.36.
- A restore with a modified restore disposable was not tried.
- A backup without the tag was not restored live.

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Claude Opus 5.5 and Gemini 4 Carbon, patch by Claude Opus 5.5, review by Gemini 4 Carbon, Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon, text by Claude Opus 5.5.

Written with AI assistance.
