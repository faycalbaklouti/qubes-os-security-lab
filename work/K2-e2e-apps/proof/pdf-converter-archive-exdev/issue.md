Title: [low priority] qvm-convert-pdf fails to archive PDFs stored outside the home filesystem

### Qubes OS release

Qubes OS 4.3.2 (qubes-pdf-converter 2.2.1; same code on main 7ea66b6)

### Brief summary

Converting a PDF that isn't on the same filesystem as the home directory, for example in `/tmp` (a tmpfs in the default templates) or on another mounted drive, creates the trusted PDF and then fails while moving the original to `~/QubesUntrustedPDFs`. The tool reports the conversion as failed and leaves the untrusted original next to the trusted copy.

### Steps to reproduce

1. In an app qube based on the default Fedora template: `cp some.pdf /tmp/doc.pdf`
2. `qvm-convert-pdf /tmp/doc.pdf`

### Expected behavior

`/tmp/doc.trusted.pdf` is created, `doc.pdf` is moved to `~/QubesUntrustedPDFs`, and the tool prints `Total Sanitized Files:  1/1`.

### Actual behavior

```
error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'
Total Sanitized Files:  0/1
```

The exit code is 1. `/tmp/doc.trusted.pdf` exists, `/tmp/doc.pdf` is still there, and `~/QubesUntrustedPDFs` is empty. The same happens with `--archive ~/somedir` and for a PDF on a mounted ext4 image. A PDF in the home directory converts normally.

### Additional information

`Job._archive()` moves the original with `Path.rename()`, which can't cross filesystems. The trusted output is already moved with `shutil.move()`. Nothing is lost: the trusted PDF is complete and the original stays where it was. Copying the file into the home directory first, or using `--in-place`, avoids it.

Seen on Qubes OS 4.3.2 with the shipped 2.2.1 package and with an RPM built from main. Fix with test results: QubesOS/qubes-app-linux-pdf-converter#PR. Logs: <PROOF_URL>

Written with AI assistance.
