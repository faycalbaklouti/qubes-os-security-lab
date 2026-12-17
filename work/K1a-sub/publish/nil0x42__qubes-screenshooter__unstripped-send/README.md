# qubes-screenshooter: screenshots are sent unstripped when xwininfo or ImageMagick is missing (end-to-end proof)

On a real Qubes OS 4.3.2 dom0 the upstream scripts (`8ac06ad`) send the screenshot with the window border (qube name in the title bar, label color) when `xwininfo` or ImageMagick is missing, and the chosen-vm script sends an image with its metadata when ImageMagick is missing. In every case the user sees "Screenshot sent". The patched scripts (`4e93ca4`) send nothing and show a failure notification; with both tools installed they behave as before.

## Environment

- Real hardware, Qubes OS 4.3.2, Xfce session of the dom0 user (screen unlocked; the screensaver was poked before each capture), xfce4-screenshooter 1.11.1, xfwm4 4.18.0, xfce4-notifyd 0.9.6, zenity 4.0.5, perl 5.40.3 (`ss-run.log`).
- Scripts installed to `/opt/qubes-screenshooter` as the README says. `xwininfo` 1.1.5-9.fc41 and ImageMagick <public-ip>-1.fc41 come from Fedora 41 (signatures checked) and were added and removed with `dnf` for the three states.
- Target: a throwaway qube `e2e-k1a-shot` (purple label) with an `xterm` titled "K1A TEST WINDOW".
- active-vm script: started exactly as the README's Print shortcut, `xfce4-screenshooter -m -w -o /opt/qubes-screenshooter/send-screenshot-to-active-vm`, with the qube window focused.
- chosen-vm script: called with a 120x80 test PNG that carries the comment `secret-metadata-marker` (as `xfce4-screenshooter -r -o` would call it after a region selection); the qube is picked in the real zenity list by typing its name.
- Desktop captures: `gm import -window root` (whole dom0 screen) about 1.5 s after the script acted, and again with the received file opened in the qube (`*-received-opened-in-qube.png`). Other sessions were using the same machine, so some captures show their "Qube Status" notifications, and the two state-C desktop captures show a dialog of another session's Windows qube in the corner.
- KSM: off in dom0 (`/sys/kernel/mm/ksm/run` = 0); nothing here depends on it.
- Recording: `grab.sh` took root-window frames about twice a second and logged the pointer position per frame; every scripted input (window focus, the command run, typed text, keys) was logged with a timestamp in `events.log`. The two WebM videos (VP9, real time, 4 fps) are built from those frames with the cursor drawn at the logged position and the logged inputs as captions. There are no mouse clicks in this run.

## Result (`ss-run.log`)

| State | Script | Upstream | Patched |
|---|---|---|---|
| A: xwininfo + ImageMagick | active-vm | 379x160 (client area only), success notification, qube clipboard has `image/png` | same |
| A | chosen-vm | 120x80, metadata removed | same |
| B: no xwininfo | active-vm | 387x188 **with title bar "[e2e-k1a-shot] K1A TEST WINDOW" and border**, success notification | nothing sent, "Could not get window geometry, screenshot not sent" |
| B | chosen-vm | 120x80, metadata removed | same (no xwininfo needed) |
| C: no ImageMagick | active-vm | 387x188 **with title bar and border**, success notification | nothing sent, "Could not strip window border, screenshot not sent" |
| C | chosen-vm | 120x80 **with `secret-metadata-marker` still in the file** | nothing sent, "Could not strip EXIF info, screenshot not sent" |

The "qube clipboard targets" line after a patched failure still shows `image/png` from the previous, successful run; nothing new was sent (the qube's `~/QubesIncoming/dom0` stayed empty).

All PNGs in `out/` were opened and checked: `*-received.png` is the file the qube got, `*-desktop.png` the screen right after. `contact-sheet-screens.png` and `contact-sheet-received-files.png` show them side by side.

dom0 was restored: `/opt/qubes-screenshooter` removed, `xwininfo` and ImageMagick with their dependencies removed, `rpm -qa` identical to the start of the run.

## Recordings

- `qubes-screenshooter-without-xwininfo-before-and-after-patch.webm`: state B, upstream then patched scripts.
- `qubes-screenshooter-without-imagemagick-before-and-after-patch.webm`: state C, upstream then patched scripts.

## Notes on the harness

The active-vm script ends with `exec qvm-run ... xclip`, which stays open while the qube's `xclip` holds the clipboard, so `xfce4-screenshooter` does not return; with the keyboard shortcut that is invisible. `shot.sh` therefore does not wait for it and stops that `qvm-run` after reading the qube's clipboard. `setup-attempts/` has earlier runs with the same results: one where `shot.sh` was not readable by the dom0 user, one that waited on that `qvm-run` and ran zenity with root's runtime directory (one chosen-vm selection did not happen there), a complete run at 09:23 without recording, and a run at 11:10 where another qube's window covered the test window in the recording.

## Files

`ss-run.sh` (driver, run as root under `flock /root/e2e/LOCK`), `shot.sh` (runs as the dom0 user), `grab.sh`, `ss-run.log`, `events.log`, `out/`, contact sheets, the two WebM recordings, `setup-attempts/`. The raw frames are not published (about 30 MB); the videos are built from all of them.

`patch/0001-Don-t-send-the-screenshot-if-stripping-fails.patch`: the patch exactly as tested (applies with `git am`). `traces.md`: the full traces of the runs, as quoted in the submission.
