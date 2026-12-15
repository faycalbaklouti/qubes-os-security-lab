Title: client: archive originals stored on another filesystem [bug:low]
State: OPEN

Converting a PDF that lives outside the home filesystem (for example in `/tmp`, a tmpfs in the default templates) writes the trusted PDF, then fails with `[Errno 18] Invalid cross-device link` while moving the original to `~/QubesUntrustedPDFs`. The job is reported as failed and the original stays in place.

`Job._archive()` now uses `shutil.move()` instead of `Path.rename()`, as the client already does for the trusted output. It falls back to copy and delete across filesystems.

Fixes QubesOS/qubes-issues#11393

Tested on Qubes OS 4.3.2 (bare metal, Fedora 44 template). I built RPMs from main 7ea66b6 and from this branch and installed each in a template clone used by the client qube and its disposable:

| Case | main | this PR |
|---|---|---|
| `qvm-convert-pdf /tmp/doc.pdf` | 0/1, Errno 18, original left in `/tmp` | 1/1, original archived |
| PDF on a loop-mounted ext4 image | 0/1, Errno 18 | 1/1, archived |
| `--archive ~/myarchive /tmp/custom.pdf` | 0/1, Errno 18 | 1/1, archived |
| two files (one in `/tmp`) and a directory | 3/4 | 4/4 |
| PDF in home, `--in-place`, same name already in the archive | 1/1 | 1/1, same result |

Case 1 (`qvm-convert-pdf /tmp/doc.pdf`), verbatim from the traces below:

```text
# main 7ea66b6
error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'
Total Sanitized Files:  0/1
exit code: 1
# this branch
Total Sanitized Files:  1/1
exit code: 0
-- ~/QubesUntrustedPDFs:
doc.pdf
```

The new `TC_Archive` test fails on main and passes here, and the unit suite passes (96 tests). Logs and scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-pdf-converter__archive-exdev/README.md

Full traces of the runs above (verbatim; only lab host names removed):

