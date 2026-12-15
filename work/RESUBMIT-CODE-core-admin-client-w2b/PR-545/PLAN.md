# PR 545 (QubesOS/qubes-core-admin-client): plan for the revision

Author of this plan and of the code: Claude Opus 5.5 (lane RESUBMIT-CODE-core-admin-client-w2b), 15 Dec 2026.

## Problem

#545 ("backup/restore: bound scrypt and xml, track tar errors [bug:mid]", head 553dbb36, base main 9bd168a0) carries five separate changes for three issues in 2 commits, +117/-12 non-test lines in 6 files, and no test in the repository:

1. scrypt parameter bound before `scrypt dec -f`, new option `--ignore-scrypt-limits` (+ manpage, dispvm option) - qubes-issues#11401, our code-analysis finding, a CPU nuisance (DoS only).
2. Chunked read of the decompressed `qubes.xml` with a 32 MiB limit - not filed; the file is HMAC-checked before it is read, so no attacker controls it.
3. Missing-volume check against `qubes.xml` (format 4) - qubes-issues#11383, mostly qubes-issues#3498.
4. `--verify-only` now runs the inner tar with discard handlers instead of deleting each file after its HMAC check.
5. A failed archive (inner tar or data import) no longer ends in `-> Done.` and exit 0 - qubes-issues#11402 (both commits).

The body's "12/12 regression tests" ran outside the repository. Rules this breaks: C1.6 (one problem per PR), C3.1 (size), C4.3/C4.5 (tests in the module's fixtures), C3.7 (`failed_files` appended in `check_processes()` and again in `cleanup_tar2()`, then de-duplicated with `dict.fromkeys`), C5.1/C5.3 (markdown bullets, a bare `#4683`, "Tested with ..." in commit 1).

## Options

A. Keep as is. Five behaviours to review at once, no repository tests. Fails C1.6, C4.3 and the shape review.

B. Narrow to change 5: when an archive fails to extract or import, the restore reports it instead of `-> Done.` / exit 0.
   - Owner: `ExtractWorker3`. `cleanup_tar2()` already decides that an archive failed and logs it; `check_processes()` logs a failed helper process. The worker's exit code is the only thing `_restore_vm_data()` reads ("unable to extract the qubes backup. Check extracting process errors."), and `restore_do()` already turns that into "Error extracting data, restored qubes may be incomplete" (merged in #520).
   - Change: one flag set where those two places log the failure; `cleanup_tar2()` also checks the import process's exit code (for dom0's home on an uncompressed backup the extract step is `cat`, which succeeds when the import fails) and forgets the joined process; `_handle_volume_data()` re-raises after logging; `run()` exits 1 after the remaining archives are done (`sys.exit(1)`: the errors are already logged, so no extra traceback). About 12 non-test lines in `qubesadmin/backup/restore.py`.
   - Tests: two in `TC_00_BackupRestore` (`qubesadmin/tests/backup/restore.py`) running the real worker on small archives: a broken tar archive followed by a good one (exit 1, the good one still imported), and a volume whose import fails after reading its data (exit 1).
   - Base: current main e0746d6 (restore.py unchanged since 9bd168a0; pylint W1508 on the old base is fixed on main by 38dc70d).
   - PR becomes `Fixes QubesOS/qubes-issues#11402`, title tag `[bug:low]` (the issue's tag and `P: minor`).

C. Narrow to change 3 (missing volumes, #11383/#3498). #3498 has an open design question (hippalectryon-0, 2 Nov 2026: check volumes listed in qubes.xml, or add a file list to new backups) that marmarek hasn't answered; this PR would decide it for him. Also needs changes 4's verify-only handlers to be useful, so it is bigger than B.

## Preference: B

- One problem per PR (C1.6; family guide: median client commit 9 non-test lines).
- User-reported problem first (marmarek, qubes-devel msg06016): #5393 is a user's report of exactly this ("Error extracting data ... and then 'finished succesfully' popup", the restored qube didn't start); ben-grande on #11402 asked us to look at the backup issues users opened.
- It finishes what marmarek merged in #520 ("Also, do not report success when extracting data failed") for the path inside the worker, using #520's message.
- Scope cuts as marmarek asked on #520: "please drop this change from the PR to ease testing".

## What happens to the rest (tracker notes, no new PRs: non-security work is stopped)

- Changes 1 and 2: tracker note; change 2 is dropped (no attacker).
- Changes 3 and 4: tracker note pointing at #3498, which maintainers label `security`; whether it becomes its own item (after asking marmarek which design on #3498) is the orchestrator's call.
- qubes-issues#11383 and #11401 name #545 as their fix in their bodies; after the revision the judge corrects those lines.

## Must keep working

Honest restores (dom0 home and qubes, compressed and not) exit 0 and restore the data; `--verify-only` on an honest backup exits 0; after a failed archive the remaining archives are still restored; dispvm (paranoid) restores run the same code (not tested live).

## Proof

Qubes OS 4.3.2 dom0 (shared nested lab, throwaway qube, no package swap), restore run from source trees of main, the fix, and the fix reverted (the main client can't be installed on a 4.3 dom0, and release4.3 lacks #520): qube backup and dom0-home backup each missing a second chunk, honest backups restored and verified. Unit tests: three arms; CI's commands in the qubesos-ci image.
