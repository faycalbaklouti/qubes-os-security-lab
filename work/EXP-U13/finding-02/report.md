# EXP-U13-02: `qubes-app-linux-img-converter` Follows `<file>-untrusted` Directory Symlinks and Destination Symlinks, and Loses Input on Failed GUI Conversions

When a user converts `photo.png` inside an untrusted folder (such as an extracted archive or shared incoming directory) via GNOME/Nautilus (`qvm-convert-img.gnome` / `qvm-convert-img-gnome`), `mv -f "${1}" "${1}-untrusted"` runs without `-T` or a symlink check. If the untrusted folder contains a symlink `photo.png-untrusted -> /home/user/Documents`, `mv -f` moves the **unsanitized** attacker file directly to `/home/user/Documents/photo.png` (overwriting any existing file there), and `zenity --progress --auto-close` exits `0`, hiding the failed conversion. In addition, `[ -f "$1" ]` and `qvm_convert_img_nautilus.py` accept symlink inputs, `qimg-convert-client` / `qvm-convert-img` / `qvm-get-image` / `qvm-get-tinted-image` (`Image.save` -> `gm convert`) overwrite destination symlink targets, and failed GUI conversions leave `"$1"` renamed to `"$1-untrusted"` with exit `0`.

- **Suggested title suffix:** `[sec:low]`
- **Component:** `QubesOS/qubes-app-linux-img-converter` (`1.2.19-1.fc44` / `1.2.19-1.fc41` shipped on Qubes OS 4.3.2; upstream `main` `a2a93245a43cbee90ba76a6fe933cb1c7beb18ca`)
- **Affected configuration:** Default (`qubes-img-converter` installed in standard Fedora/Debian AppVMs; `qubes-img-converter-dom0` in `dom0`)
- **Attacker -> Victim / Boundary:** Untrusted archive/directory creator -> caller AppVM user files outside the directory being sanitized
- **Evidence tier:** Real shipped `qubesimgconverter` (`qubes-linux-utils` `3272160ced6a`) + real GraphicsMagick (`gm`) + `shellcheck`

## Root Cause

1. **`mv -f` directory-symlink traversal + silent `zenity` exit (`qvm-convert-img.gnome:7-11`, `qvm-convert-img-gnome:8-12`):**
   - `mv -f "${1}" "${1}-untrusted"` lacks GNU coreutils `-T` (`--no-target-directory`) and `-n`, and does not check `[ -L "${1}-untrusted" ] || [ -e "${1}-untrusted" ]`. When `${1}-untrusted` is a symlink to a directory `D`, `mv` moves the raw unsanitized `${1}` to `D/$(basename "$1")`.
   - The subsequent pipeline `/usr/lib/qubes/qrexec-client-vm '@dispvm' qubes.GetImageRGBA ... | zenity --progress ... --auto-close` runs without `pipefail`, so when `qimg-convert-client` fails to open `${1}-untrusted` (which is a directory symlink) or when the DisposableVM rejects a corrupt image, `zenity` sees EOF on stdin, closes the progress dialog, and returns exit status `0`.
2. **Destination and source symlink traversal (`qimg-convert-client:42-50`, `qvm-convert-img:8`, `qvm_convert_img_nautilus.py:24-44`, `qvm-get-image`, `qvm-get-tinted-image`):**
   - `[ -f "$1" ]` dereferences symlinks (`True` if the symlink target is a regular file).
   - `qubesimgconverter.Image.save(dst)` invokes `gm convert ... dst`, which opens an existing destination symlink with `O_WRONLY | O_TRUNC` and overwrites the target file.

## Minimal Fix

- Reject symlink sources (`[ -L "$1" ]` / `os.path.islink`) across `qvm-convert-img`, `qvm-convert-img.gnome`, `qvm-convert-img-gnome`, `qimg-convert-client`, and `qvm_convert_img_nautilus.py`.
- In `qvm-convert-img.gnome` and `qvm-convert-img-gnome`, refuse existing/symlink `"${src_file}-untrusted"`, use `mv -nT --`, run conversion via a private `mkfifo` (`0600`) with `wait "$conv_pid"` so conversion failures propagate non-zero exit codes, and restore `"$untrusted"` back to `"$src_file"` on failure.
- In `qimg-convert-client`, write converted output to a sibling `tempfile.mkstemp()` file and commit atomically with `os.replace()` after refusing symlink/directory destinations; also reject symlink/directory destinations in `qvm-get-image` and `qvm-get-tinted-image`.

## Verification (`pre-fix FAIL -> post-fix PASS`)

```text
$ python3 /srv/qubes-lab/runs/completion-20261212/EXP-U13/poc_f01.py --tree /srv/qubes-lab/runs/completion-20261212/EXP-U13/src/qubes-app-linux-img-converter
[Case 1: <img_name>-untrusted dir-symlink] rc=0 victim_overwritten_with_unsanitized=True
[Case 2: destination symlink overwrite] rc=0 canary_overwritten=True
[Case 3: symlink input accepted] rc=0 symlink_processed_or_renamed=True
[Case 4: failed conversion recovery] rc=0 original_file_preserved=False
[Case 5: regression PNG + JPEG] rc_gnome=0 id_png='4 4 PNG' backup_kept=True rc_cli=0 id_jpg='4 4 JPEG' PASS=True
OVERALL: FAIL (Case 1, Case 2, Case 3, Case 4)
(exit=1)
$ git -C /srv/qubes-lab/runs/completion-20261212/EXP-U13/src/qubes-app-linux-img-converter apply --check /srv/qubes-lab/runs/completion-20261212/EXP-U13/f01.patch
(exit=0)
$ shellcheck /srv/qubes-lab/runs/completion-20261212/EXP-U13/work_f01/qvm-convert-img /srv/qubes-lab/runs/completion-20261212/EXP-U13/work_f01/qvm-convert-img.gnome /srv/qubes-lab/runs/completion-20261212/EXP-U13/work_f01/qvm-convert-img-gnome
(exit=0)
$ python3 /srv/qubes-lab/runs/completion-20261212/EXP-U13/poc_f01.py --tree /srv/qubes-lab/runs/completion-20261212/EXP-U13/work_f01
[Case 1: <img_name>-untrusted dir-symlink] rc=1 victim_overwritten_with_unsanitized=False
[Case 2: destination symlink overwrite] rc=1 canary_overwritten=False
[Case 3: symlink input accepted] rc=1 symlink_processed_or_renamed=False
[Case 4: failed conversion recovery] rc=1 original_file_preserved=True
[Case 5: regression PNG + JPEG] rc_gnome=0 id_png='4 4 PNG' backup_kept=True rc_cli=0 id_jpg='4 4 JPEG' PASS=True
OVERALL: PASS (all 4 attack/failure cases blocked & regression clean)
(exit=0)
```
