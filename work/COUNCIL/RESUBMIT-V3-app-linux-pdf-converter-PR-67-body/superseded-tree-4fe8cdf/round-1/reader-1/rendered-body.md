`qvm-convert-pdf` fails when the PDF and archive directory are on different filesystems, for example when the PDF is in `/tmp` (tmpfs in Fedora templates). It writes the trusted PDF but fails to move the original to `~/QubesUntrustedPDFs`:

```
error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'
```

The job is counted as failed, and the untrusted original stays next to the trusted PDF. This also affects `--archive <dir>`.

Both files now use `shutil.move()`. It still renames on the same filesystem, and copies and deletes across filesystems. If the archive contains a directory named like the original, the file now goes inside it instead of failing to move.

Fixes QubesOS/qubes-issues#11393

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Written with AI assistance: AI found the bug, wrote the code and this text, and ran all tests on Qubes OS 4.3.2, with no manual checks.
