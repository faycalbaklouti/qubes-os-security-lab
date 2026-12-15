If a PDF sits next to a symlink named `<name>.trusted.pdf`, `qvm-convert-pdf` overwrites the file the symlink points to with the converted PDF. Both can come from an extracted tar archive, so the archive picks which file in the qube gets replaced.

The output is built in `/tmp` and moved next to the input with `shutil.move()`. `/tmp` is a separate filesystem in Qubes, so the move turns into a copy, and the copy opens the existing destination and follows the symlink. This change removes a symlink at the destination before the move, so the output is always a regular file next to the input. A regular file there is still overwritten as before.

`qvm-copy` can't deliver such a symlink (`qfile-unpacker` keeps symlinks inside the copied tree), so this needs an archive or similar unpacked in the calling qube. The written content is the converted PDF, not chosen bytes.

Tested on Qubes OS 4.3.2 (nested lab) in a `fedora-44-xfce` qube, converting through a real disposable, with each package installed in turn. The archive held `bundle/doc.pdf` and `bundle/doc.trusted.pdf -> /home/user/u12v/canary.txt`.

| Package | canary after `qvm-convert-pdf extracted/bundle/doc.pdf` | `doc.trusted.pdf` |
|---|---|---|
| 2.2.1 (shipped) | replaced by the PDF | still the symlink |
| 2.2.2 (`main`, built) | replaced by the PDF | still the symlink |
| 2.2.2 + this commit (built) | unchanged | regular file, PDF, 1 page |

A plain conversion without a symlink worked the same with all three. The new unit test fails on `main` (`b'sanitized' != b'canary'`) and passes with the fix; the suite goes from 95 to 96 passed. This doesn't touch `Job._archive()`, which #67 changes. Full record: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8f1e5ad2076bcc2d272ac70b395d67f5c577fb55/proofs/QubesOS__qubes-app-linux-pdf-converter__output-symlink/README.md).

<details><summary>Live run: shipped 2.2.1, main, main + this commit</summary>

```
=== dom0 dom0 boot_id ad2c0b25-3d68-41b2-aed9-295fd7370e9e; qubes-core-dom0-4.3.53-1.fc41.noarch; default_dispvm=
[before-shipped-2.2.1] package: qubes-pdf-converter-2.2.1-1.fc44.noarch
[before-shipped-2.2.1] /tmp: 44 home: 51728  (different st_dev = different filesystems)
[before-shipped-2.2.1] archive listing:
    drwxr-xr-x user/user         0 2026-12-12 17:43 bundle/
    lrwxrwxrwx user/user         0 2026-12-12 17:43 bundle/doc.trusted.pdf -> /home/user/u12v/canary.txt
    -rw-r--r-- user/user      3386 2026-12-12 17:43 bundle/doc.pdf
[before-shipped-2.2.1] canary before: SAFE canary 1797097406
[before-shipped-2.2.1] qvm-convert-pdf rc=0
     /home/user/u12v/extracted/bundle/doc.pdf...done
     /home/user/u12v/extracted/bundle/doc.pdf...done
     /home/user/u12v/extracted/bundle/doc.pdf...done
    Total Sanitized Files:  1/1
[before-shipped-2.2.1] canary after: %PDF-1.4.% created by Pillow PDF driver.
[before-shipped-2.2.1] output: lrwxrwxrwx. 1 user user 26 Dec 12 17:43 doc.trusted.pdf -> /home/user/u12v/canary.txt; type: symbolic link to /home/user/u12v/canary.txt
[before-shipped-2.2.1] regression plain/a.pdf rc=0 -> PDF document, version 1.4, 1 page(s); archived: a.pdf doc.pdf 
rpm-V-clean
[before-main-2.2.2] package: qubes-pdf-converter-2.2.2-1.u12vmain.fc44.noarch
[before-main-2.2.2] /tmp: 44 home: 51728  (different st_dev = different filesystems)
[before-main-2.2.2] archive listing:
    drwxr-xr-x user/user         0 2026-12-12 17:44 bundle/
    lrwxrwxrwx user/user         0 2026-12-12 17:44 bundle/doc.trusted.pdf -> /home/user/u12v/canary.txt
    -rw-r--r-- user/user      3386 2026-12-12 17:44 bundle/doc.pdf
[before-main-2.2.2] canary before: SAFE canary 1797097494
[before-main-2.2.2] qvm-convert-pdf rc=0
     /home/user/u12v/extracted/bundle/doc.pdf...done
     /home/user/u12v/extracted/bundle/doc.pdf...done
     /home/user/u12v/extracted/bundle/doc.pdf...done
    Total Sanitized Files:  1/1
[before-main-2.2.2] canary after: %PDF-1.4.% created by Pillow PDF driver.
[before-main-2.2.2] output: lrwxrwxrwx. 1 user user 26 Dec 12 17:44 doc.trusted.pdf -> /home/user/u12v/canary.txt; type: symbolic link to /home/user/u12v/canary.txt
[before-main-2.2.2] regression plain/a.pdf rc=0 -> PDF document, version 1.4, 1 page(s); archived: a.pdf doc.pdf 
rpm-V-clean
[after-fix-2.2.2] package: qubes-pdf-converter-2.2.2-1.u12vfix.fc44.noarch
[after-fix-2.2.2] /tmp: 44 home: 51728  (different st_dev = different filesystems)
[after-fix-2.2.2] archive listing:
    drwxr-xr-x user/user         0 2026-12-12 17:46 bundle/
    lrwxrwxrwx user/user         0 2026-12-12 17:46 bundle/doc.trusted.pdf -> /home/user/u12v/canary.txt
    -rw-r--r-- user/user      3386 2026-12-12 17:46 bundle/doc.pdf
[after-fix-2.2.2] canary before: SAFE canary 1797097572
[after-fix-2.2.2] qvm-convert-pdf rc=0
     /home/user/u12v/extracted/bundle/doc.pdf...done
     /home/user/u12v/extracted/bundle/doc.pdf...done
     /home/user/u12v/extracted/bundle/doc.pdf...done
    Total Sanitized Files:  1/1
[after-fix-2.2.2] canary after: SAFE canary 1797097572.
[after-fix-2.2.2] output: -rw-r--r--. 1 user user 24596 Dec 12 17:46 doc.trusted.pdf; type: PDF document, version 1.4, 1 page(s)
[after-fix-2.2.2] regression plain/a.pdf rc=0 -> PDF document, version 1.4, 1 page(s); archived: a.pdf doc.pdf 
cleanup: 0 left; disposables: 2
```
</details>

<details><summary>Unit tests (Fedora 44 container, uid 1000)</summary>

```
=== pytest main (2.2.2, uid 1000)
........................................................................ [ 75%]
.......................                                                  [100%]
95 passed in 0.20s
=== pytest testonly (2.2.2, uid 1000)
            exdev = OSError(errno.EXDEV, os.strerror(errno.EXDEV))
            with mock.patch("qubespdfconverter.client.wait_proc",
                            new=mock.AsyncMock()), \
                    mock.patch("os.rename", side_effect=exdev):
                await job._start(Path(tmpdir, "archive"), 1, True)
    
>           self.assertEqual(canary.read_bytes(), b"canary")
E           AssertionError: b'sanitized' != b'canary'

qubespdfconverter/tests/test_client.py:554: AssertionError
----------------------------- Captured stderr call -----------------------------

 /tmp/tmpv3e9k6iw/test.pdf...0/?
=========================== short test summary info ============================
FAILED qubespdfconverter/tests/test_client.py::TC_Start::test_000_output_replaces_symlink
1 failed, 95 passed in 0.21s
=== pytest fix (2.2.2, uid 1000)
........................................................................ [ 75%]
........................                                                 [100%]
 /tmp/tmp9isfawo7/test.pdf...0/?

96 passed in 0.20s
```
</details>

Written with AI assistance.
