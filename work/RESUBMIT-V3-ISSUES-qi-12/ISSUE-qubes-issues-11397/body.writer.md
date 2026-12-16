Title: qvm-convert-pdf --password fails because qubes-pdf-converter doesn't depend on qpdf [bug:low]

### Qubes OS release
4.3.2 (qubes-pdf-converter 2.2.1-1.fc44 in the default fedora-44-xfce template)

### Brief summary
Converting a password-protected PDF with `qvm-convert-pdf --password` fails in a qube based on the default `fedora-44-xfce` template. The disposable converts the pages, then the client fails because `qpdf` isn't installed. No trusted file is written and the original PDF stays. A PDF without a password converts fine.

### Steps to reproduce
1. In a qube based on the default `fedora-44-xfce` template, have a PDF `locked.pdf` protected with the password `secret`.
2. Run `qvm-convert-pdf --password secret locked.pdf`

### Expected behavior
`locked.trusted.pdf` is created and protected with the same password.

### Actual behavior
The command exits with status 1 and no `locked.trusted.pdf` is written:
```
error: locked.pdf: [Errno 2] No such file or directory: 'qpdf'
```

### Additional information
The client runs `qpdf --encrypt` to put the password back on the result (https://github.com/QubesOS/qubes-app-linux-pdf-converter/blob/7ea66b6b668d1005ca8bac66e4110803795a97ef/qubespdfconverter/client.py#L753-L766), but none of the RPM spec, `debian/control` and the PKGBUILD lists `qpdf`. Installing `qpdf` in the template works around it: the same command then converts the file and the result opens only with `secret`. QubesOS/qubes-app-linux-pdf-converter#68 adds `qpdf` to all three packages. I only ran this on a Fedora template; the Debian package doesn't list `qpdf` either, but I checked that from the package metadata only. Runs before and after, with logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7ce19f5e3fc6a3f2cf645dd2bbcb15f14f3af022/proofs/QubesOS__qubes-app-linux-pdf-converter__password-needs-qpdf/README.md

<details><summary>Command and output</summary>

```
$ qvm-convert-pdf --password secret locked.pdf
/home/user/locked.pdf...fail
error: locked.pdf: [Errno 2] No such file or directory: 'qpdf'
Total Sanitized Files:  0/1
```
</details>

Written with AI assistance: AI models found the bug, ran the steps on a bare-metal Qubes OS 4.3.2 system and wrote this report, with nothing checked by hand.
