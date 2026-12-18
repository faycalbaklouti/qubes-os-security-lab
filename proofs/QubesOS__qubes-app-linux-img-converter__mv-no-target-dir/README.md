# img-converter: the file-manager conversion moved the unconverted image into another folder

The image conversion of the file manager could move the unconverted image into another folder of the same qube. That happened when a symlink named `<file>-untrusted` pointed there. In the test, it overwrote `~/Documents/photo.png` with the raw, unsanitized file. With the tested patch, `~/Documents/photo.png` stayed unchanged and the image was converted. The patched converter also converted a file whose name starts with a dash, and normal conversions still worked.

The symlink can come from an extracted archive, and both folders are in the same qube. The test ran in a throwaway Fedora 44 qube on Qubes OS 4.3.2, running nested under KVM. The full trace is [`live-e2e.log`](live-e2e.log).

Upstream: [QubesOS/qubes-app-linux-img-converter#27](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/27) was merged on 16 December 2026 at head `bff28bc2`. The merged change is smaller than the tested patch. It only turns `mv -f` into `mv -fT` in the file-manager script. The `--` option terminators of the tested patch, which fixed the leading-dash case, are not in it. The merged change has its own test in the [v3 record](../QubesOS__qubes-app-linux-img-converter__mv-no-target-dir-v3/README.md).

## Result

The stock package is `1.2.19-1.fc44`. The patched build adds `mv -fT --` and `--`.

| Case | Stock | Patched |
|---|---|---|
| Symlinked `-untrusted` file | target overwritten | target unchanged |
| File name with a leading dash | failed | converted |
| Normal conversions | passed | passed |

In the symlink case, `photo.png-untrusted` was a symlink to `~/Documents`, and the test ran `/usr/lib/qubes/qvm-actions.sh img ~/Downloads/holiday/photo.png`. The stock package overwrote `~/Documents/photo.png` with the raw, unsanitized file (`marker=1`). With the patch, `~/Documents/photo.png` was unchanged (`sha256=aab22543ac3a20bd`, `marker=0`).

The leading-dash case ran `qvm-convert-img -dash.png dash-out.png`. The stock package failed with `qimg-convert-client: error: the following arguments are required: DST`. The patched one converted it cleanly (`PNG image data, 8 x 8`, `marker=0`).

The normal cases were a PNG conversion, a re-conversion over an existing `-untrusted` file, and a JPEG conversion from the command line. With the patch they printed `marker=0`, `backup_marker=1` and JPEG `JFIF standard 1.01`.

On the stock package, the SHA-256 prefix of the file changed from `aab22543ac3a20bd` to `cbe00362050a9d11`, the prefix of the planted file. With the patch, the symlink was replaced by `photo.png-untrusted`, and a sanitized `photo.png` was written next to it. The case lines from [`live-e2e.log`](live-e2e.log):

```text
[before-stock-1.2.19] case1: /usr/lib/qubes/qvm-actions.sh img ~/Downloads/holiday/photo.png
    Exception: Something went wrong: [Errno 21] Is a directory: '/home/user/Downloads/holiday/photo.png-untrusted'
    gm identify: Unable to open file (/tmp/qimg-brYfl2Gy).
    gm identify: Request did not return an image.
    gm convert: Option '-size' requires an argument or argument is malformed.
[before-stock-1.2.19] case1 result: ~/Documents/photo.png sha256=cbe00362050a9d11 attacker=cbe00362050a9d11 marker=1
[...]
[after-patched] case1 result: ~/Documents/photo.png sha256=aab22543ac3a20bd attacker=cbe00362050a9d11 marker=0
    total 8
    -rw-r--r--. 1 user user  97 Dec 12 19:38 photo.png
    -rw-r--r--. 1 user user 112 Dec 12 19:38 photo.png-untrusted
```

## What was tested

- Upstream base: `a2a93245a43cbee90ba76a6fe933cb1c7beb18ca` on `main`, version 1.2.19.
- Patch: [`02-img-converter-mv-T.patch`](02-img-converter-mv-T.patch), 5 lines in three scripts:
  - `qvm-convert-img.gnome`, the file-manager script: `mv -fT --` for the move, and the same terminator before the arguments of the client.
  - `qvm-convert-img-gnome`: the same two changes.
  - `qvm-convert-img`: `--` before the arguments of the client.
- The patched scripts replaced those installed by 1.2.19. The log prints the SHA-256 prefixes of both scripts in each run, and `rpm -V` lists the two changed files.

## Environment

- Qubes OS 4.3.2 running nested under KVM, with `qubes-core-dom0-4.3.53-1.fc41.noarch`.
- A throwaway AppVM from `fedora-44-xfce`, with the `default-dvm` DispVM. Its packages are in the table below.
- KSM was on in the nested host. This is a functional test, which KSM doesn't affect, and no result here is a timing or memory figure.

| Packages in the qube |
|---|
| `qubes-img-converter-1.2.19-1.fc44.noarch` |
| `GraphicsMagick-1.3.45-7.fc44.x86_64` |
| `coreutils-9.10-5.fc44.x86_64` |

## Not covered

- The rendering of the `zenity` progress dialog on an interactive X11 display. The headless `qvm-run` session had no `DISPLAY`.
- `qvm-convert-img-gnome` in use. The `Makefile` doesn't install it on Fedora 44, so its syntax was checked with `bash -n`.

## Files

- [`live-e2e.log`](live-e2e.log): the raw trace of both runs.
- [`02-img-converter-mv-T.patch`](02-img-converter-mv-T.patch): the tested patch.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
