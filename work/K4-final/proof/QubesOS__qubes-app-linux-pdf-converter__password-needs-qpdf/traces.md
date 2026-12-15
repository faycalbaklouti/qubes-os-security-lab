<details><summary>Before: shipped 2.2.1 on a clone of the default fedora-44-xfce template (no qpdf)</summary>

```
Sat Dec 12 10:56:53 AM UTC 2026  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0
fedora-44-clone: Cloning root volume
client qube: template fedora-44-clone (clone of fedora-44-xfce), default_dispvm default-dvm (template fedora-44-xfce)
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
76fdc7f53bc5229b21f275c26eb69665af3e90915a676a6e5297fe36fab80200  /tmp/k4/locked.pdf
44a7f64eb304e6f1f1949f0b09829d8b2cd2414ce98edc6f87c6f787738a383e  /tmp/k4/plain.pdf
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

</details>

<details><summary>After installing qpdf in the template: the same command</summary>

The run with qpdf and the shipped 2.2.1 was repeated after the main-branch check below (the first attempt was cut off by an unrelated qubesd restart), so the template goes back to the shipped package first.

```
### P2. install qpdf in the template (RPMs copied in; the qube has no network)
6f609aeb90901e0be60d2c37e8cfb1f860a49641c236de1744573805ac3ab39f  qpdf-12.3.2-1.fc44.x86_64.rpm
90469e0b32016bf3fce6cd62a00964a123abd053ddc6309464359bb04a010884  qpdf-libs-12.3.2-1.fc44.x86_64.rpm
5758d9ebbdaa4b6aed34a539332a935e59e77cf92ffa07a5e7a170b64a3f8c9b  qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44.noarch.rpm
$ dnf install ./qpdf-12.3.2-1.fc44.x86_64.rpm ./qpdf-libs-12.3.2-1.fc44.x86_64.rpm
Warning: skipped OpenPGP checks for 1 package from repository: @commandline
Complete!
qubes-pdf-converter-2.2.1-1.fc44.noarch
qpdf-12.3.2-1.fc44.x86_64
qpdf-libs-12.3.2-1.fc44.x86_64

$ dnf downgrade ./qubes-pdf-converter-2.2.1-1.fc44.noarch.rpm   # back to the shipped package, qpdf stays installed
qubes-pdf-converter-2.2.1-1.fc44.noarch.rpm: digests signatures OK
Complete!
qubes-pdf-converter-2.2.1-1.fc44.noarch
qpdf-12.3.2-1.fc44.x86_64
qpdf-libs-12.3.2-1.fc44.x86_64
0

### P3. SHIPPED 2.2.1 with qpdf installed in the template: same command
qubes-pdf-converter-2.2.1-1.fc44.noarch; qpdf-12.3.2-1.fc44.x86_64
$ pdfinfo locked.pdf | grep -E 'Error|Encrypted'
Command Line Error: Incorrect password
$ pdfinfo -upw secret locked.pdf | grep Encrypted
Encrypted:       yes (print:yes copy:yes change:yes addNotes:yes algorithm:AES-256)
$ qvm-convert-pdf --password secret locked.pdf
Sending file to Disposable VM...
 /home/user/locked.pdf...0/?
 /home/user/locked.pdf...1/1
 /home/user/locked.pdf...done
Total Sanitized Files:  1/1
(exit 0)
$ ls
Desktop
Documents
Downloads
Music
Pictures
Public
QubesUntrustedPDFs
Templates
Videos
locked.trusted.pdf
plain.pdf
raw-locked.txt
$ pdfinfo locked.trusted.pdf | grep -E 'Error|Encrypted'
Command Line Error: Incorrect password
$ pdfinfo -upw secret locked.trusted.pdf | grep -E 'Pages|Encrypted|Producer'
Pages:           1
Encrypted:       yes (print:yes copy:yes change:yes addNotes:yes algorithm:AES-256)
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

</details>

<details><summary>With a package built from main 7ea66b6 plus <code>Requires: qpdf</code></summary>

```
### P4. main 7ea66b6 + 'Requires: qpdf', built with the repo's spec (qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44)
Complete!
qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44.noarch
qpdf-12.3.2-1.fc44.x86_64
$ rpm -qR qubes-pdf-converter | grep qpdf
qpdf
qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44.noarch; qpdf-12.3.2-1.fc44.x86_64
$ pdfinfo locked.pdf | grep -E 'Error|Encrypted'
Command Line Error: Incorrect password
$ pdfinfo -upw secret locked.pdf | grep Encrypted
Encrypted:       yes (print:yes copy:yes change:yes addNotes:yes algorithm:AES-256)
$ qvm-convert-pdf --password secret locked.pdf
Sending file to Disposable VM...
 /home/user/locked.pdf...0/?
 /home/user/locked.pdf...1/1
 /home/user/locked.pdf...done
Total Sanitized Files:  1/1
(exit 0)
$ ls
Desktop
Documents
Downloads
Music
Pictures
Public
QubesUntrustedPDFs
Templates
Videos
locked.trusted.pdf
plain.pdf
raw-locked.txt
$ pdfinfo locked.trusted.pdf | grep -E 'Error|Encrypted'
Command Line Error: Incorrect password
$ pdfinfo -upw secret locked.trusted.pdf | grep -E 'Pages|Encrypted|Producer'
Pages:           1
Encrypted:       yes (print:yes copy:yes change:yes addNotes:yes algorithm:AES-256)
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

</details>
