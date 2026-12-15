### Qubes OS release

Qubes OS 4.3.2 (qubes-pdf-converter 2.2.1; same code on main 7ea66b6)

### Brief summary

Converting a PDF that isn't on the same filesystem as the home directory, for example in `/tmp` (a tmpfs in the default templates) or on another mounted drive, creates the trusted PDF and then fails while moving the original to `~/QubesUntrustedPDFs`. The tool reports the conversion as failed and leaves the untrusted original next to the trusted copy.

### Steps to reproduce

1. In an app qube based on the default Fedora template: `cp some.pdf /tmp/doc.pdf`
2. `qvm-convert-pdf /tmp/doc.pdf`

### Expected behavior

`/tmp/doc.trusted.pdf` is created, `doc.pdf` is moved to `~/QubesUntrustedPDFs`, and the tool prints `Total Sanitized Files:  1/1`.

### Actual behavior

```
error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'
Total Sanitized Files:  0/1
```

The exit code is 1. `/tmp/doc.trusted.pdf` exists, `/tmp/doc.pdf` is still there, and `~/QubesUntrustedPDFs` is empty. The same happens with `--archive ~/somedir` and for a PDF on a mounted ext4 image. A PDF in the home directory converts normally.

### Additional information

`Job._archive()` moves the original with `Path.rename()`, which can't cross filesystems. The trusted output is already moved with `shutil.move()`. Nothing is lost: the trusted PDF is complete and the original stays where it was. Copying the file into the home directory first, or using `--in-place`, avoids it.

Seen on Qubes OS 4.3.2 with the shipped 2.2.1 package and with an RPM built from main. Fix with test results: QubesOS/qubes-app-linux-pdf-converter#67. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-pdf-converter__archive-exdev/README.md

Full traces of the runs above (verbatim; only lab host names removed):

<details><summary>Trace: shipped qubes-pdf-converter 2.2.1</summary>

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

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-pdf-converter__archive-exdev/logs/live-shipped-2.2.1.log

</details>

<details><summary>Trace: RPM built from main 7ea66b6 (this issue's cases)</summary>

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

### A1: PDF in /tmp (tmpfs)
$ cp src-plain.pdf /tmp/doc.pdf; qvm-convert-pdf /tmp/doc.pdf; echo "exit code: $?"; echo "-- /tmp:"; ls -1 /tmp/doc*; echo "-- ~/QubesUntrustedPDFs:"; ls -1 ~/QubesUntrustedPDFs 2>&1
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

### A2: PDF on another mounted filesystem (/mnt/disk, loop-mounted ext4)
$ cp src-plain.pdf /mnt/disk/report.pdf; qvm-convert-pdf /mnt/disk/report.pdf; echo "exit code: $?"; echo "-- /mnt/disk:"; ls -1 /mnt/disk/*.pdf; echo "-- ~/QubesUntrustedPDFs:"; ls -1 ~/QubesUntrustedPDFs 2>&1
Sending file to Disposable VM...
 /mnt/disk/report.pdf...0/?
 /mnt/disk/report.pdf...0/?
 /mnt/disk/report.pdf...0/?
 /mnt/disk/report.pdf...1/1
 /mnt/disk/report.pdf...1/1
 /mnt/disk/report.pdf...fail
 /mnt/disk/report.pdf...fail
 /mnt/disk/report.pdf...fail
error: report.pdf: [Errno 18] Invalid cross-device link: '/mnt/disk/report.pdf' -> '/home/user/QubesUntrustedPDFs/report.pdf'
Total Sanitized Files:  0/1
exit code: 1
-- /mnt/disk:
/mnt/disk/report.pdf
/mnt/disk/report.trusted.pdf
-- ~/QubesUntrustedPDFs:

### R1: PDF in the home directory
$ cp src-plain.pdf ~/home.pdf; qvm-convert-pdf ~/home.pdf; echo "exit code: $?"; ls -1 ~/home*.pdf ~/QubesUntrustedPDFs/home.pdf
Sending file to Disposable VM...
 /home/user/home.pdf...0/?
 /home/user/home.pdf...0/?
 /home/user/home.pdf...0/?
 /home/user/home.pdf...1/1
 /home/user/home.pdf...1/1
 /home/user/home.pdf...done
 /home/user/home.pdf...done
 /home/user/home.pdf...done
Total Sanitized Files:  1/1
exit code: 0
/home/user/QubesUntrustedPDFs/home.pdf
/home/user/home.trusted.pdf

### R2: --in-place on a /tmp file
$ cp src-plain.pdf /tmp/inplace.pdf; qvm-convert-pdf --in-place /tmp/inplace.pdf; echo "exit code: $?"; ls -1 /tmp/inplace*; ls ~/QubesUntrustedPDFs/inplace.pdf 2>&1 | head -1; pdfinfo /tmp/inplace.pdf | grep -E "^(Producer|Creator|Pages)"
Sending file to Disposable VM...
 /tmp/inplace.pdf...0/?
 /tmp/inplace.pdf...0/?
 /tmp/inplace.pdf...0/?
 /tmp/inplace.pdf...1/1
 /tmp/inplace.pdf...1/1
 /tmp/inplace.pdf...done
 /tmp/inplace.pdf...done
 /tmp/inplace.pdf...done
Total Sanitized Files:  1/1
exit code: 0
/tmp/inplace.trusted.pdf
ls: cannot access '/home/user/QubesUntrustedPDFs/inplace.pdf': No such file or directory
I/O Error: Couldn't open file '/tmp/inplace.pdf': No such file or directory.

### R3: --archive to a custom directory, file in /tmp
$ cp src-plain.pdf /tmp/custom.pdf; qvm-convert-pdf --archive ~/myarchive /tmp/custom.pdf; echo "exit code: $?"; ls -1 /tmp/custom*; ls -1 ~/myarchive
Sending file to Disposable VM...
 /tmp/custom.pdf...0/?
 /tmp/custom.pdf...0/?
 /tmp/custom.pdf...0/?
 /tmp/custom.pdf...1/1
 /tmp/custom.pdf...1/1
 /tmp/custom.pdf...fail
 /tmp/custom.pdf...fail
 /tmp/custom.pdf...fail
error: custom.pdf: [Errno 18] Invalid cross-device link: '/tmp/custom.pdf' -> '/home/user/myarchive/custom.pdf'
Total Sanitized Files:  0/1
exit code: 1
/tmp/custom.pdf
/tmp/custom.trusted.pdf

### R4: same name already in the archive (home file, then /tmp file)
$ echo old > ~/QubesUntrustedPDFs/dup.pdf; cp src-plain.pdf ~/dup.pdf; qvm-convert-pdf ~/dup.pdf; echo "exit code: $?"; sha256sum ~/QubesUntrustedPDFs/dup.pdf; echo old > ~/QubesUntrustedPDFs/dup2.pdf; cp src-plain.pdf /tmp/dup2.pdf; qvm-convert-pdf /tmp/dup2.pdf; echo "exit code: $?"; sha256sum ~/QubesUntrustedPDFs/dup2.pdf; ls -1 /tmp/dup2*
Sending file to Disposable VM...
 /home/user/dup.pdf...0/?
 /home/user/dup.pdf...0/?
 /home/user/dup.pdf...0/?
 /home/user/dup.pdf...1/1
 /home/user/dup.pdf...1/1
 /home/user/dup.pdf...done
 /home/user/dup.pdf...done
 /home/user/dup.pdf...done
Total Sanitized Files:  1/1
exit code: 0
b1eca16ad96a19ca643888e69b2ddc0ff8e46d8db791e2d2390dfd21b8832f5e  /home/user/QubesUntrustedPDFs/dup.pdf
Sending file to Disposable VM...
 /tmp/dup2.pdf...0/?
 /tmp/dup2.pdf...0/?
 /tmp/dup2.pdf...0/?
 /tmp/dup2.pdf...1/1
 /tmp/dup2.pdf...1/1
 /tmp/dup2.pdf...fail
 /tmp/dup2.pdf...fail
 /tmp/dup2.pdf...fail
error: dup2.pdf: [Errno 18] Invalid cross-device link: '/tmp/dup2.pdf' -> '/home/user/QubesUntrustedPDFs/dup2.pdf'
Total Sanitized Files:  0/1
exit code: 1
01d09d19c2139a46aebfb577780d123d7396e97201bc7ead210a2ebff8239dee  /home/user/QubesUntrustedPDFs/dup2.pdf
/tmp/dup2.pdf
/tmp/dup2.trusted.pdf

### R5: two files and a directory in one call
$ mkdir -p ~/dir && cp src-plain.pdf ~/dir/d1.pdf && cp src-three.pdf ~/dir/d2.pdf && cp src-plain.pdf ~/m1.pdf && cp src-plain.pdf /tmp/m2.pdf; qvm-convert-pdf ~/m1.pdf /tmp/m2.pdf ~/dir; echo "exit code: $?"; ls -1 ~/m1* /tmp/m2* ~/dir
Sending files to Disposable VMs...
 /home/user/m1.pdf...0/?
 /tmp/m2.pdf...0/?[A
 /home/user/dir/d1.pdf...0/?[A[A
 /home/user/dir/d2.pdf...0/?[A[A[A
 /tmp/m2.pdf...0/?[A
 /tmp/m2.pdf...0/?[A
 /tmp/m2.pdf...1/1[A
 /tmp/m2.pdf...1/1[A
 /tmp/m2.pdf...fail[A
 /tmp/m2.pdf...fail[A
 /home/user/dir/d1.pdf...0/?[A[A
 /home/user/dir/d1.pdf...0/?[A[A
 /home/user/dir/d1.pdf...1/1[A[A
 /home/user/dir/d1.pdf...1/1[A[A
 /home/user/dir/d1.pdf...done[A[A
 /home/user/dir/d1.pdf...done[A[A
 /home/user/dir/d2.pdf...0/?[A[A[A
 /home/user/dir/d2.pdf...0/?[A[A[A
 /home/user/dir/d2.pdf...1/3[A[A[A
 /home/user/dir/d2.pdf...1/3[A[A[A
 /home/user/dir/d2.pdf...1/3[A[A[A
 /home/user/dir/d2.pdf...2/3[A[A[A
 /home/user/dir/d2.pdf...2/3[A[A[A
 /home/user/dir/d2.pdf...2/3[A[A[A
 /home/user/dir/d2.pdf...3/3[A[A[A
 /home/user/dir/d2.pdf...3/3[A[A[A
 /home/user/dir/d2.pdf...done[A[A[A
 /home/user/dir/d2.pdf...done[A[A[A
 /home/user/m1.pdf...0/?
 /home/user/m1.pdf...0/?
 /home/user/m1.pdf...1/1
 /home/user/m1.pdf...1/1
 /home/user/m1.pdf...done
 /home/user/m1.pdf...done
 /home/user/m1.pdf...done
 /tmp/m2.pdf...fail
 /home/user/dir/d1.pdf...done
 /home/user/dir/d2.pdf...done
error: m2.pdf: [Errno 18] Invalid cross-device link: '/tmp/m2.pdf' -> '/home/user/QubesUntrustedPDFs/m2.pdf'
Total Sanitized Files:  3/4
exit code: 1
/home/user/m1.trusted.pdf
/tmp/m2.pdf
/tmp/m2.trusted.pdf
/home/user/dir:
d1.trusted.pdf
d2.trusted.pdf
```

(Cases P1 and R6 to R8 of this run are about #11394 and the password option; they are in the full file.)

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-pdf-converter__archive-exdev/logs/live-main.log

</details>

Written with AI assistance.
