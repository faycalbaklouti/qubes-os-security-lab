`qvm-convert-pdf` fails when the PDF and archive directory are on different filesystems, as with a PDF in `/tmp` (tmpfs in Fedora templates). It writes the trusted PDF but can't archive the original:

```
error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'
```

The job counts as failed and leaves the untrusted original beside the trusted PDF, even with `--archive <dir>`.

Archiving now uses `shutil.move()`, as the trusted output already does. It still renames on the same filesystem, and copies and deletes across filesystems. If the archive contains a directory named like the original, the file now goes inside it instead of failing to move.

Fixes QubesOS/qubes-issues#11393

[collapsed: Testing and verification]

[collapsed: Before: main 7ea66b6]

[collapsed: After: this branch]

[collapsed: Unit tests: main (base), this branch (head), this branch with the fix reverted (revert)]

Written with AI assistance: AI found the bug, wrote the code and this text, and ran the unit tests and the Qubes OS 4.3.2 runs, with no manual checks.
