Converting an image from the file manager can move the unconverted image into another directory. `qvm-convert-img.gnome` runs `mv -f "$1" "$1-untrusted"`. If `<file>-untrusted` is a symlink to a directory (for example one that came out of an extracted archive), `mv` moves the image into that directory, replacing any file with the same name there, and the conversion then fails.

`mv -T` replaces the `-untrusted` name itself and never moves into it. If `<file>-untrusted` is a real directory, `mv` now fails and the image stays where it was. The PR also passes `--` before the file names to `qimg-convert-client`, so `qvm-convert-img -dash.png out.png` no longer stops with an argparse error.

Live result on Qubes OS 4.3.2 (Fedora 44 qube, qubes-img-converter 1.2.19, coreutils 9.10, conversion in `default-dvm`):

| Case | 1.2.19 | This PR |
|---|---|---|
| `photo.png-untrusted -> ~/Documents`, then the file manager action on `photo.png` | `~/Documents/photo.png` replaced by the unconverted file, conversion fails | `~/Documents/photo.png` unchanged, `photo.png` converted in place |
| `qvm-convert-img -dash.png dash-out.png` | `error: the following arguments are required: DST` | converted |
| Normal conversion, re-conversion over an existing `-untrusted` file, CLI JPEG | pass | pass |

The file manager action was run as `/usr/lib/qubes/qvm-actions.sh img <file>` without a display, so the zenity progress dialog wasn't shown (nested lab, KSM on at L0, nothing timing-related). The real-directory case was checked with coreutils `mv` only: `mv: cannot overwrite directory 'a.png-untrusted' with non-directory 'a.png'`, exit 1.

Proof and raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c7ffea2780269c8c2610f77c2153eda5911882da/proofs/QubesOS__qubes-app-linux-img-converter__mv-no-target-dir/README.md

<details>
<summary>Live trace: qubes-img-converter 1.2.19 vs this PR</summary>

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
    
    (zenity:1119): Gdk-WARNING **: 19:38:08.431: Cannot get portal org.freedesktop.host.portal.Registry version: GDBus.Error:org.freedesktop.DBus.Error.NameHasNoOwner: Could not activate remote peer 'org.freedesktop.portal.Desktop': startup job failed
    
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
