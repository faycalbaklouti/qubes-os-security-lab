Title: PDF converter fails on PDFs whose metadata contains "Pages:"

### Qubes OS release

Qubes OS 4.3 (tested on qubes-app-linux-pdf-converter main, 2.2.2; the code is unchanged since R4.1)

### Brief summary

A PDF whose title, subject, keywords or author contains the text `Pages:` can't be converted at all. The disposable treats every `pdfinfo` line containing `Pages:` as the page count, so a title such as `Summary (Pages: 1-4)` makes `int()` fail and the conversion aborts.

### Steps to reproduce

1. Make such a PDF, for example: `exiftool -Title='Summary (Pages: 1-4)' doc.pdf` (package `perl-Image-ExifTool` or `libimage-exiftool-perl`).
2. Run `qvm-convert-pdf doc.pdf`.

### Expected behavior

`doc.trusted.pdf` is created.

### Actual behavior

```
error: doc.pdf: Command '['/usr/bin/qrexec-client-vm', '@dispvm', 'qubes.PdfConvert+300']' returned non-zero exit status 1.
Total Sanitized Files:  0/1
```

In the disposable, `PdfRenderer.page_count()` raises `ValueError: invalid literal for int() with base 10: '           Summary (Pages'`.

### Additional information

Reproduced with the real client and server from main (7ea66b6) in a Fedora 44 container (poppler-utils 26.01.0), with `qrexec-client-vm` replaced by a script that runs the server locally. Not tested on a live Qubes system. Fix: QubesOS/qubes-app-linux-pdf-converter#PR

Written with AI assistance.
