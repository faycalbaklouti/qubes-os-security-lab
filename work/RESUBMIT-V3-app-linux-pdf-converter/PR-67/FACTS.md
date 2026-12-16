# FACTS for QubesOS/qubes-app-linux-pdf-converter#67 (tree 3d0ea89bf6362d75cf4c95656b0252b6faf711e7)

Title (unchanged): client: archive originals stored on another filesystem [bug:low]
Kind: bug (functional), priority low. No security claim.

## Symptom
- `qvm-convert-pdf` on a PDF stored outside the filesystem of the archive directory (home by default), for example in `/tmp`, which is a tmpfs in Fedora templates, or on another mounted drive, writes the trusted PDF, then fails while moving the original to `~/QubesUntrustedPDFs`:
  `error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'`
- The job is counted as failed (`Total Sanitized Files:  0/1`, exit code 1) and the untrusted original stays next to the trusted PDF.
- The same happens with `--archive <dir>` when the file and the archive directory are on different filesystems.

## Who and when
- Any user converting a PDF that is not on the same filesystem as the archive directory. Reported as QubesOS/qubes-issues#11393. main 7ea66b6 fails.

## Cause
- `Job._archive()` moves the original with `Path.rename()`, which cannot cross filesystems (EXDEV).

## Change
- `Job._archive()` still renames first. Only when the rename fails with EXDEV does it move the file into the archive directory with `shutil.move()`, which copies and deletes.
- `shutil.move()` is given the archive directory, not the full file path. So when a file or a directory of the same name is already in the archive, the cross-filesystem move fails and leaves both in place: it never replaces the old file and never moves the original into that directory. On main this case also fails (with EXDEV), so nothing that failed before now overwrites anything.
- Any other rename error (for example a permission error) fails the job exactly as before.
- On one filesystem nothing changes: the rename still replaces a same-name file in the archive, as on main.

## Why this design (only if a maintainer asks)
- A plain `shutil.move()` in place of the rename (the earlier version of this PR) also changed other cases: it copied after any rename error, and moved the original into a same-name directory. Keeping the rename and falling back only on EXDEV limits the change to the reported failure.

## Commits
1. `client: archive originals stored on another filesystem` (the fix; `Fixes QubesOS/qubes-issues#11393`). 95 tests pass on this commit alone.
2. `tests: archive an original from another filesystem`: two tests in the existing `TC_ClientCancel` class. One makes `os.rename()` fail with EXDEV and checks the original ends up in the archive. The other makes it fail with a permission error and checks the job fails and both the source and the old same-name file in the archive are unchanged. It comes after the fix because the first test fails without it.

## Verification
- Where: Qubes OS 4.3.2 on bare metal, throwaway clone of the Fedora 44 template (used by the client qube and its disposable). RPMs built with the repository's own spec from main 7ea66b6 and from this branch (tree 3d0ea89). Phases: main, this branch, main again. Main and main again agree in every case.
- Before (main) / after (this branch), from logs/live-main.log and logs/live-branch.log on the proof page:
  - PDF in `/tmp` (tmpfs): 0/1, Errno 18, original left in `/tmp` / 1/1, original in `~/QubesUntrustedPDFs`.
  - PDF on a loop-mounted ext4 image: 0/1, Errno 18 / 1/1, archived.
  - `--archive ~/myarchive /tmp/custom.pdf`: 0/1, Errno 18 / 1/1, archived in `~/myarchive`.
  - Two files (one in `/tmp`) and a directory in one call: 3/4 / 4/4.
- Unchanged (same result before and after): PDF in home 1/1; `--in-place` on a `/tmp` file 1/1; same-name file in the archive with the PDF in home: replaced, 1/1; same-name directory in the archive with the PDF in home: 0/1 Errno 21; read-only archive directory with a same-name file: 0/1 Errno 13, old file kept.
- Collisions across filesystems: a same-name file or directory in the archive with the PDF in `/tmp` fails before (Errno 18) and after (`Destination path ... already exists`), and in both cases both files are kept (the old file's sha256 is unchanged, the directory stays empty).
- Unit tests, CI command as an unprivileged user (logs/unit-tests-final-tree.log): main 95 OK; fix commit 95 OK; fix and tests 97 OK; fix and tests with client.py from main: 1 error, `OSError: [Errno 18] Invalid cross-device link` in `test_014_archive_from_other_filesystem`. pylint: same single warning on main and on the branch.
- Decisive lines, one plain fold per run (verbatim; do not use internal case names such as A1 or R4 in the text):
  Before, logs/live-main.log:
  ```
  $ cp src-plain.pdf /tmp/doc.pdf; qvm-convert-pdf /tmp/doc.pdf; echo "exit code: $?"
  error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'
  Total Sanitized Files:  0/1
  exit code: 1
  ```
  After, logs/live-branch.log (same command, then a same-name file already in the archive with the PDF in /tmp):
  ```
  $ cp src-plain.pdf /tmp/doc.pdf; qvm-convert-pdf /tmp/doc.pdf; echo "exit code: $?"
  Total Sanitized Files:  1/1
  exit code: 0
  -- ~/QubesUntrustedPDFs:
  doc.pdf
  error: dup2.pdf: Destination path '/home/user/QubesUntrustedPDFs/dup2.pdf' already exists
  Total Sanitized Files:  0/1
  ```
  Unit tests, logs/unit-tests-final-tree.log:
  ```
  ## arm base
  Ran 95 tests in 0.147s
  OK
  ## arm head
  Ran 97 tests in 0.159s
  OK
  ## arm revert
  ERROR: test_014_archive_from_other_filesystem (qubespdfconverter.tests.test_client.TC_ClientCancel.test_014_archive_from_other_filesystem)
  OSError: [Errno 18] Invalid cross-device link
  ```
- Untested: the file-manager action ("Convert to trusted PDF"), a real USB drive (a loop-mounted ext4 image stands in), Debian templates.
- Proof link: PROOF_URL (README of the proof folder; every number above is on that page or in its logs).

## Limits
- None that change the merge decision.

## References
- Fixes QubesOS/qubes-issues#11393

## Disclosure sentence (added by the lane, not the writer)
Written with AI assistance: AI found the bug, wrote the code and this text, and ran the unit tests and the Qubes OS 4.3.2 runs, with no manual checks.
