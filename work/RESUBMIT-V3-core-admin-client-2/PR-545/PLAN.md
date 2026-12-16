# PR 545 (QubesOS/qubes-core-admin-client): plan for the rewrite (code and text)

Writer: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-client-2), 16 Dec 2026. The earlier rework plan of lane RESUBMIT-CODE-core-admin-client-w2b was read as input; its code is not reused (its transcript is not readable from this host).

## Problem

A restore that fails to extract one archive logs `ERROR: unable to extract files for ...` but still ends with `-> Done.` and exit 0, so the user (and the GUI, which shows "finished successfully") can't tell that a qube came back incomplete. QubesOS/qubes-issues#11402 reports this for the inner extraction worker; #5393 is a user's report of the same symptom (gzip "unexpected end of file" on vm10/private.img.044, then the success popup, then the restored qube failed to start).

Today's PR #545 (head 553dbb36, base 9bd168a0) does that and four other things in 2 commits, +117/-12 in 6 files, with no test in the repository: an scrypt parameter bound with a new `--ignore-scrypt-limits` option (#11401), a chunked 32 MiB read of `qubes.xml` (no issue, and the file is HMAC-checked before it is read), a missing-volume check for `--verify-only` (#11383, part of #3498's open design question), and discard handlers for `--verify-only`. The first commit's message holds markdown bullets, bare `#4683` references and "Tested with ..." narration.

## Owner

`ExtractWorker3` (qubesadmin/backup/restore.py). Its exit code is the only failure signal `_restore_vm_data()` reads ("unable to extract the qubes backup. Check extracting process errors."), and `restore_do()` already turns that into "Error extracting data, restored qubes may be incomplete" (marmarek's #520). Inside the worker, `cleanup_tar2()` is the one place that decides an archive failed (tar's return code) and logs it; `check_processes()` and the "Unexpected file" path end in `cleanup_tar2(terminate=True)`, so they reach the same branch. Existing helper reused: that branch and its message. Places this patch will change: `ExtractWorker3.__init__` (one attribute), `cleanup_tar2()` (failure condition, flag), `run()` (exit code).

## Options

A. Keep the PR as is: five behaviours in one review, no repository tests, size far over the client's median commit (9 non-test lines). Fails one-problem-per-PR and the shape review.

B. Narrow to #11402 (recommended).
   - `cleanup_tar2()` treats an archive as failed when tar exits non-zero or the joined data import process exits non-zero (for dom0's home on an uncompressed backup, the extract step is `cat`, which exits 0 when the import fails), sets a flag, and forgets the joined import process so the next archive isn't judged by it.
   - `run()` exits 1 after `__run__()` returns when the flag is set (`sys.exit(1)`; the failures are already logged, so no extra traceback). The worker still processes the remaining archives.
   - `_handle_volume_data()` stays as it is: it can run inside the worker for whole-directory archives (`handle_dir()`), where a re-raise would stop the remaining archives. A truncated volume already fails through tar.
   - About 8 non-test lines in one file. Base: current main e0746d6 (restore.py unchanged since 9bd168a0; the old base fails CI pylint, fixed on main by 38dc70d).
   - Tests in `qubesadmin/tests/backup/restore.py`, `TC_00_BackupRestore`: run the real worker (unencrypted, uncompressed) on small files in a temporary directory: (1) a broken archive for one qube's volume, then a good one for another: exit code 1, the good one still imported; (2) a dom0-home archive whose import handler raises, extracted by `cat`: exit code 1. Both fail on main. One test commit after the fix commit.
   - Title `backup/restore: don't report success when an archive fails [bug:low]`, the tag of #11402 (an issue and its fix PR share a tag). `Fixes QubesOS/qubes-issues#11402`.

C. Narrow to #11383 (missing volumes in `--verify-only`). Depends on #3498's open design question (check the volumes listed in qubes.xml, or add a file list to new backups), which no maintainer has answered, and needs option A's discard handlers too, so it is bigger than B.

## Maintainers' preference: B

- One problem per PR and small commits: the repository guide (median client commit changes 9 non-test lines; marmarek on #520: "please drop this change from the PR to ease testing").
- User-reported problems first (marmarek, qubes-devel msg06016): #5393 is a user report of this symptom.
- It finishes marmarek's #520 ("do not report success when extracting data failed") for the path inside the worker, with #520's own message.
- Server-side or existing checks are not duplicated: the flag is set where the failure is already logged; no second place decides that an archive failed.

## What happens to the rest

No new PRs (non-security submissions are stopped). Tracker note in this lane: the scrypt bound (#11401, CPU nuisance only), the chunked qubes.xml read (dropped: no attacker controls an HMAC-checked file), the missing-volume check and verify-only handlers (#11383, #3498). Orchestrator note: #11383 and #11401 name #545 as their fix in their bodies and carry "pr submitted"; the judge corrects those lines when this revision goes out.

## Text

Visible: what breaks (restore says Done and exits 0 after an archive failed), who hits it (any restore with a broken or truncated archive, e.g. #5393), the cause (the worker exits 0), what changes (non-zero exit after the remaining archives, so qvm-backup-restore and the GUI report the error from #520). Testing fold: unit tests (three arms) and CI on each commit, the live restore of backups missing a chunk (stock, patched, fix reverted) plus honest restores, the untested paranoid-mode path, proof link. Trailers: `Fixes QubesOS/qubes-issues#11402`, `Related to QubesOS/qubes-issues#5393`, the one-sentence disclosure.

## Must keep working

Honest restores (a qube and dom0's home, compressed and not) exit 0 and restore the data; `--verify-only` on an honest backup exits 0; after a failed archive the remaining archives are still restored; the paranoid-mode restore runs the same code inside the disposable (not tested live).

## Proof

Live: a Qubes OS 4.3.2 dom0 in a shared lab, throwaway qube, no package swap: `qvm-backup-restore` run from source trees (main e0746d6, this branch, this branch with the fix reverted) and the installed 4.3.36 package, on uncompressed backups of dom0's home and of a qube, each repacked without its second chunk, plus the same backups complete.
## Decision after round 1 (council: GPT 6.3 Astra)

Option B, with the critic's correction: cleanup_tar2() also counts terminate=True as a failure (every such caller follows a failure). Title "backup/restore: exit with an error when extraction fails [bug:low]". Three tests in TC_00_BackupRestore running the real worker: broken archive then a good one (exit 1, good one imported), dom0 home import failure with cat (exit 1), unexpected chunk (exit 1). Live proof: the 4.3.36 backport built as RPMs, installed on a Qubes OS 4.3.2 dom0 (stock, fix, stock again), restores of backups missing their second chunk (uncompressed qube, compressed qube, dom0 home), --verify-only and restores of the intact backups with contents compared by sha256. Branch r545: 2 commits, 10+/1- code and 67 test lines (posted: 6 files, 117+/12-).
