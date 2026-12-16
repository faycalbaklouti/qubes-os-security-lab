# Facts: QubesOS/qubes-core-admin-client#545 (backup/restore: exit with an error when extraction fails [bug:low])

This revision replaces the PR's earlier content. The PR used to combine five changes (scrypt limits, a qubes.xml size limit, a missing-volume check for --verify-only, verify-only discard handlers, failed-archive tracking); it now carries only the last one, the fix for QubesOS/qubes-issues#11402. The other changes are not part of it any more (do not mention them in the body).

## Symptom
qvm-backup-restore can report success ("-> Done.", exit code 0) after it failed to extract an archive, so a restored qube may be incomplete while the restore says it succeeded. The error is logged ("unable to extract files for ..."), but the exit code and the final message say success. A user reported a similar failure in QubesOS/qubes-issues#5393 (gzip "unexpected end of file" on a private.img chunk, then a "finished successfully" message, then the restored qube failed to start).

## Who and when
Restores where one archive of the backup is broken or truncated (for example a chunk missing), with compressed or uncompressed backups, for a qube's volume or for dom0's home.

## Cause
The extraction worker logs a failed archive and goes on with the next one, but then exits 0. _restore_vm_data() only checks the worker's exit code, so restore_do() never sees the failure. (restore_do() already turns a non-zero worker exit into "Error extracting data, restored qubes may be incomplete", added by #520.)

## The change
The worker remembers a failure in cleanup_tar2(), where it is already logged, and exits 1 after processing the remaining archives, so qvm-backup-restore reports the error and exits non-zero. Counted as failures: tar exiting non-zero, a forced termination (only done after a failure), and the data import process exiting non-zero (for an uncompressed dom0 home the extract step is "cat", which can exit 0 even if the import fails). The import process is cleared after it is joined, so it doesn't affect the next archive. 10 lines in one file. Commits: the fix, then two tests in TC_00_BackupRestore running the real worker (broken archive then a good one: exit 1 and the good one still imported; dom0 home whose import fails: exit 1). The forced-termination condition has no test of its own (a test of it was removed in the final shape review because it checked an internal flag, not the exit status).

## Why this design
The worker's exit code is the existing signal that restore_do() turns into an error; the flag is set where the failure is already decided and logged, so there is no second place deciding that an archive failed. Later archives are still restored.

## Verification
- Live, built as shipped, on a Qubes OS 4.3.2 dom0 (nested lab on KVM, KSM on at L0; not a timing test). Packages: release4.3 (v4.3.36) plus #520's commit 31cea81 built as RPMs ("main's restore behaviour", before) and the same plus this fix (after); the signed stock 4.3.36 RPMs were reinstalled at the end (rpm -V clean). main itself does not install on R4.3. Backups made with qvm-backup from a throwaway qube with a 150 MiB file in its private volume (uncompressed and compressed) and from dom0's home with a 150 MiB file, each repacked without its second data chunk.
- Results (exit code of qvm-backup-restore):
  | backup | 4.3.36 + #520 | + this fix |
  | qube, uncompressed, second chunk missing | 0, "-> Done." | 1 |
  | qube, compressed, second chunk missing | 0, "-> Done." | 1 |
  | dom0 home, uncompressed, second chunk missing | 0, "-> Done." | 1 |
  | intact backups: --verify-only (qube both ways, dom0) and full restore | 0 | 0; restored qube file and dom0 file match the originals by sha256 |
  Decisive lines, before: "qubesadmin.backup.extract: ERROR: unable to extract files for .../vm22/private.img.000" followed by "qubesadmin.backup: -> Done." and exit=0; after: same ERROR line, then "qvm-backup-restore: error: Error extracting data, restored qubes may be incomplete: unable to extract the qubes backup. Check extracting process errors." and exit=1.
  In all cases the truncated data is still written (the restored dom0 file had 104856576 of 157286400 bytes); the change makes the restore report it.
- Stock 4.3.36 (without #520) also exits 0 on the truncated qube backups (first live run in this lane).
- Unit tests (CI image from GitLab's qubesos-ci): the two new tests fail on main e0746d6 (the worker exits 0), pass on the branch, fail with the fix reverted.
- CI jobs (pylint, full run-tests with ENABLE_SLOW_TESTS=1) on main and each commit: pylint 10.00/10; run-tests errors only where main has them (test_300_r4_no_space twice, which needs a tmpfs mount the container doesn't allow).
- Not covered: --paranoid-mode restores (same worker code, run inside the restore disposable); the GUI restore tool's message was not checked. A volume import that fails inside _handle_volume_data() while tar succeeds is still only logged (separate issue).
- Proof: PROOF_URL

## References
Fixes QubesOS/qubes-issues#11402
Related to QubesOS/qubes-issues#5393
