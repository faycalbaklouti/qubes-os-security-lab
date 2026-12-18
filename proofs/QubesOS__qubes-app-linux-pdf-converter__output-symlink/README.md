# qvm-convert-pdf writes its output through a `<name>.trusted.pdf` symlink

If a symlink with the name of the output sits next to the PDF, qvm-convert-pdf overwrites the symlink's target with the converted PDF. The output name is `<name>.trusted.pdf`, and the PDF and the symlink can both come from the same extracted tar archive. With the patch, the output was a regular file next to the input, and the file behind the symlink stayed unchanged.

The converter builds its output in `/tmp` and moves it with `shutil.move()`. In this test `/tmp` was a different filesystem from `/home`, so the move became a copy, and the copy followed the symlink. The patch (`fix02-main.patch`) removes such a symlink before the move. A disposable converted the PDF on Qubes OS 4.3.2 nested under KVM. The log is [`logs/f02.log`](logs/f02.log).

Upstream: nothing was sent. The finding was held back until the pull request [QubesOS/qubes-app-linux-pdf-converter#67](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/67), on another bug of the same converter, got a reaction from a maintainer. #67 was merged on 16 December 2026.

## Result

| Package | Canary file | Output |
|---|---|---|
| 2.2.1 (shipped) | overwritten | still the symlink |
| 2.2.2 (`main`) | overwritten | still the symlink |
| 2.2.2 + patch | unchanged | regular file |

The output is `doc.trusted.pdf`. On 2.2.1 the canary then held `%PDF-1.4 ... created by Pillow PDF driver`. With the patch it still held `SAFE canary ...`, and the output was `PDF document, version 1.4, 1 page(s)`. With all three packages, a plain conversion gave a PDF and archived the original.

The lines of the shipped package and of the patched build, from [`logs/f02.log`](logs/f02.log):

```text
[before-shipped-2.2.1] canary after: %PDF-1.4.% created by Pillow PDF driver.
[before-shipped-2.2.1] output: lrwxrwxrwx. 1 user user 26 Dec 12 17:43 doc.trusted.pdf -> /home/user/u12v/canary.txt; type: symbolic link to /home/user/u12v/canary.txt
[...]
[after-fix-2.2.2] canary before: SAFE canary 1797097572
[...]
[after-fix-2.2.2] canary after: SAFE canary 1797097572.
[after-fix-2.2.2] output: -rw-r--r--. 1 user user 24596 Dec 12 17:46 doc.trusted.pdf; type: PDF document, version 1.4, 1 page(s)
```

The unit tests ran in a Fedora 44 container as uid 1000 ([`logs/pdf-pytest.log`](logs/pdf-pytest.log)). `main` passed 95. With only the new test added, `main` had 1 failure: `AssertionError: b'sanitized' != b'canary'`. With the patch, `main` passed 96.

## How the test was run

[`f02_guest.sh`](f02_guest.sh) builds a tar archive with two entries. They are `bundle/doc.pdf` and `bundle/doc.trusted.pdf -> /home/user/u12v/canary.txt`. It extracts the archive and runs `qvm-convert-pdf extracted/bundle/doc.pdf`, then checks the canary and the output. As a regression check it then converts a plain `plain/a.pdf` with no symlink. [`f02_run.sh`](f02_run.sh) drives it from dom0.

The packages were installed in this order in the same qube:

1. The shipped `qubes-pdf-converter-2.2.1-1.fc44`.
2. `main` (`7ea66b6b668d`, 2.2.2), built from the spec of the repository.
3. `main` plus the patch, built the same way.

`rpm -V` was clean after each install.

## Environment

- Qubes OS 4.3.2 running nested under KVM, with KSM on at the outer host (L0). No result here is a timing or memory figure.
- dom0 `qubes-core-dom0-4.3.53-1.fc41`, boot_id `ad2c0b25-3d68-41b2-aed9-295fd7370e9e`.
- Calling qube: a throwaway AppVM on `fedora-44-xfce`, with no network and `default_dispvm=default-dvm`. The conversion ran in a real disposable through `qubes.PdfConvert`.
- In the calling qube, `/tmp` had st_dev 44 and `/home` st_dev 51728.

## Notes

- `qvm-copy` cannot deliver such a symlink, because `qfile-unpacker` only accepts relative symlinks that stay inside the copied tree. The case needs an archive, which keeps absolute symlinks, or something similar extracted in the calling qube.
- The written content is the converted PDF, not bytes that an attacker chose. The effect is that one file chosen by the archive is replaced.
- The patch does not touch `Job._archive()`, which #67 changed. The two apply independently.

## Files

- [`logs/f02.log`](logs/f02.log): the three runs.
- [`logs/pdf-pytest.log`](logs/pdf-pytest.log): the unit tests.
- [`f02_guest.sh`](f02_guest.sh) and [`f02_run.sh`](f02_run.sh): the test scripts.
- [`fix02-main.patch`](fix02-main.patch): the patch.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
