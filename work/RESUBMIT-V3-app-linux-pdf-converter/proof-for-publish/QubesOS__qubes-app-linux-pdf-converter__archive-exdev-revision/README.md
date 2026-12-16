# qvm-convert-pdf: archiving originals from another filesystem (proof for the revised PR)

Converting a PDF stored outside the home filesystem (`/tmp`, another mounted drive) writes the trusted PDF and then fails with `[Errno 18] Invalid cross-device link` while archiving the original. The fix replaces `Path.rename()` with `shutil.move()` in `Job._archive()`. This page covers the revised branch of [QubesOS/qubes-app-linux-pdf-converter#67](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/67): the fix and its test are now two commits, and the test moved into the existing `TC_ClientCancel` class.

## What was tested

- Branch: `9c3ff0b client: archive originals stored on another filesystem`, then `edf8339 tests: archive an original from another filesystem`, on main 7ea66b6b668d. Final tree `4fe8cdf6356a6ac0ceeb9794bc265fa761d67c4b`.
- The client code on this branch is byte-identical to the code built as RPMs and run live on 12 Dec. The patch used then, applied to main, gives tree `e8cf9ca0e063`. That tree differs from this branch only in where the test sits. So the live runs below tested this code.

## Live runs on Qubes OS 4.3.2 (12 Dec, unchanged code)

Bare-metal Qubes OS 4.3.2, Fedora 44 template. RPMs were built with the repository's own spec from main 7ea66b6 and from main plus the fix, and each was installed in a throwaway template used by the client qube and its disposable. Full setup: [original proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/QubesOS__qubes-app-linux-pdf-converter__archive-exdev/README.md).

| Case | main 7ea66b6 | main + fix |
|---|---|---|
| `qvm-convert-pdf /tmp/doc.pdf` (tmpfs) | 0/1, Errno 18, exit 1, `doc.pdf` left in `/tmp` | 1/1, exit 0, `doc.pdf` in `~/QubesUntrustedPDFs` |
| PDF on a loop-mounted ext4 image (`/mnt/disk`) | 0/1, Errno 18 | 1/1, archived |
| PDF in the home directory | 1/1 | 1/1 |
| `--in-place` on a `/tmp` file | 1/1, original removed | 1/1, original removed |
| `--archive ~/myarchive /tmp/custom.pdf` | 0/1, Errno 18 | 1/1, archived in `~/myarchive` |
| same name already in the archive (home file; `/tmp` file) | 1/1 (overwrites); 0/1 Errno 18 | 1/1 (overwrites); 1/1 (overwrites) |
| `~/m1.pdf /tmp/m2.pdf ~/dir` (dir holds a 1-page and a 3-page PDF) | 3/4, m2 fails | 4/4 |

The shipped package 2.2.1 fails the same way. Logs: [live-main.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/QubesOS__qubes-app-linux-pdf-converter__archive-exdev/logs/live-main.log), [live-patched.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/QubesOS__qubes-app-linux-pdf-converter__archive-exdev/logs/live-patched.log), [live-shipped-2.2.1.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/QubesOS__qubes-app-linux-pdf-converter__archive-exdev/logs/live-shipped-2.2.1.log), [rpms-built.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/QubesOS__qubes-app-linux-pdf-converter__archive-exdev/logs/rpms-built.txt).

## Unit tests on the final tree (16 Dec)

[`logs/unit-tests-final-tree.log`](logs/unit-tests-final-tree.log): the CI test command, run as an unprivileged user on Python 3.12.3, one run per commit.

| Tree | Result |
|---|---|
| main 7ea66b6 | 95 tests, OK |
| fix commit only | 95 tests, OK |
| fix and test | 96 tests, OK |
| fix and test, `client.py` taken from main | 96 tests, 1 error: `OSError: [Errno 18] Invalid cross-device link` in `test_014_archive_from_other_filesystem` |

pylint with the repository's settings reports the same single `no-member` warning in the server module on main and on the branch, and nothing new.

## Behaviour beyond cross-filesystem moves

`shutil.move()` falls back to copy and delete whenever `rename()` fails, not only for EXDEV. It also moves into an existing directory of the destination's name. The trusted output in the same function has always been moved this way. Two cases now archive the original where main failed (checked by calling `Job._archive()` from both trees as an unprivileged user):

- a directory named like the PDF already in the archive: the original goes inside it;
- a read-only archive directory that already holds a writable file of the same name: that file is overwritten, as main already does in a writable archive.

In neither case is the original lost.

## Not tested

- The file-manager action ("Convert to trusted PDF"). Only the command line was run.
- A real USB drive (a loop-mounted ext4 image stands in for another mounted filesystem).
- Debian templates.

Written with AI assistance: AI found the bug, wrote the code and this page, built the RPMs and ran every test, with no manual checks.
