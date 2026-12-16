`qvm-convert-pdf` fails when the PDF is on a different filesystem than the archive directory, for example a file in `/tmp` (a tmpfs in Fedora templates) or on another mounted drive. The trusted PDF is written, but moving the original to `~/QubesUntrustedPDFs` then fails:

```
error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'
```

The job is counted as failed, and the untrusted original stays next to the trusted PDF. The same happens with `--archive <dir>` when the directory is on another filesystem.

The original is now moved with `shutil.move()`, the same way the trusted output already is. It still renames on the same filesystem, and copies and deletes across filesystems. Like the output move, it also puts the original inside a same-name directory in the archive, where the rename used to fail.

The second commit adds a test that makes `os.rename()` fail with EXDEV. It fails without the fix.

Fixes QubesOS/qubes-issues#11393

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2 (bare metal) with a Fedora 44 template, using RPMs built from main (7ea66b6) and from this branch. Before the change, three cases ended with 0/1 and Errno 18: a PDF in `/tmp`, a PDF on a loop-mounted ext4 image, and `--archive ~/myarchive` with a file in `/tmp`. With the change, each case gave 1/1 and the original ended up in the archive. Three cases behaved the same before and after: a PDF in home, `--in-place`, and a file whose name is already in the archive (it is overwritten, as before). The unit tests pass, and the new test fails with the fix reverted. I didn't test the file-manager action, a real USB drive or Debian templates. Full logs: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

Before (main 7ea66b6):

```
$ cp src-plain.pdf /tmp/doc.pdf; qvm-convert-pdf /tmp/doc.pdf; echo "exit code: $?"
error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'
Total Sanitized Files:  0/1
exit code: 1
```

After (this change):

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

Unit tests (CI command, final tree):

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

Written with AI assistance: AI found the bug, wrote the code and this text, and ran all tests on Qubes OS 4.3.2, with no manual checks.
