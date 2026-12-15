Title: qvm-backup-restore: a VM archive that fails to extract is logged, but the restore still exits 0 [bug:low]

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
