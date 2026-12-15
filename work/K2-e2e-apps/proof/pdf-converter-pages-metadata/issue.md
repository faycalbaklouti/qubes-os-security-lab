Title: [low priority] PDF converter fails on a PDF whose title contains "Pages:"

### Qubes OS release

Qubes OS 4.3.2 (qubes-pdf-converter 2.2.1; same code on main 7ea66b6)

### Brief summary

A PDF whose title contains the text `Pages:` can't be converted. The disposable takes every `pdfinfo` line that contains `Pages:` as the page count, so a title like `Summary (Pages: 1-4)` makes `int()` fail and the conversion aborts. It needs that literal text in the document's metadata, so it doesn't come up often.

### Steps to reproduce

1. Give a PDF that title, for example `exiftool -Title='Summary (Pages: 1-4)' titled.pdf` (package `perl-Image-ExifTool`).
2. `qvm-convert-pdf titled.pdf`

### Expected behavior

`titled.trusted.pdf` is created.

### Actual behavior

```
error: invalid literal for int() with base 10: '           Summary (Pages'
error: titled.pdf: Command '['/usr/bin/qrexec-client-vm', '@dispvm', 'qubes.PdfConvert+300']' returned non-zero exit status 1.
Total Sanitized Files:  0/1
```

The exit code is 1 and no trusted PDF is written.

### Additional information

The cause is `if "Pages:" in line:` in `PdfRenderer.page_count()` (`qubespdfconverter/server.py`); `pdfinfo` prints the title before the real `Pages:` line. Changing it to `if line.startswith("Pages:"):` fixes it. I checked that on Qubes OS 4.3.2 with RPMs built from main and from main plus that change, installed in a template used by both the client qube and its disposable. With the change the same PDF converts (1/1, one page), and a plain PDF, a three-page PDF (three pages out) and a password-protected PDF with `--password` still convert. I only tested the title field. A one-line PR with a unit test is ready if you want it. Logs: <PROOF_URL>

Written with AI assistance.
