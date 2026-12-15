Title: client: archive originals stored on another filesystem

Converting a PDF from a USB drive (or any filesystem other than the one holding `~/QubesUntrustedPDFs`) writes the trusted PDF, then fails with `[Errno 18] Invalid cross-device link` while archiving the original. The job is reported as failed and the untrusted original stays in place.

`Job._archive()` now uses `shutil.move()` instead of `Path.rename()`. It falls back to copy and delete across filesystems, as the client already does for the trusted output.

Fixes QubesOS/qubes-issues#ISSUE

Testing: the new `TC_Archive` test makes `os.rename()` fail with EXDEV. It fails on main and passes with this change, and the whole unit suite passes (96 tests). I also ran the real client and server in a Fedora 44 container, with `qrexec-client-vm` replaced by a script that runs the server locally and the PDF on a tmpfs mount. Main printed `Total Sanitized Files:  0/1` and left the original in place; with this change the original is archived and the result is 1/1. Not tested on a live Qubes system.

Written with AI assistance.
