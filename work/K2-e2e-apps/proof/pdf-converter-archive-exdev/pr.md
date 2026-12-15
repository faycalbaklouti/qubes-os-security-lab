Title: [low priority] client: archive originals stored on another filesystem

Converting a PDF that lives outside the home filesystem (for example in `/tmp`, a tmpfs in the default templates) writes the trusted PDF, then fails with `[Errno 18] Invalid cross-device link` while moving the original to `~/QubesUntrustedPDFs`. The job is reported as failed and the original stays in place.

`Job._archive()` now uses `shutil.move()` instead of `Path.rename()`, as the client already does for the trusted output. It falls back to copy and delete across filesystems.

Fixes QubesOS/qubes-issues#ISSUE

Tested on Qubes OS 4.3.2 (bare metal, Fedora 44 template). I built RPMs from main 7ea66b6 and from this branch and installed each in a template clone used by the client qube and its disposable:

| Case | main | this PR |
|---|---|---|
| `qvm-convert-pdf /tmp/doc.pdf` | 0/1, Errno 18, original left in `/tmp` | 1/1, original archived |
| PDF on a loop-mounted ext4 image | 0/1, Errno 18 | 1/1, archived |
| `--archive ~/myarchive /tmp/custom.pdf` | 0/1, Errno 18 | 1/1, archived |
| two files (one in `/tmp`) and a directory | 3/4 | 4/4 |
| PDF in home, `--in-place`, same name already in the archive | 1/1 | 1/1, same result |

The new `TC_Archive` test fails on main and passes here, and the unit suite passes (96 tests). Logs and scripts: <PROOF_URL>

Written with AI assistance.
