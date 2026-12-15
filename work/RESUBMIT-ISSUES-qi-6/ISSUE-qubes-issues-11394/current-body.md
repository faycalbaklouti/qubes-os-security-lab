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

The cause is `if "Pages:" in line:` in `PdfRenderer.page_count()` (`qubespdfconverter/server.py`); `pdfinfo` prints the title before the real `Pages:` line. Changing it to `if line.startswith("Pages:"):` fixes it. I checked that on Qubes OS 4.3.2 with RPMs built from main and from main plus that change, installed in a template used by both the client qube and its disposable. With the change the same PDF converts (1/1, one page), and a plain PDF, a three-page PDF (three pages out) and a password-protected PDF with `--password` still convert. I only tested the title field. A one-line PR with a unit test is ready if you want it. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-pdf-converter__pages-metadata/README.md

Full traces of the runs above (verbatim; only lab host names removed):

<details><summary>Trace: shipped qubes-pdf-converter 2.2.1</summary>

Tests 1, 2 and 4 of this run are about #11393; test 3 is this issue.

```text
Sat Dec 12 08:43:34 AM UTC 2026
## dom0: Qubes release 4.3.2 (R4.3) qubes-core-dom0-4.3.53-1.fc41.noarch qubes-pdf-converter-dom0-2.2.1-1.fc41.noarch 
qubes.PdfConvert * @anyvm @dispvm allow
## default_dispvm of e2e-j2-pdf: default-dvm
## qube versions and filesystems
qubes-pdf-converter-2.2.1-1.fc44.noarch
poppler-utils-26.01.0-6.fc44.x86_64
python3-3.14.10-2.fc44.x86_64
/tmp: tmpfs tmpfs
/home/user: ext4 /dev/xvdb[/home]
732:            shutil.move,
805:        self.path.rename(Path(archive, self.path.name))
146:            if "Pages:" in line:
b1eca16ad96a19ca643888e69b2ddc0ff8e46d8db791e2d2390dfd21b8832f5e  /tmp/doc.pdf
Title:           Summary (Pages: 1-4)
Pages:           1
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
-- home:
/home/user/control.trusted.pdf
/home/user/titled.pdf
## TEST 4 (installed client.py with the one-line change, edited in this throwaway qube only): qvm-convert-pdf /tmp/doc2.pdf
Sat Dec 12 08:44:08 AM UTC 2026
802:    def _archive(self, archive):
803-        """Move original file into an archival directory"""
804-        Path.mkdir(archive, exist_ok=True)
805-        shutil.move(self.path, Path(archive, self.path.name))
Sending file to Disposable VM...
 /tmp/doc2.pdf...0/?
 /tmp/doc2.pdf...0/?
 /tmp/doc2.pdf...0/?
 /tmp/doc2.pdf...1/1
 /tmp/doc2.pdf...1/1
 /tmp/doc2.pdf...done
 /tmp/doc2.pdf...done
 /tmp/doc2.pdf...done
Total Sanitized Files:  1/1
exit code: 0
-- /tmp:
/tmp/doc2.trusted.pdf
-- ~/QubesUntrustedPDFs:
control.pdf
doc2.pdf
Sat Dec 12 08:44:16 AM UTC 2026
TESTS_DONE
## cleanup
0
Sat Dec 12 08:44:22 AM UTC 2026
CLEANUP_DONE
## after: 0
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-pdf-converter__pages-metadata/logs/live-shipped-2.2.1.log

</details>

<details><summary>Trace: RPM built from main 7ea66b6</summary>

```text
## phase main  Sat Dec 12 09:08:00 AM UTC 2026
## dom0: Qubes release 4.3.2 (R4.3); xen-hypervisor-4.19.6-7.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch 
## client e2e-k2-pdfc template=e2e-k2-tpl default_dispvm=e2e-k2-pdfdvm; e2e-k2-pdfdvm template=e2e-k2-tpl template_for_dispvms=True
## package in client (the disposable uses the same template e2e-k2-tpl):
$ rpm -q qubes-pdf-converter poppler-utils python3; echo "/tmp: $(findmnt -n -o FSTYPE -T /tmp)  /home: $(findmnt -n -o FSTYPE,SOURCE -T /home/user)"
qubes-pdf-converter-2.2.2-1.k2a.main.fc44.noarch
poppler-utils-26.01.0-6.fc44.x86_64
python3-3.14.10-2.fc44.x86_64
/tmp: tmpfs  /home: ext4 /dev/xvdb[/home]
$ sha256sum src-*.pdf
7bc57620d221e21492f513e24d97b1556f3b2a0c5ac3688ebf0d07765ccf41b1  src-locked.pdf
b1eca16ad96a19ca643888e69b2ddc0ff8e46d8db791e2d2390dfd21b8832f5e  src-plain.pdf
5bb22962762fe4b443d8babd8b3aef19a46d5c4a7e8ea754c1eaf671209454d3  src-three.pdf
20051a94f243076bbe976bb95ea743af855132ce77e8505623c7017fb91b9e28  src-titled.pdf
/mnt/disk ext4 /dev/loop0

(Cases A1, A2 and R1 to R5 of this run are about #11393; they are in the full file.)

### P1: PDF titled "Summary (Pages: 1-4)"
$ cp src-titled.pdf ~/titled.pdf; pdfinfo ~/titled.pdf | grep -E "^(Title|Pages)"; qvm-convert-pdf ~/titled.pdf; echo "exit code: $?"; ls -1 ~/titled*; [ -e ~/titled.trusted.pdf ] && pdfinfo ~/titled.trusted.pdf | grep "^Pages"
Title:           Summary (Pages: 1-4)
Pages:           1
Sending file to Disposable VM...
 /home/user/titled.pdf...0/?error: invalid literal for int() with base 10: '           Summary (Pages'
 /home/user/titled.pdf...fail
 /home/user/titled.pdf...fail
 /home/user/titled.pdf...fail
error: titled.pdf: Command '['/usr/bin/qrexec-client-vm', '@dispvm', 'qubes.PdfConvert+300']' returned non-zero exit status 1.
Total Sanitized Files:  0/1
exit code: 1
/home/user/titled.pdf

### R6: plain one-page PDF
$ cp src-plain.pdf ~/plain.pdf; qvm-convert-pdf ~/plain.pdf; echo "exit code: $?"; pdfinfo ~/plain.trusted.pdf | grep "^Pages"
Sending file to Disposable VM...
 /home/user/plain.pdf...0/?
 /home/user/plain.pdf...0/?
 /home/user/plain.pdf...0/?
 /home/user/plain.pdf...1/1
 /home/user/plain.pdf...1/1
 /home/user/plain.pdf...done
 /home/user/plain.pdf...done
 /home/user/plain.pdf...done
Total Sanitized Files:  1/1
exit code: 0
Pages:           1

### R7: three-page PDF keeps three pages
$ cp src-three.pdf ~/three.pdf; qvm-convert-pdf ~/three.pdf; echo "exit code: $?"; pdfinfo ~/three.trusted.pdf | grep "^Pages"
Sending file to Disposable VM...
 /home/user/three.pdf...0/?
 /home/user/three.pdf...0/?
 /home/user/three.pdf...0/?
 /home/user/three.pdf...1/3
 /home/user/three.pdf...1/3
 /home/user/three.pdf...1/3
 /home/user/three.pdf...2/3
 /home/user/three.pdf...2/3
 /home/user/three.pdf...2/3
 /home/user/three.pdf...3/3
 /home/user/three.pdf...3/3
 /home/user/three.pdf...done
 /home/user/three.pdf...done
 /home/user/three.pdf...done
Total Sanitized Files:  1/1
exit code: 0
Pages:           3

### R8: password-protected PDF with --password
$ cp src-locked.pdf ~/locked.pdf; qvm-convert-pdf --password secret ~/locked.pdf; echo "exit code: $?"; pdfinfo ~/locked.trusted.pdf | grep -E "^(Pages|Encrypted)"
Sending file to Disposable VM...
 /home/user/locked.pdf...0/?
 /home/user/locked.pdf...0/?
 /home/user/locked.pdf...0/?
 /home/user/locked.pdf...1/1
 /home/user/locked.pdf...1/1
 /home/user/locked.pdf...done
 /home/user/locked.pdf...done
 /home/user/locked.pdf...done
Total Sanitized Files:  1/1
exit code: 0
Command Line Error: Incorrect password
## done Sat Dec 12 09:10:08 AM UTC 2026
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-pdf-converter__pages-metadata/logs/live-main.log

</details>

<details><summary>Trace: main plus the one-line change (startswith)</summary>

```text
## phase pages  Sat Dec 12 09:13:01 AM UTC 2026
## dom0: Qubes release 4.3.2 (R4.3); xen-hypervisor-4.19.6-7.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch 
## client e2e-k2-pdfc template=e2e-k2-tpl default_dispvm=e2e-k2-pdfdvm; e2e-k2-pdfdvm template=e2e-k2-tpl template_for_dispvms=True
## package in client (the disposable uses the same template e2e-k2-tpl):
$ rpm -q qubes-pdf-converter poppler-utils python3; echo "/tmp: $(findmnt -n -o FSTYPE -T /tmp)  /home: $(findmnt -n -o FSTYPE,SOURCE -T /home/user)"
qubes-pdf-converter-2.2.2-1.k2c.pages.fc44.noarch
poppler-utils-26.01.0-6.fc44.x86_64
python3-3.14.10-2.fc44.x86_64
/tmp: tmpfs  /home: ext4 /dev/xvdb[/home]
$ sha256sum src-*.pdf
7bc57620d221e21492f513e24d97b1556f3b2a0c5ac3688ebf0d07765ccf41b1  src-locked.pdf
b1eca16ad96a19ca643888e69b2ddc0ff8e46d8db791e2d2390dfd21b8832f5e  src-plain.pdf
5bb22962762fe4b443d8babd8b3aef19a46d5c4a7e8ea754c1eaf671209454d3  src-three.pdf
20051a94f243076bbe976bb95ea743af855132ce77e8505623c7017fb91b9e28  src-titled.pdf
/mnt/disk ext4 /dev/loop0

### P1: PDF titled "Summary (Pages: 1-4)"
$ cp src-titled.pdf ~/titled.pdf; pdfinfo ~/titled.pdf | grep -E "^(Title|Pages)"; qvm-convert-pdf ~/titled.pdf; echo "exit code: $?"; ls -1 ~/titled*; [ -e ~/titled.trusted.pdf ] && pdfinfo ~/titled.trusted.pdf | grep "^Pages"
Title:           Summary (Pages: 1-4)
Pages:           1
Sending file to Disposable VM...
 /home/user/titled.pdf...0/?
 /home/user/titled.pdf...0/?
 /home/user/titled.pdf...0/?
 /home/user/titled.pdf...1/1
 /home/user/titled.pdf...1/1
 /home/user/titled.pdf...done
 /home/user/titled.pdf...done
 /home/user/titled.pdf...done
Total Sanitized Files:  1/1
exit code: 0
/home/user/titled.trusted.pdf
Pages:           1

### R6: plain one-page PDF
$ cp src-plain.pdf ~/plain.pdf; qvm-convert-pdf ~/plain.pdf; echo "exit code: $?"; pdfinfo ~/plain.trusted.pdf | grep "^Pages"
Sending file to Disposable VM...
 /home/user/plain.pdf...0/?
 /home/user/plain.pdf...0/?
 /home/user/plain.pdf...0/?
 /home/user/plain.pdf...1/1
 /home/user/plain.pdf...1/1
 /home/user/plain.pdf...done
 /home/user/plain.pdf...done
 /home/user/plain.pdf...done
Total Sanitized Files:  1/1
exit code: 0
Pages:           1

### R7: three-page PDF keeps three pages
$ cp src-three.pdf ~/three.pdf; qvm-convert-pdf ~/three.pdf; echo "exit code: $?"; pdfinfo ~/three.trusted.pdf | grep "^Pages"
Sending file to Disposable VM...
 /home/user/three.pdf...0/?
 /home/user/three.pdf...0/?
 /home/user/three.pdf...0/?
 /home/user/three.pdf...1/3
 /home/user/three.pdf...1/3
 /home/user/three.pdf...1/3
 /home/user/three.pdf...2/3
 /home/user/three.pdf...2/3
 /home/user/three.pdf...2/3
 /home/user/three.pdf...3/3
 /home/user/three.pdf...3/3
 /home/user/three.pdf...done
 /home/user/three.pdf...done
 /home/user/three.pdf...done
Total Sanitized Files:  1/1
exit code: 0
Pages:           3

### R8: password-protected PDF with --password
$ cp src-locked.pdf ~/locked.pdf; qvm-convert-pdf --password secret ~/locked.pdf; echo "exit code: $?"; pdfinfo -upw secret ~/locked.trusted.pdf | grep -E "^(Pages|Encrypted)"
Sending file to Disposable VM...
 /home/user/locked.pdf...0/?
 /home/user/locked.pdf...0/?
 /home/user/locked.pdf...0/?
 /home/user/locked.pdf...1/1
 /home/user/locked.pdf...1/1
 /home/user/locked.pdf...done
 /home/user/locked.pdf...done
 /home/user/locked.pdf...done
Total Sanitized Files:  1/1
exit code: 0
Pages:           1
Encrypted:       yes (print:yes copy:yes change:yes addNotes:yes algorithm:AES-256)
## done Sat Dec 12 09:13:57 AM UTC 2026
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-pdf-converter__pages-metadata/logs/live-patched.log

</details>

<details><summary>How the test PDF was made</summary>

```text
$ exiftool -Title="Summary (Pages: 1-4)" doc.pdf
    1 image files updated
$ pdfinfo doc.pdf | grep -n Pages:
1:Title:           Summary (Pages: 1-4)
9:Pages:           1
perl-Image-ExifTool-13.55-2.fc44.noarch
poppler-utils-26.01.0-6.fc44.x86_64
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-pdf-converter__pages-metadata/logs/exiftool-repro-step.log

</details>

Written with AI assistance.
