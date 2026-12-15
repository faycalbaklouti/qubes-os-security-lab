# End-to-end proof: `QubesOS/qubes-app-linux-img-converter` (`mv -fT --` and `--` option terminator)

- **Upstream base:** `QubesOS/qubes-app-linux-img-converter` `main` `a2a93245a43cbee90ba76a6fe933cb1c7beb18ca` (`1.2.19`)
- **Environment:** Live Qubes OS 4.3.2 nested KVM lab (`qubes-core-dom0-4.3.53-1.fc41.noarch`, throwaway `fedora-44-xfce` AppVM with `qubes-img-converter-1.2.19-1.fc44.noarch`, `GraphicsMagick-1.3.45-7.fc44.x86_64`, `coreutils-9.10-5.fc44.x86_64`, `default-dvm` DispVM; KSM enabled on nested host, functional test unaffected by KSM)
- **Patch:** [`02-img-converter-mv-T.patch`](02-img-converter-mv-T.patch) (5 lines across `qvm-convert-img.gnome`, `qvm-convert-img-gnome`, `qvm-convert-img`)
- **Raw trace:** [`live-e2e.log`](live-e2e.log)

## Before / After Results

| Case | Stock `1.2.19-1.fc44` | Patched (`mv -fT --` + `--`) |
|---|---|---|
| `<file>-untrusted -> ~/Documents` symlink + `/usr/lib/qubes/qvm-actions.sh img ~/Downloads/holiday/photo.png` | `~/Documents/photo.png` overwritten with raw unsanitized file (`sha256` changed `aab22543ac3a20bd` -> `cbe00362050a9d11`, `marker=1`) | `~/Documents/photo.png` unchanged (`sha256=aab22543ac3a20bd`, `marker=0`); symlink replaced with `photo.png-untrusted` and sanitized `photo.png` written |
| Leading-dash filename (`qvm-convert-img -dash.png dash-out.png`) | Failed (`qimg-convert-client: error: the following arguments are required: DST`) | Converted cleanly (`PNG image data, 8 x 8`, `marker=0`) |
| Normal PNG conversion, re-conversion over existing `-untrusted`, and CLI JPEG conversion | Passed | Passed (`marker=0`, `backup_marker=1`, JPEG `JFIF standard 1.01`) |

## Scope not covered

- `zenity` progress dialog rendering was not tested on an interactive X11 display (headless `qvm-run` session had no `DISPLAY`).
- `qvm-convert-img-gnome` is not installed by `Makefile` on Fedora 44; its syntax was checked with `bash -n`.
