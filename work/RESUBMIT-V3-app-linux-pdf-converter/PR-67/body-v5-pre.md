qvm-convert-pdf fails when the PDF is on a different filesystem from the archive directory, for example in /tmp (a tmpfs in Fedora templates) or on a mounted drive. The trusted PDF gets written, but moving the original to ~/QubesUntrustedPDFs fails with `[Errno 18] Invalid cross-device link`. The job counts as failed, and the untrusted original stays next to the trusted PDF. The same happens with `--archive <dir>` when the file and that directory are on different filesystems.

With this change, the original is still renamed first. Only if the rename fails with EXDEV is the file moved into the archive directory with `shutil.move()`, which copies and then deletes. `shutil.move()` gets the directory, not the full path. If a file or directory with the same name is already in the archive, that move fails and both are left alone, so nothing is replaced or moved into it. Main also fails in that case. Any other rename error fails the job as before. When both are on one filesystem, nothing changes.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2, in a clone of the Fedora 44 template, with RPMs built from main and from this branch. On main, converting a PDF from /tmp, from a loop-mounted ext4 image, or with `--archive ~/myarchive` gave 0/1 and Errno 18. With this branch each gave 1/1, and the original was archived. A PDF in home, `--in-place` and a read-only archive gave the same result as on main. With a file or directory of the same name already in the archive and the PDF in /tmp, the job failed as on main and both were kept. The unit tests pass (97), and the new EXDEV test fails with client.py from main. I didn't test the file-manager action, a real USB drive or Debian templates. Full logs: PROOF_URL

</details>

<details><summary>Before (main)</summary>

```
$ cp src-plain.pdf /tmp/doc.pdf; qvm-convert-pdf /tmp/doc.pdf; echo "exit code: $?"
error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'
Total Sanitized Files:  0/1
exit code: 1
```

</details>

<details><summary>After (this branch), then a same-name file already in the archive</summary>

```
$ cp src-plain.pdf /tmp/doc.pdf; qvm-convert-pdf /tmp/doc.pdf; echo "exit code: $?"
Total Sanitized Files:  1/1
exit code: 0
-- ~/QubesUntrustedPDFs:
doc.pdf
error: dup2.pdf: Destination path '/home/user/QubesUntrustedPDFs/dup2.pdf' already exists
Total Sanitized Files:  0/1
```

</details>

<details><summary>Unit tests</summary>

```
## arm base
Ran 95 tests in 0.147s
OK
## arm head
Ran 97 tests in 0.159s
OK
## arm revert
ERROR: test_014_archive_from_other_filesystem (qubespdfconverter.tests.test_client.TC_ClientCancel.test_014_archive_from_other_filesystem)
OSError: [Errno 18] Invalid cross-device link
```

</details>

Fixes QubesOS/qubes-issues#11393

Written with AI assistance: AI found the bug, wrote the code and this text, and ran the unit tests and the Qubes OS 4.3.2 runs, with no manual checks.
