# qvm-convert-pdf writes its output through a `<name>.trusted.pdf` symlink

When the PDF being converted sits next to a symlink named `<name>.trusted.pdf` (for example both come from an
extracted tar archive), `qvm-convert-pdf` overwrites the file the symlink points to with the converted PDF. The
output is built in `/tmp` and moved with `shutil.move()`; `/tmp` is a different filesystem from `/home`, so the
move becomes a copy, and the copy follows the symlink. The patch (`fix02-main.patch`) removes such a symlink before
the move, so the output is a regular file next to the input.

## Environment

- Nested Qubes OS 4.3.2 lab (KVM on AWS, KSM on at L0), dom0 `qubes-core-dom0-4.3.53-1.fc41`,
  boot_id `ad2c0b25-3d68-41b2-aed9-295fd7370e9e`.
- Calling qube: throwaway AppVM on `fedora-44-xfce`, no network, `default_dispvm=default-dvm`; the conversion ran
  in a real disposable through `qubes.PdfConvert`. `/tmp` st_dev 44, `/home` st_dev 51728.
- Packages, in order, in the same qube: shipped `qubes-pdf-converter-2.2.1-1.fc44`; `main` (`7ea66b6b668d`, 2.2.2)
  built from the repo's spec; `main` + the patch built the same way (`rpm -V` clean after each install).

## What ran

`f02_guest.sh`: builds a tar archive with `bundle/doc.pdf` and `bundle/doc.trusted.pdf -> /home/user/u12v/canary.txt`,
extracts it, runs `qvm-convert-pdf extracted/bundle/doc.pdf`, then checks the canary and the output; then converts a
plain `plain/a.pdf` with no symlink as a regression check.

## Result

| Package | canary after conversion | `doc.trusted.pdf` | plain conversion |
|---|---|---|---|
| 2.2.1 (shipped) | `%PDF-1.4 ... created by Pillow PDF driver` (overwritten) | still the symlink | PDF, original archived |
| 2.2.2 (`main`) | overwritten | still the symlink | PDF, original archived |
| 2.2.2 + patch | `SAFE canary ...` (unchanged) | regular file, `PDF document, version 1.4, 1 page(s)` | PDF, original archived |

Unit tests (Fedora 44 container, uid 1000): `main` 95 passed; `main` + only the new test: 1 failed
(`AssertionError: b'sanitized' != b'canary'`); `main` + patch: 96 passed. Log: `logs/pdf-pytest.log`.

## Notes

- `qvm-copy` cannot deliver such a symlink: `qfile-unpacker` only accepts relative symlinks that stay inside the
  copied tree. The case needs an archive (tar keeps absolute symlinks) or similar extracted in the calling qube.
- The written content is the converted PDF, not attacker-chosen bytes; the effect is that one file chosen by the
  archive is replaced.
- The patch does not touch `Job._archive()`, which open PR #67 changes; the two apply independently.

Logs: `logs/f02.log`. The throwaway qube was removed after the run.
