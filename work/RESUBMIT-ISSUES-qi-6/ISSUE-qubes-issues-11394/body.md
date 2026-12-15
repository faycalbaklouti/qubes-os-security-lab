### Qubes OS release

R4.3 (qubes-pdf-converter 2.2.1)

### Brief summary

The PDF converter writes no trusted PDF when the document title contains "Pages:". The disposable reads every line of the `pdfinfo` output that contains `Pages:` as the page count. So a title like "Summary (Pages: 1-4)" makes the conversion abort.

### Steps to reproduce

In a qube based on the default Fedora template, with a PDF named `titled.pdf`:

1. Set its title: `exiftool -Title='Summary (Pages: 1-4)' titled.pdf` (package `perl-Image-ExifTool`).
2. Convert it: `qvm-convert-pdf titled.pdf`

### Expected behavior

`qvm-convert-pdf` creates `titled.trusted.pdf`.

### Actual behavior

```
error: invalid literal for int() with base 10: '           Summary (Pages'
Total Sanitized Files:  0/1
```

The exit code is 1, and the converter writes no trusted PDF.

### Additional information

The page count comes from `PdfRenderer.page_count()` in `qubespdfconverter/server.py` ([line 146 on main](https://github.com/QubesOS/qubes-app-linux-pdf-converter/blob/7ea66b6b668d1005ca8bac66e4110803795a97ef/qubespdfconverter/server.py#L146)). It converts every line that contains `Pages:` to a number, and `pdfinfo` prints the title line first. Changing the check to `if line.startswith("Pages:"):` fixes it.

I tested the change on Qubes OS 4.3.2 with RPMs built from main 7ea66b6, with and without it. Both went into the template of the client qube and its disposable. Without the change, this PDF fails as above. With it, the PDF converts to one page, and plain, three-page and password-protected PDFs still convert. I only tested the title field. The live runs used a PDF with that title made in advance, and I checked the `exiftool` step in a container.

Test record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-pdf-converter__pages-metadata/README.md. The tested patch: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-pdf-converter__pages-metadata/patch/0001-server-read-the-page-count-only-from-the-Pages-line.patch

<details><summary>The shipped 2.2.1 package with that PDF</summary>

```text
## qube versions and filesystems
qubes-pdf-converter-2.2.1-1.fc44.noarch
poppler-utils-26.01.0-6.fc44.x86_64
python3-3.14.10-2.fc44.x86_64
[...]
146:            if "Pages:" in line:
[...]
Title:           Summary (Pages: 1-4)
Pages:           1
[...]
## TEST 3 (stock package): qvm-convert-pdf ~/titled.pdf  [Title: Summary (Pages: 1-4)]
Sat Dec 12 08:44:00 AM UTC 2026
Sending file to Disposable VM...
 /home/user/titled.pdf...0/?error: invalid literal for int() with base 10: '           Summary (Pages'
 /home/user/titled.pdf...fail
 /home/user/titled.pdf...fail
 /home/user/titled.pdf...fail
error: titled.pdf: Command '['/usr/bin/qrexec-client-vm', '@dispvm', 'qubes.PdfConvert+300']' returned non-zero exit status 1.
Total Sanitized Files:  0/1
exit code: 1
```

Full log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-pdf-converter__pages-metadata/logs/live-shipped-2.2.1.log

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.
