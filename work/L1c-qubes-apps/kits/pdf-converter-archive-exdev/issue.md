Title: qvm-convert-pdf reports failure for PDFs on another filesystem, such as a USB drive

### Qubes OS release

Qubes OS 4.3 (tested on qubes-app-linux-pdf-converter main, 2.2.2; the code is unchanged since R4.1)

### Brief summary

Converting a PDF that is not on the same filesystem as the home directory (a mounted USB drive, or `/tmp` when it is a tmpfs) writes the trusted PDF, then fails while moving the original to `~/QubesUntrustedPDFs`. The job is reported as failed, and the untrusted original stays next to the trusted copy.

### Steps to reproduce

1. In an app qube, put a PDF on a mounted USB drive (or any other filesystem than `/home`).
2. Run `qvm-convert-pdf /path/on/usb/doc.pdf` (or use "Convert to trusted PDF" in the file manager).

### Expected behavior

`doc.trusted.pdf` is created, `doc.pdf` is moved to `~/QubesUntrustedPDFs`, and the tool prints `Total Sanitized Files:  1/1`.

### Actual behavior

```
error: doc.pdf: [Errno 18] Invalid cross-device link: '/media/usb/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'
Total Sanitized Files:  0/1
```

The exit code is 1. `doc.trusted.pdf` exists, but `doc.pdf` is still in place and `~/QubesUntrustedPDFs` is empty.

### Additional information

`Job._archive()` moves the original with `Path.rename()`, which can't cross filesystems. The trusted output is already moved with `shutil.move()`. This has been the case since 2020 (R4.1).

Reproduced with the real client and server from main (7ea66b6) in a Fedora 44 container, with `qrexec-client-vm` replaced by a script that runs the server locally and the PDF on a tmpfs mount. Not tested on a live Qubes system. Fix: QubesOS/qubes-app-linux-pdf-converter#PR

Written with AI assistance.
