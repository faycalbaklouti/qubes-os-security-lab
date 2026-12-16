qvm-convert-pdf fails when the PDF is on a different filesystem from the archive directory, for example in /tmp (a tmpfs in Fedora templates). The trusted PDF is written, but archiving the original in ~/QubesUntrustedPDFs fails with `[Errno 18] Invalid cross-device link`. The job fails, leaving the untrusted original beside the trusted PDF. This also applies to `--archive <dir>`.

Only when renaming the original fails with EXDEV does `shutil.move()` copy it to the archive and delete the source. Passing the archive directory to `shutil.move()` makes the move fail if a file or directory of the same name exists, leaving both untouched. Any other rename error fails the job as before.

<details><summary><strong>Testing and verification</strong></summary>

I tested RPMs from main and this branch in a Fedora 44 template clone on Qubes OS 4.3.2. On main, converting a PDF from /tmp, from a loop-mounted ext4 image, or with `--archive ~/myarchive` gave 0/1 and Errno 18. With this branch each gave 1/1, and the original was archived. A PDF in home, `--in-place` and a read-only archive gave the same result as on main. For PDFs in /tmp, a name collision with an archived file or directory failed the job and preserved both, as on main. The unit tests pass (97), and the new EXDEV test fails with client.py from main. I didn't test the file-manager action, a real USB drive or Debian templates. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9a6b3483864333de18368c838907fdddb780de9e/proofs/QubesOS__qubes-app-linux-pdf-converter__archive-exdev-revision/README.md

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
