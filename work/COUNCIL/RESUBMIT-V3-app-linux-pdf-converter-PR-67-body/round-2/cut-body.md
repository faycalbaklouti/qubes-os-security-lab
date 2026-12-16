`qvm-convert-pdf` fails when the PDF and archive directory are on different filesystems, as with a PDF in `/tmp` (tmpfs in Fedora templates). It writes the trusted PDF but can't archive the original:

```
error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'
```

The job counts as failed and leaves the untrusted original beside the trusted PDF, even with `--archive <dir>`.

Archiving now uses `shutil.move()`, as the trusted output already does. It still renames on the same filesystem, and copies and deletes across filesystems. If the archive contains a directory named like the original, the file now goes inside it instead of failing to move.

Fixes QubesOS/qubes-issues#11393

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2 (bare metal) with a Fedora 44 template, using RPMs built from main (7ea66b6) and from this branch. Before the change, three cases ended with 0/1 and Errno 18: a PDF in `/tmp`, a PDF on a loop-mounted ext4 image, and `--archive ~/myarchive` with a file in `/tmp`. With the fix, all three reported 1/1 and archived the original. Both versions handled a PDF in home and `--in-place` identically and overwrote an existing archive file of the same name. I didn't test the file-manager action, a real USB drive or Debian templates. Full logs: PROOF_URL

</details>

<details><summary>Before: main 7ea66b6</summary>

```
$ cp src-plain.pdf /tmp/doc.pdf; qvm-convert-pdf /tmp/doc.pdf; echo "exit code: $?"
error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'
Total Sanitized Files:  0/1
exit code: 1
```

</details>

<details><summary>After: this branch</summary>

```
$ cp src-plain.pdf /tmp/doc.pdf; qvm-convert-pdf /tmp/doc.pdf; echo "exit code: $?"
Total Sanitized Files:  1/1
exit code: 0
-- ~/QubesUntrustedPDFs:
doc.pdf
$ cp src-plain.pdf ~/home.pdf; qvm-convert-pdf ~/home.pdf; echo "exit code: $?"
Total Sanitized Files:  1/1
exit code: 0
```

</details>

<details><summary>Unit tests: main (base), this branch (head), this branch with the fix reverted (revert)</summary>

```
## arm base
Ran 95 tests in 0.105s
OK
## arm head
Ran 96 tests in 0.103s
OK
## arm revert
ERROR: test_014_archive_from_other_filesystem (qubespdfconverter.tests.test_client.TC_ClientCancel.test_014_archive_from_other_filesystem)
OSError: [Errno 18] Invalid cross-device link
```

</details>

Written with AI assistance: AI found the bug, wrote the code and this text, and ran the unit tests and the Qubes OS 4.3.2 runs, with no manual checks.
