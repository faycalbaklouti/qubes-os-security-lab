### Qubes OS release

Qubes OS 4.3.2, default `fedora-44-xfce` template with `qubes-pdf-converter-2.2.1-1.fc44` from the `current` repository.

### Brief summary

Converting a password-protected PDF fails on a default template. The disposable renders every page. Then the client tries to run `qpdf` to put the password back on the result. `qpdf` isn't installed, and `qubes-pdf-converter` doesn't depend on it.

### Steps to reproduce

In a qube based on the default Fedora template, with a PDF protected by the password `secret`:

```
qvm-convert-pdf --password secret locked.pdf
```

### Expected behavior

`locked.trusted.pdf` is created and protected with the same password.

### Actual behavior

```
 /home/user/locked.pdf...1/1
 /home/user/locked.pdf...fail
error: locked.pdf: [Errno 2] No such file or directory: 'qpdf'
Total Sanitized Files:  0/1
```

No trusted file is written. The original stays where it was.

### Additional information

`Job._reencrypt()` in `qubespdfconverter/client.py` runs `qpdf --encrypt`. None of `rpm_spec/qpdf-converter.spec.in`, `debian/control` and `archlinux/PKGBUILD.in` lists `qpdf`, and the unit tests mock that call. The published Fedora packages 2.1.26, 2.2.1 and 2.2.2 don't depend on it either, and neither does the Debian 13 package 2.2.1. The option has been there since 2.1.26.

With `qpdf` installed in the template, the same command works and the result is encrypted. I checked this with a package built from main, 7ea66b6. So adding `qpdf` to `Requires:`, `Depends:` and `depends=` should be enough. Until then, installing `qpdf` in the template is a workaround.

Not tested: Debian templates (package metadata only) and the password prompt of the file-manager action, which reaches the same code.

Full logs: <PROOF_URL>

<details><summary>Observed trace (shipped 2.2.1, default Fedora 44 template)</summary>

```
### A. SHIPPED qubes-pdf-converter-2.2.1-1.fc44, template content as shipped (no qpdf)
qubes-pdf-converter-2.2.1-1.fc44.noarch; package qpdf is not installed
$ pdfinfo -upw secret locked.pdf | grep Encrypted
Encrypted:       yes (print:yes copy:yes change:yes addNotes:yes algorithm:AES-256)
$ qvm-convert-pdf --password secret locked.pdf
Sending file to Disposable VM...
 /home/user/locked.pdf...0/?
 /home/user/locked.pdf...1/1
 /home/user/locked.pdf...fail
error: locked.pdf: [Errno 2] No such file or directory: 'qpdf'
Total Sanitized Files:  0/1
exit code: 1
$ ls
locked.pdf
$ qvm-convert-pdf plain.pdf   # regression: no password
Sending file to Disposable VM...
 /home/user/plain.pdf...0/?
 /home/user/plain.pdf...1/1
 /home/user/plain.pdf...done
Total Sanitized Files:  1/1
exit code: 0
Pages:           1
Encrypted:       no
```

</details>

Written with AI assistance.
