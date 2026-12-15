Title: qvm-convert-img: prevent <file>-untrusted directory symlink traversal and leading-dash argument confusion [sec:low]

When converting an image from an untrusted directory or extracted archive through the file manager action (`qvm-convert-img.gnome`), `mv -f "${1}" "${1}-untrusted"` follows a symlink named `<file>-untrusted` if it points to a directory. An attacker who ships `photo.png` alongside a symlink `photo.png-untrusted -> /home/user/Documents` causes the raw unsanitized `photo.png` to be moved into `/home/user/Documents/photo.png`, overwriting any existing file with the same name there.

Separately, passing filenames starting with `-` to `qvm-convert-img` or `qvm-convert-img.gnome` fails because `qimg-convert-client` parses them as `argparse` flags.

This change passes `-T --` to `mv -f` in `qvm-convert-img.gnome` and `qvm-convert-img-gnome` so the destination is always treated as a file path rather than a target directory, and adds `--` before the file arguments passed to `qimg-convert-client` in `qvm-convert-img`, `qvm-convert-img.gnome`, and `qvm-convert-img-gnome`. Existing behavior for normal conversions and re-converting an image when a regular `<file>-untrusted` backup already exists is unchanged.

Tested live on Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, Fedora 44 AppVM with `qubes-img-converter-1.2.19-1.fc44`, `GraphicsMagick-1.3.45-7.fc44`, `coreutils-9.10-5.fc44`, converting through `default-dvm`; KSM on in the nested lab, not timing-sensitive). Before the fix, converting `~/Downloads/holiday/photo.png` with `photo.png-untrusted -> /home/user/Documents` replaced `~/Documents/photo.png` with the unsanitized input (`marker=1`), and `qvm-convert-img -dash.png dash-out.png` exited with an `argparse` error. With the fix, `~/Documents/photo.png` stays unchanged (`marker=0`), `photo.png` is sanitized in place, `-dash.png` converts cleanly, and normal PNG conversion, re-conversion over an existing `-untrusted` file, and CLI JPEG conversion all pass. The `zenity` progress dialog was not tested on an interactive X11 display, and `qvm-convert-img-gnome` (not installed by `Makefile` on Fedora 44) was checked with `bash -n`. Full proof and raw trace: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c7ffea2780269c8c2610f77c2153eda5911882da/proofs/QubesOS__qubes-app-linux-img-converter__mv-no-target-dir/README.md

<details>
<summary>Before and after: live Qubes OS 4.3.2 trace (stock 1.2.19-1.fc44 vs patched)</summary>

```text
=== dom0 boot_id=67a87fa9-1d40-4abe-a6a0-7488be1aa60a qubes-core-dom0-4.3.53-1.fc41.noarch Sat Dec 12 07:34:58 PM UTC 2026 ===
=== [before-stock-1.2.19] qubes-img-converter-1.2.19-1.fc44.noarch GraphicsMagick-1.3.45-7.fc44.x86_64 coreutils-9.10-5.fc44.x86_64
[before-stock-1.2.19] sha256 gnome=fd1bda92ca30a5c3 cli=8c51f88c897aac9a
[before-stock-1.2.19] before: ~/Documents/photo.png sha256=aab22543ac3a20bd
[before-stock-1.2.19] case1: /usr/lib/qubes/qvm-actions.sh img ~/Downloads/holiday/photo.png
    Exception: Something went wrong: [Errno 21] Is a directory: '/home/user/Downloads/holiday/photo.png-untrusted'
    gm identify: Unable to open file (/tmp/qimg-brYfl2Gy).
    gm identify: Request did not return an image.
    gm convert: Option '-size' requires an argument or argument is malformed.
[before-stock-1.2.19] case1 result: ~/Documents/photo.png sha256=cbe00362050a9d11 attacker=cbe00362050a9d11 marker=1
    total 0
    lrwxrwxrwx. 1 user user 20 Dec 12 19:35 photo.png-untrusted -> /home/user/Documents
    usage: qimg-convert-client [-h] [--progress] SRC DST
    qimg-convert-client: error: the following arguments are required: DST
[before-stock-1.2.19] case2 (-dash.png): FAILED (dash-out.png not created)
[before-stock-1.2.19] reg-png1: PNG image data, 8 x 8 marker=0 backup_marker=1
[before-stock-1.2.19] reg-png-reconvert: PNG image data, 8 x 8 backup_exists=yes
[before-stock-1.2.19] reg-jpg-cli: JPEG image data, JFIF standard 1.01
S.5....T.    /usr/bin/qvm-convert-img
S.5....T.    /usr/lib/qubes/qvm-convert-img.gnome
=== [after-patched] qubes-img-converter-1.2.19-1.fc44.noarch GraphicsMagick-1.3.45-7.fc44.x86_64 coreutils-9.10-5.fc44.x86_64
[after-patched] sha256 gnome=63db880191562b9a cli=fc15f68392f4a7bb
[after-patched] before: ~/Documents/photo.png sha256=aab22543ac3a20bd
[after-patched] case1: /usr/lib/qubes/qvm-actions.sh img ~/Downloads/holiday/photo.png
    (zenity:1119): Gtk-WARNING **: 19:38:08.465: Failed to open display
[after-patched] case1 result: ~/Documents/photo.png sha256=aab22543ac3a20bd attacker=cbe00362050a9d11 marker=0
    total 8
    -rw-r--r--. 1 user user  97 Dec 12 19:38 photo.png
    -rw-r--r--. 1 user user 112 Dec 12 19:38 photo.png-untrusted
[after-patched] case2 (-dash.png): converted PNG image data, 8 x 8 marker=0
[after-patched] reg-png1: PNG image data, 8 x 8 marker=0 backup_marker=1
[after-patched] reg-png-reconvert: PNG image data, 8 x 8 backup_exists=yes
[after-patched] reg-jpg-cli: JPEG image data, JFIF standard 1.01
disposables left running: 0
```

</details>

Written with AI assistance.
