# FACTS for QubesOS/qubes-app-linux-pdf-converter#67

Title (unchanged): client: archive originals stored on another filesystem [bug:low]
Kind: bug (functional), priority low. No security claim.

## Symptom
- `qvm-convert-pdf` on a PDF stored outside the home filesystem (for example in `/tmp`, which is a tmpfs in Fedora templates, or on another mounted drive) writes the trusted PDF, then fails while moving the original to `~/QubesUntrustedPDFs`:
  `error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'`
- The job is counted as failed (`Total Sanitized Files:  0/1`, exit code 1) and the untrusted original stays next to the trusted PDF.
- The same happens with `--archive <dir>` when the file and the archive directory are on different filesystems.

## Who and when
- Any user converting a PDF that is not on the same filesystem as the archive directory (home by default). Shipped 2.2.1 and main 7ea66b6 both fail.

## Cause
- `Job._archive()` moves the original with `Path.rename()`, which cannot cross filesystems (EXDEV).

## Change
- `Job._archive()` uses `shutil.move()` instead. It renames when it can and falls back to copy and delete across filesystems.
- The client already uses `shutil.move()` for the trusted output file, so both moves now behave the same.
- Behaviour on the same filesystem is unchanged, including overwriting a file of the same name already in the archive (same as before).

## Commits
1. `client: archive originals stored on another filesystem` (the fix, `Fixes QubesOS/qubes-issues#11393`).
2. `tests: archive an original from another filesystem` (new `TC_Archive` test; it makes `os.rename()` fail with EXDEV and checks the original still ends up in the archive). It comes after the fix because it fails without it.

## Verification (all on the proof page)
- Where: Qubes OS 4.3.2 on bare metal, Fedora 44 template. RPMs built with the repository's own spec from main 7ea66b6 and from main plus this change, each installed in a throwaway template used by the client qube and its disposable.
- The proof's patch applied to main 7ea66b6 gives the same tree as this branch (e8cf9ca), so the proof tested exactly this code.
- Archiving failed across filesystems with both the default and an explicit archive directory, and works with the change.
- Before (main 7ea66b6) / after (this change), from logs/live-main.log and logs/live-patched.log:
  - PDF in `/tmp` (tmpfs): 0/1, Errno 18, original left in `/tmp` / 1/1, original in `~/QubesUntrustedPDFs`.
  - PDF on a loop-mounted ext4 image: 0/1, Errno 18 / 1/1, archived.
  - `--archive ~/myarchive /tmp/custom.pdf`: 0/1, Errno 18 / 1/1, archived in `~/myarchive`.
  - Two files (one in `/tmp`) and a directory in one call: 3/4 / 4/4.
- Normal use unchanged: PDF in home 1/1 before and after; `--in-place` on a `/tmp` file 1/1 before and after; same name already in the archive: overwritten, as before.
- Shipped package 2.2.1 shows the same failure (logs/live-shipped-2.2.1.log).
- Unit tests (logs/unit-tests.log): main 95 passed; with the change 96 passed; the new `TC_Archive` test fails on main.
- Decisive lines, one plain fold per run (verbatim; do not use the internal case names A1, R1 in the text):
  Before, logs/live-main.log:
  ```
  $ cp src-plain.pdf /tmp/doc.pdf; qvm-convert-pdf /tmp/doc.pdf; echo "exit code: $?"
  error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'
  Total Sanitized Files:  0/1
  exit code: 1
  ```
  After, logs/live-patched.log (same command, then the home-directory regression case from the same run):
  ```
  $ cp src-plain.pdf /tmp/doc.pdf; qvm-convert-pdf /tmp/doc.pdf; echo "exit code: $?"
  Total Sanitized Files:  1/1
  exit code: 0
  -- ~/QubesUntrustedPDFs:
  doc.pdf
  $ cp src-plain.pdf ~/home.pdf; qvm-convert-pdf ~/home.pdf; echo "exit code: $?"
  Total Sanitized Files:  1/1
  exit code: 0
  ```
  Unit tests, logs/unit-tests.log:
  ```
  ## main 7ea66b6 version 2.2.2
  95 passed in 14.16s
  ## exdev 81392a4 client: archive originals stored on another filesystem
  96 passed in 8.26s
  ## new test from 0001-client-archive-originals-stored-on-another-filesyste.patch on main (expected to fail):
  FAILED qubespdfconverter/tests/test_client.py::TC_Archive::test_000_archive_from_other_filesystem
  ```
- Untested: the file-manager action ("Convert to trusted PDF"), a real USB drive (a loop-mounted ext4 image stands in), Debian templates.
- Proof link: PROOF_URL (tracker proofs/QubesOS__qubes-app-linux-pdf-converter__archive-exdev/README.md).

## Limits
- None that change the merge decision.
- One edge case behaves differently, as it already does for the trusted output (moved with shutil.move in the same function): if the archive already holds a directory named like the PDF, the original now goes inside that directory instead of the job failing. Nobody reported it; probably not worth a visible sentence.

## References
- Fixes QubesOS/qubes-issues#11393

## Disclosure sentence (added by the lane, not the writer)
Written with AI assistance: Claude models wrote the patch, its test and this text, built the RPMs and ran the before and after tests on a bare-metal Qubes OS 4.3.2 system; a GPT model reviewed the plan, the patch shape and the text.
