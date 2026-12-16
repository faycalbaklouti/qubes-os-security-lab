### Qubes OS release

Qubes OS 4.3.2 (qubes-pdf-converter 2.2.1)

### Brief summary

qvm-convert-pdf writes the trusted PDF but then reports the conversion as failed when the original isn't on the home filesystem. This happens with a file in /tmp, which is a tmpfs in the default templates, or on another mounted drive. The untrusted original stays next to the trusted copy instead of moving to ~/QubesUntrustedPDFs. `--archive` to a directory on another filesystem fails the same way.

### Steps to reproduce

In an app qube based on fedora-44-xfce, where /tmp is a tmpfs and /home is on the private volume:

1. `cp some.pdf /tmp/doc.pdf`
2. `qvm-convert-pdf /tmp/doc.pdf`

### Expected behavior

The trusted PDF is created in /tmp, the original moves to ~/QubesUntrustedPDFs, and the tool prints `Total Sanitized Files:  1/1`.

### Actual behavior

The trusted PDF is created, but moving the original fails with `[Errno 18] Invalid cross-device link`. The tool prints 0/1 and exits 1, and the original stays in /tmp.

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

A PDF in the home directory converts normally. The original is moved with `Path.rename()`, which can't cross filesystems: https://github.com/QubesOS/qubes-app-linux-pdf-converter/blob/7ea66b6b668d1005ca8bac66e4110803795a97ef/qubespdfconverter/client.py#L802-L805. The current main has the same code.

Workaround: copy the PDF into the home directory first.

QubesOS/qubes-app-linux-pdf-converter#67 fixes this by moving the original with `shutil.move()`.

Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-pdf-converter__archive-exdev/README.md

Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this report, with nothing checked by hand.
