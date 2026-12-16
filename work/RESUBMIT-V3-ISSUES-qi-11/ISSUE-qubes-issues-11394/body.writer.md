### Qubes OS release

Qubes OS 4.3.2 (qubes-pdf-converter 2.2.1)

### Brief summary

A PDF whose title contains "Pages:" can't be converted. The conversion aborts and no trusted PDF is written.

### Steps to reproduce

In an app qube, on any PDF (`exiftool` is in the perl-Image-ExifTool package):

```
exiftool -Title='Summary (Pages: 1-4)' titled.pdf
qvm-convert-pdf titled.pdf
```

### Expected behavior

`titled.trusted.pdf` is created.

### Actual behavior

The conversion fails with `invalid literal for int()`, exits 1 and writes no trusted PDF.

### Additional information

I think the cause is in the server in the disposable. It treats every `pdfinfo` line that contains `Pages:` as the page count, so the title line gets parsed as a number: https://github.com/QubesOS/qubes-app-linux-pdf-converter/blob/7ea66b6b668d1005ca8bac66e4110803795a97ef/qubespdfconverter/server.py#L146 (main has the same code).

Matching only the line that starts with `Pages:` fixes it. I built that one-line change as an RPM on Qubes OS 4.3.2. With it, the same PDF converts to a one-page trusted PDF. A plain PDF, a three-page PDF and a password-protected PDF with `--password` still convert. I only tested the title field, and I haven't tested a workaround. The patch, its unit test and the full logs are on the proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-pdf-converter__pages-metadata/README.md

<details><summary><strong>Output before and after the change</strong></summary>

Shipped 2.2.1:

```
## TEST 3 (stock package): qvm-convert-pdf ~/titled.pdf  [Title: Summary (Pages: 1-4)]
 /home/user/titled.pdf...0/?error: invalid literal for int() with base 10: '           Summary (Pages'
Total Sanitized Files:  0/1
exit code: 1
```

With the one-line change:

```
Title:           Summary (Pages: 1-4)
Pages:           1
Total Sanitized Files:  1/1
exit code: 0
/home/user/titled.trusted.pdf
Pages:           1
```

</details>

Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this report, with nothing checked by hand.
