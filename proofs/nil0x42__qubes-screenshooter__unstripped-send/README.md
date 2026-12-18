# qubes-screenshooter: screenshots are sent unstripped when xwininfo or ImageMagick is missing (first version, 12 Dec)

On a real Qubes OS 4.3.2 dom0, the upstream scripts send the screenshot with the window border when xwininfo or ImageMagick is missing. The border shows the qube name in the title bar and the label color. The chosen-vm script also sends an image with its metadata when ImageMagick is missing. In every case the user sees "Screenshot sent".

The patched scripts (`4e93ca4`) send nothing and show a failure notification. With both tools installed, they behave like the upstream scripts (`8ac06ad`).

[nil0x42/qubes-screenshooter#4](https://github.com/nil0x42/qubes-screenshooter/pull/4) is open on 18 December 2026. It was revised on 16 December 2026 (head `82c2a4b4`). The [record of that revision](../nil0x42__qubes-screenshooter__unstripped-send-v3/README.md), which the PR description links, tests stock, patched and reverted scripts and reports the same results as this first run.

## Result

From `ss-run.log`. In state A both tools are installed, state B has no xwininfo, and state C has no ImageMagick.

| State, script | Upstream | Patched |
|---|---|---|
| A, active-vm | client area only | same |
| A, chosen-vm | metadata removed | same |
| B, active-vm | **border and title bar sent** | nothing sent |
| B, chosen-vm | metadata removed | same |
| C, active-vm | **border and title bar sent** | nothing sent |
| C, chosen-vm | **metadata kept** | nothing sent |

1. State A, active-vm: 379x160 (client area only), a success notification, and the qube clipboard has `image/png`. The same with the patch.
2. State A, chosen-vm: 120x80, metadata removed. The same with the patch.
3. State B (no xwininfo), active-vm. Upstream: 387x188 **with the title bar, which shows the qube name in brackets and "K1A TEST WINDOW", and the border**, and a success notification. Patched: nothing sent, "Could not get window geometry, screenshot not sent".
4. State B, chosen-vm: 120x80, metadata removed. The same with the patch (it needs no xwininfo).
5. State C (no ImageMagick), active-vm. Upstream: 387x188 **with the title bar and the border**, and a success notification. Patched: nothing sent, "Could not strip window border, screenshot not sent".
6. State C, chosen-vm. Upstream: 120x80 **with `secret-metadata-marker` still in the file**. Patched: nothing sent, "Could not strip EXIF info, screenshot not sent".

The "qube clipboard targets" line after a patched failure still shows `image/png` from the previous, successful run. Nothing new was sent: the qube's `~/QubesIncoming/dom0` stayed empty.

All PNGs in `out/` were opened and checked: `*-received.png` shows the received file and `*-desktop.png` the screen immediately afterwards. `contact-sheet-screens.png` and `contact-sheet-received-files.png` show them side by side. The files the qube received:

![Contact sheet of the files the qube received: in states B and C the upstream active-vm script sent the window with its title bar, the patched one sent nothing](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/81a0ce8d3fbb8cc3c5e3eca4894fdf01b14818c6/proofs/nil0x42__qubes-screenshooter__unstripped-send/contact-sheet-received-files.png)

dom0 was restored: `/opt/qubes-screenshooter` removed, `xwininfo` and ImageMagick with their dependencies removed, and `rpm -qa` identical to the start of the run.

## Recordings

- [`qubes-screenshooter-without-xwininfo-before-and-after-patch.webm`](qubes-screenshooter-without-xwininfo-before-and-after-patch.webm): state B, upstream then patched scripts.
- [`qubes-screenshooter-without-imagemagick-before-and-after-patch.webm`](qubes-screenshooter-without-imagemagick-before-and-after-patch.webm): state C, upstream then patched scripts.

`grab.sh` took root-window frames about twice a second and logged the pointer position per frame. Every scripted input (window focus, the command run, typed text, keys) was logged with a timestamp in `events.log`. The two WebM videos (VP9, real time, 4 fps) are built from those frames, with the cursor drawn at the logged position and the logged inputs as captions. There are no mouse clicks in this run.

## Environment

- Real hardware, Qubes OS 4.3.2, Xfce session of the dom0 user (screen unlocked, with the screensaver poked before each capture), xfce4-screenshooter 1.11.1, xfwm4 4.18.0, xfce4-notifyd 0.9.6, zenity 4.0.5, perl 5.40.3 (`ss-run.log`).
- Scripts installed to `/opt/qubes-screenshooter` as the README says. `xwininfo` 1.1.5-9.fc41 and ImageMagick 7.1.1.47-1.fc41 come from Fedora 41 (signatures checked) and were added and removed with `dnf` for the three states.
- Target: a throwaway qube with a purple label, showing an `xterm` titled "K1A TEST WINDOW".
- active-vm script: started exactly as the README's Print shortcut, `xfce4-screenshooter -m -w -o /opt/qubes-screenshooter/send-screenshot-to-active-vm`, with the qube window focused.
- chosen-vm script: called with a 120x80 test PNG that carries the comment `secret-metadata-marker`, as `xfce4-screenshooter -r -o` would call it after a region selection. The qube is picked in the real zenity list by typing its name.
- Desktop captures: `gm import -window root` (whole dom0 screen) about 1.5 s after the script acted, and again with the received file opened in the qube (`*-received-opened-in-qube.png`). Other sessions were using the same machine, so some captures show their "Qube Status" notifications, and the two state-C desktop captures show a dialog of another session's Windows qube in the corner.
- KSM (Linux memory page merging): off in dom0 (`/sys/kernel/mm/ksm/run` = 0). Nothing here depends on it.

## Notes on the harness

The active-vm script ends with `exec qvm-run ... xclip`, which stays open while `xclip` in the qube holds the clipboard. So `xfce4-screenshooter` does not return, which is invisible when it runs from the keyboard shortcut. `shot.sh` therefore does not wait for it, and stops that `qvm-run` after reading the qube's clipboard.

`setup-attempts/` has earlier runs with the same results:

- a run where `shot.sh` was not readable by the dom0 user;
- a run that waited on that `qvm-run` and ran zenity with the runtime directory of root (one chosen-vm selection did not happen there);
- a complete run at 09:23, without recording;
- a run at 11:10 where another qube's window covered the test window in the recording.

## Files

- `ss-run.sh` (driver, run as root under `flock /root/e2e/LOCK`), `shot.sh` (runs as the dom0 user), `grab.sh`, `ss-run.log`, `events.log`, `out/`, the contact sheets, the two WebM recordings and `setup-attempts/`. The raw frames, about 30 MB, are not published, but the videos are built from all of them.
- [`patch/0001-Don-t-send-the-screenshot-if-stripping-fails.patch`](patch/0001-Don-t-send-the-screenshot-if-stripping-fails.patch): the patch exactly as tested (applies with `git am`).
- [`traces.md`](traces.md): the full traces of the runs, as quoted in the submission.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
