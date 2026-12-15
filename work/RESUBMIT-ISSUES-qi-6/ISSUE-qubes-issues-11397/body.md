### Qubes OS release

R4.3 (qubes-pdf-converter 2.2.1)

### Brief summary

Converting a password-protected PDF fails in a qube based on the default Fedora template. The disposable renders every page, and then `qvm-convert-pdf` tries to run `qpdf` in the qube to put the password back on the result. But `qubes-pdf-converter` doesn't depend on `qpdf`, and the default template doesn't have it.

### Steps to reproduce

1. Start a qube based on `fedora-44-xfce`. Save in it a PDF protected with the password `secret` as `locked.pdf`.
2. Run `qvm-convert-pdf --password secret locked.pdf`.

### Expected behavior

`locked.trusted.pdf` is created and protected with the same password.

### Actual behavior

```
Sending file to Disposable VM...
 /home/user/locked.pdf...0/?
 /home/user/locked.pdf...1/1
 /home/user/locked.pdf...fail
error: locked.pdf: [Errno 2] No such file or directory: 'qpdf'
Total Sanitized Files:  0/1
```

The exit code is 1. No trusted file is written, and the original stays in place.

### Additional information

On main (7ea66b6), the RPM spec, `debian/control` and the PKGBUILD don't list `qpdf`. As a workaround, install `qpdf` in the template of the qube where you run the command. With `qpdf` installed, the same command succeeds. The converted PDF requires a password and opens with `secret`.

Proposed fix: QubesOS/qubes-app-linux-pdf-converter#68. Test record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7ce19f5e3fc6a3f2cf645dd2bbcb15f14f3af022/proofs/QubesOS__qubes-app-linux-pdf-converter__password-needs-qpdf/README.md

<details><summary>The shipped 2.2.1 package without qpdf: the password-protected PDF, then a PDF without a password</summary>

```text
$ rpm -q qubes-pdf-converter qpdf qpdf-libs poppler-utils; rpm -V qubes-pdf-converter (template)
qubes-pdf-converter-2.2.1-1.fc44.noarch
package qpdf is not installed
qpdf-libs-12.3.2-1.fc44.x86_64
poppler-utils-26.01.0-6.fc44.x86_64
rpm -V: no changes
0
$ rpm -q qubes-pdf-converter (default-dvm, the disposable that does the conversion)
qubes-pdf-converter-2.2.1-1.fc44.noarch

### P1. SHIPPED qubes-pdf-converter-2.2.1-1.fc44, template as shipped (no qpdf)
[... two sha256 lines of the test files left out ...]
qubes-pdf-converter-2.2.1-1.fc44.noarch; package qpdf is not installed
$ pdfinfo locked.pdf | grep -E 'Error|Encrypted'
Command Line Error: Incorrect password
$ pdfinfo -upw secret locked.pdf | grep Encrypted
Encrypted:       yes (print:yes copy:yes change:yes addNotes:yes algorithm:AES-256)
$ qvm-convert-pdf --password secret locked.pdf
Sending file to Disposable VM...
 /home/user/locked.pdf...0/?
 /home/user/locked.pdf...1/1
 /home/user/locked.pdf...fail
error: locked.pdf: [Errno 2] No such file or directory: 'qpdf'
Total Sanitized Files:  0/1
(exit 1)
$ ls
Desktop
Documents
Downloads
Music
Pictures
Public
Templates
Videos
locked.pdf
plain.pdf
raw-locked.txt
$ qvm-convert-pdf plain.pdf   # regression: a PDF without a password
Sending file to Disposable VM...
 /home/user/plain.pdf...0/?
 /home/user/plain.pdf...1/1
 /home/user/plain.pdf...done
Total Sanitized Files:  1/1
(exit 0)
$ pdfinfo plain.trusted.pdf | grep -E 'Pages|Encrypted'
Pages:           1
Encrypted:       no
```

Log of this run (section P1): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7ce19f5e3fc6a3f2cf645dd2bbcb15f14f3af022/proofs/QubesOS__qubes-app-linux-pdf-converter__password-needs-qpdf/logs/runP-pdf.log

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5 (title first written by unknown).

Written with AI assistance.
