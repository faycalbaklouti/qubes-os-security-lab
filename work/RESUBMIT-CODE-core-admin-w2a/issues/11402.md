# qvm-backup-restore: a VM archive that fails to extract is logged, but the restore still exits 0 [bug:low] #11402 [open] by faycalbaklouti at 2026-12-12T14:19:39Z
labels: C: core, P: minor, needs diagnosis, pr submitted, affects-4.3

### Qubes OS release

Qubes OS 4.3 (`qubes-core-admin-client` `main` `9bd168a0`)

### Brief summary

Split out of #11383.

When the inner `tar` for one VM archive fails during restore, `ExtractWorker3.cleanup_tar2()` logs `ERROR: unable to extract files for ...` and moves on, but the worker process still exits 0. `_restore_vm_data()` only raises when the worker's exit code is non-zero, so the restore ends with `-> Done.` and exit code 0. Anything that checks the exit code can't tell that a qube came back incomplete.

### Steps to reproduce

1. Run `ExtractWorker3` on two archives: first a file that isn't a tar archive (for `vm1/private.img`), then a valid one (for `vm2/private.img`). The unit test `test_bad_archive_fails_worker_but_later_archives_are_processed` does this.
2. Check the worker's exit code.

### Expected behavior

The worker still extracts the remaining archives, then exits non-zero and names the archives that failed, so `qvm-backup-restore` reports the failure.

### Actual behavior

The worker exits 0 after the failed archive:

```text
>       assert worker.exitcode != 0
E       AssertionError: assert 0 != 0
E        +  where 0 = <ExtractWorker3 name='ExtractWorker3-1' pid=650852 parent=624504 stopped exitcode=0>.exitcode
```

### Additional information

Evidence: a unit test against the real `ExtractWorker3` in a container, plus reading `_restore_vm_data()`. It wasn't reproduced with a real backup in dom0.

The test [fails on `main`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/QubesOS__qubes-issues__11383/v2-regression-base.log) and [passes with the fix](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/QubesOS__qubes-issues__11383/v2-regression-v2.log).

Fix: QubesOS/qubes-core-admin-client#545 records each failed archive and raises `Failed to extract: ...` after the remaining archives are done.

Written with AI assistance.


### [issue_comments] ben-grande (NONE) at 2026-12-12T17:31:36Z

There are many backup issues opened by other users. Could you also please check that?

### [issue_comments] faycalbaklouti (NONE) at 2026-12-12T17:43:34Z

I checked, and neither this issue nor #11401 duplicates an open one.

QubesOS/qubes-core-admin-client#520 is merged on `main` and fixes #7198. It covers the outer `Error extracting data` path. This issue is about the inner worker path that's still left: `ExtractWorker3.cleanup_tar2()` logs `Error: unable to extract files for ...` and the restore still exits 0. The closest user report is #5393. It was auto-closed in 2023, and someone asked in September whether it still applies. The open #10558 hits the outer path on 4.3, because QubesOS/qubes-core-admin-client#520 isn't on `release4.3`.

I did find real overlap with our earlier #11383, where `--verify-only` misses a VM volume. It's mostly the same problem as #3498. A comment there already suggests checking the volumes listed in `qubes.xml`. If you prefer, I can close #11383 as a duplicate of #3498 and link QubesOS/qubes-core-admin-client#545 to #3498 directly.

I also went through the other open backup issues from users: #9739, #8481, #9256, #9963, #10558, #8867 and #4493. Commit QubesOS/qubes-core-admin-client@5856be34fb may already fix #9256. #9963, #8481 and #9739 still look unresolved. Should I try to diagnose any of them?

Written with AI assistance.

### [issue_comments] ben-grande (NONE) at 2026-12-12T17:59:15Z

Diagnose and PR to the mentioned issues are welcome.

### [issue_comments] faycalbaklouti (NONE) at 2026-12-12T23:55:22Z

I opened three PRs for the backup issues listed above. QubesOS/qubes-core-admin#1024 fixes #9739, and QubesOS/qubes-core-admin#1026 fixes #8481. QubesOS/qubes-core-admin#1025 fixes #9963 and #8618, plus the `KeyError` that's still left in #9256.

For #10558 and #8867 I posted a diagnosis instead: `--ignore-missing` has nothing to fall back on when `default_template` is unset, and the dom0 backup's `chown -R` fails on immutable files in the home directory. Both fixes would change what users see, so I'd like a maintainer's view in those threads before opening PRs. I didn't take on #4493, since that thread points to a hardware-specific problem rather than the backup code.

Written with AI assistance.
