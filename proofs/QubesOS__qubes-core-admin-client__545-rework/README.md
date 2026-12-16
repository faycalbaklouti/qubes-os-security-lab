# qubes-core-admin-client#545: restore exits with an error when extraction fails

PR: https://github.com/QubesOS/qubes-core-admin-client/pull/545, branch `fix/backup-restore-scrypt-xml-tar`. This revision narrows the PR to one fix (QubesOS/qubes-issues#11402), rebased on `main` e0746d6:

-  backup/restore: exit with an error when extraction fails
-  tests: check the worker's exit code after extraction fails
/bin/sh: 1: %h: not found

Tree of the final branch: `00e97786f274ffc44ec1f58fa4b49ca8b2bc3360`.

## What breaks

When one archive of a backup is broken or truncated, `qvm-backup-restore` logs `unable to extract files for ...` but still prints `-> Done.` and exits 0. The extraction worker logs the failure and goes on with the next archive, then exits 0, and `_restore_vm_data()` only looks at its exit code. With the fix the worker exits 1 after processing the remaining archives, so `restore_do()` (since #520) reports `Error extracting data, restored qubes may be incomplete` and the tool exits 1.

## Live test, built as shipped (16 Dec)

Qubes OS 4.3.2 dom0 running as a KVM guest (`logs/environment.txt`), `qubes-core-dom0` 4.3.53. `main` packages don't install on R4.3, so the client was built as RPMs from `release4.3` (v4.3.36) plus #520's commit 31cea81 ("4.3.36 + #520", the restore behaviour of `main`), and the same plus this fix. Build script `rpmb.sh`, package hashes `logs/rpm-sha256.txt`. The signed stock 4.3.36 RPMs were reinstalled at the end, `rpm -V` clean (`logs/live/run545-arms520.log`).

Backups (`run545.sh setup`): a throwaway qube with a 150 MiB random file in its private volume, backed up uncompressed and compressed, and dom0's home with a 150 MiB random file, uncompressed. Each was repacked without its second data chunk (`vm22/private.img.001.enc`, `dom0-home/user.001.enc`), plus one repacked with every file as a control (`logs/live/run545-repacks.log`).

| `qvm-backup-restore -p pass ...` | 4.3.36 + #520 | + this fix |
|---|---|---|
| qube, uncompressed, second chunk missing | exit 0, `-> Done.` | exit 1 |
| qube, compressed, second chunk missing | exit 0, `-> Done.` | exit 1 |
| dom0 home, uncompressed, second chunk missing | exit 0, `-> Done.` | exit 1 |
| `--verify-only` of the three intact backups | exit 0 | exit 0 |
| restore of the repacked control backup and of the dom0 backup | exit 0 | exit 0, restored file sha256 `92d4a9fa...` and `9fc6eaa9...` equal to the originals |

In every case the truncated data is still written (the restored dom0 file had 104856576 of 157286400 bytes); the fix makes the restore say so. Per-restore logs: `logs/live/r-main-before-*.log` and `r-main-fix-*.log`; the arm summary is `logs/live/run545-arms520.log`.

Decisive lines (`r-main-before-vm-trunc.log`, `r-main-fix-vm-trunc.log`):

```
before: qubesadmin.backup.extract: ERROR: unable to extract files for .../vm22/private.img.000, tar output:
before: qubesadmin.backup: -> Done.                                             (exit=0)
after:  qubesadmin.backup.extract: ERROR: unable to extract files for .../vm22/private.img.000, tar output:
after:  qvm-backup-restore: error: Error extracting data, restored qubes may be incomplete: unable to extract the qubes backup. Check extracting process errors.   (exit=1)
```

An earlier arm set the same day (`logs/live/run545-arms.log`) ran stock 4.3.36 and 4.3.36 with only this fix (no #520). Stock exits 0 on the truncated qube backups. With the fix alone the worker fails, but 4.3.36's `restore_do()` only logs `Error extracting data: unable to extract the qubes backup` and still prints `-> Done.` with exit 0: the fix needs #520, which is on `main`, and a 4.3 backport would need both. The dom0 restores in that set are invalid (the script put `dom0` before the backup path); they were rerun in the set above.

## Unit tests and CI (16 Dec)

Container: GitLab's `qubesos-ci` image plus the CI jobs' packages (`logs/ci/Containerfile.ci`), as `gitlab-runner`, `ENABLE_SLOW_TESTS=1` (`logs/ci/ci_job.sh`). Three arms (`logs/ci/unit-arms-545.log`): `test_030_extract_broken_archive` and `test_031_extract_import_failed` fail on main e0746d6 (the worker exits 0), pass on the branch, fail with the fix reverted. The other 7 tests of the module pass in all three.

| run | commit | pylint exit | tests run | errors |
|---|---|---|---|---|
| base-e0746d6 | `e0746d6fe3` Merge remote-tracking branch 'origin/pr/549' | 0 | 893 | test_071_validators, test_300_r4_no_space |
| 545-c1 | `b43bb9e4fa` backup/restore: exit with an error when extraction fails | 0 | 893 | test_071_validators, test_300_r4_no_space |
| 545-c2 | `25f939e92f` tests: check the worker's exit code after extraction fails | 0 | 895 | test_071_validators, test_300_r4_no_space |

The CI run of the fix commit used `b43bb9e`, which has the same tree (`8f45f6b5`) as the final fix commit. `test_300_r4_no_space` needs a tmpfs mount the container does not allow; `test_071_validators` fails intermittently on an Xlib connection reset under xvfb (also on main).

## Not covered

- `--paranoid-mode` restores (the same worker code, run inside the restore disposable).
- The GUI restore tool's message.
- A volume import that fails inside `_handle_volume_data()` while tar succeeds is still only logged.
- The forced-termination condition in `cleanup_tar2()` has no test of its own.

Written with AI assistance: AI models ran these tests and wrote this page, and nothing on it was checked by hand.

<!-- models: QubesOS/qubes-core-admin-client#545 -->
## Models used for each step of QubesOS/qubes-core-admin-client#545

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB: found in the 9-12 Dec expansion passes, no session record) |
| verification | Claude Opus 5.5 (EXP-U8-sub and L1-e2e-dom0, 12 Dec, earlier code); Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-client-2, 16 Dec; transcript /srv/lanes/RESUBMIT-V3-core-admin-client-2/out.jsonl on aws2): live runs of the 4.3.36 + #520 backport with and without the fix on a Qubes OS 4.3.2 dom0, unit test arms and CI jobs |
| code | Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-client-2, 16 Dec; transcript /srv/lanes/RESUBMIT-V3-core-admin-client-2/out.jsonl on aws2): all code and tests written again (the posted code by Claude Opus 5.5, EXP-U8-sub, is replaced) |
| review | Claude Opus 5.5 (JQ2-L1, 12 Dec, earlier code), GPT 6.3 Astra (this lane: plan round 1, patch rounds 2 and 3, shape rounds 1 and 2, prose cut and reader round 1) |
| text | Claude Fable 5.1 and Claude Opus 5.5 (prose_writer.py), cut by GPT 6.3 Astra in the prose round; trace fold and disclosure sentence by Claude Opus 5.5 (this lane). Earlier bodies: Claude Opus 5.5 and Gemini 4 Neon, replaced |
| kind judgement | [bug:low], the tag of QubesOS/qubes-issues#11402 that this PR now fixes alone, by Claude Opus 5.5 (this lane); was [bug:mid] when the PR covered five changes |
<!-- /models: QubesOS/qubes-core-admin-client#545 -->
