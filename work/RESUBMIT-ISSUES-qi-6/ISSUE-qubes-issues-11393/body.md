### Qubes OS release

R4.3 (qubes-pdf-converter 2.2.1)

### Brief summary

The PDF converter writes the trusted PDF but then fails to archive the original when the original and the archive directory are on different filesystems. It reports a failure, and the untrusted original stays next to the trusted copy. I reproduced it in `/tmp`, a tmpfs in the Fedora 44 template, and on a mounted ext4 image.

### Steps to reproduce

In an app qube based on `fedora-44-xfce`:

1. Copy a PDF that converts fine from your home directory: `cp ~/YOUR.pdf /tmp/doc.pdf`
2. Run `qvm-convert-pdf /tmp/doc.pdf`.

### Expected behavior

The converter creates `/tmp/doc.trusted.pdf` and moves the original to `~/QubesUntrustedPDFs`, as it does for a PDF in the home directory.

### Actual behavior

```
error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'
Total Sanitized Files:  0/1
```

The exit code is 1. The trusted copy and the original are both in `/tmp`, and the converter didn't archive `doc.pdf`.

### Additional information

The converter tries to archive the original with `Path.rename()`, which can't cross filesystems ([client.py on main](https://github.com/QubesOS/qubes-app-linux-pdf-converter/blob/7ea66b6b668d1005ca8bac66e4110803795a97ef/qubespdfconverter/client.py#L805)). As a workaround, copy the PDF into your home directory before converting it. `--in-place` also avoids the error, but it removes the original instead of archiving it.

Proposed fix, tested on Qubes OS 4.3.2: QubesOS/qubes-app-linux-pdf-converter#67. The [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-pdf-converter__archive-exdev/README.md) has every case, including the ext4 image and `--in-place`.

<details><summary>Excerpt from the run with the shipped 2.2.1 package: a PDF in /tmp, then one in the home directory</summary>

```text
## qube versions and filesystems
qubes-pdf-converter-2.2.1-1.fc44.noarch
poppler-utils-26.01.0-6.fc44.x86_64
python3-3.14.10-2.fc44.x86_64
/tmp: tmpfs tmpfs
/home/user: ext4 /dev/xvdb[/home]
[...]
## TEST 1 (stock package): qvm-convert-pdf /tmp/doc.pdf  [PDF on tmpfs, home on another filesystem]
Sat Dec 12 08:43:43 AM UTC 2026
Sending file to Disposable VM...
 /tmp/doc.pdf...0/?
 /tmp/doc.pdf...0/?
 /tmp/doc.pdf...0/?
 /tmp/doc.pdf...1/1
 /tmp/doc.pdf...1/1
 /tmp/doc.pdf...fail
 /tmp/doc.pdf...fail
 /tmp/doc.pdf...fail
error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'
Total Sanitized Files:  0/1
exit code: 1
-- /tmp:
/tmp/doc.pdf
/tmp/doc.trusted.pdf
-- ~/QubesUntrustedPDFs:
## TEST 2 control (stock package): qvm-convert-pdf ~/control.pdf  [same filesystem]
Sat Dec 12 08:43:51 AM UTC 2026
Sending file to Disposable VM...
 /home/user/control.pdf...0/?
 /home/user/control.pdf...0/?
 /home/user/control.pdf...0/?
 /home/user/control.pdf...1/1
 /home/user/control.pdf...1/1
 /home/user/control.pdf...done
 /home/user/control.pdf...done
 /home/user/control.pdf...done
Total Sanitized Files:  1/1
exit code: 0
-- home:
/home/user/control.trusted.pdf
/home/user/titled.pdf
-- ~/QubesUntrustedPDFs:
control.pdf
```

Full log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-pdf-converter__archive-exdev/logs/live-shipped-2.2.1.log

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.
