### Qubes OS release

Qubes OS 4.3.2 (qubes-pdf-converter 2.2.1)

### Brief summary

qvm-convert-pdf writes the trusted PDF but reports failure when the original isn't on the home filesystem. Examples include /tmp (a tmpfs in the default templates) and another mounted drive. The untrusted original stays next to the trusted copy instead of moving to ~/QubesUntrustedPDFs. `--archive` across filesystems fails the same way.

### Steps to reproduce

In an app qube based on fedora-44-xfce, where /tmp is a tmpfs and /home is on the private volume:

1. `cp some.pdf /tmp/doc.pdf`
2. `qvm-convert-pdf /tmp/doc.pdf`

### Expected behavior

The trusted PDF is created in /tmp, the original moves to ~/QubesUntrustedPDFs, and the tool prints `Total Sanitized Files:  1/1`.

### Actual behavior

Both PDFs remain in /tmp. The tool reports `[Errno 18] Invalid cross-device link`, prints 0/1 and exits 1.

<details><summary>Output from the shipped 2.2.1</summary>

```
## TEST 1 (stock package): qvm-convert-pdf /tmp/doc.pdf  [PDF on tmpfs, home on another filesystem]
error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'
Total Sanitized Files:  0/1
exit code: 1
-- /tmp:
/tmp/doc.pdf
/tmp/doc.trusted.pdf
-- ~/QubesUntrustedPDFs:
```

</details>

### Additional information

A PDF in the home directory converts normally. `Path.rename()` can't move the original across filesystems: https://github.com/QubesOS/qubes-app-linux-pdf-converter/blob/7ea66b6b668d1005ca8bac66e4110803795a97ef/qubespdfconverter/client.py#L802-L805. Main has the same code.

Workaround: copy the PDF into the home directory first.

QubesOS/qubes-app-linux-pdf-converter#67 fixes this by moving the original with `shutil.move()`.

Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/QubesOS__qubes-app-linux-pdf-converter__archive-exdev/README.md

Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this report, with nothing checked by hand.
