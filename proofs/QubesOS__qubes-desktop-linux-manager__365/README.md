# qubes-desktop-linux-manager#365: dom0 copy button after a qube image copy, live on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/365, head `ce1a405d0f54`, tested as a backport onto `v4.3.26` (`5e1cbdc4`), because a dom0 package built from `main` doesn't install on 4.3.

After a qube copies an image to the global clipboard, pressing Global Config's **Copy system information to global clipboard** button (This Device page, `copy_to_global_clipboard()` in `gtk_utils.py`) in dom0 replaces the text but leaves the old image and its metadata. With the official 4.3.26-1 RPM, the next paste into another qube delivered the old 400x300 image from `e2e-l2-ca` instead of the system information text. With the PR, the image is truncated, the metadata says `dom0`, and the paste delivered the text.

| step | official `4.3.26-1` RPM | `v4.3.26` + PR RPM |
|---|---|---|
| 1. image copied in `e2e-l2-ca` (Ctrl+Shift+C) | `.image` 480000 B, metadata `vmname: e2e-l2-ca` | same |
| 2. Global Config copy in dom0 | `.bin` 323 B, `.image` still 480000 B, metadata still `e2e-l2-ca` with the old timestamp | `.bin` 323 B, `.image` 0 B, metadata `vmname: dom0`, new timestamp |
| 3. paste into `e2e-l2-cb` (Ctrl+Shift+V) | `IMAGE 400x300`, notification "copied 480000 bytes" (`365-stock-paste-result.png`) | the text, notification "copied 323 bytes" (`365-bpdlm365-paste-result.png`) |

This needs image clipboard support, which is in `qubes-gui-daemon` and `qubes-gui-agent` `main` (protocol 1.9) and not in the 4.3.20 packages. Released 4.3 systems with the stock GUI daemon only pass text, so there the stale `.image` is not used. The text copy itself works with both builds.

## How the test was run

- dom0 `qubes-gui-daemon` `4.4.0-1.gdmain` (built from `main` `4d8c2519`) and qubes `e2e-l2-ca`, `e2e-l2-cb` (fedora-44-xfce clone) with `qubes-gui-agent` `4.4.2` from `main` `2ff799ab`. The stock 4.3.20 GUI daemon set was reinstalled at the end (`rpm -V` clean).
- `l2e_clip.py` (GTK3) owns `e2e-l2-ca`'s clipboard with a generated 400x300 image, and in `e2e-l2-cb` shows what its clipboard holds. Keys went in with `xdotool key` to the focused qube window. The dom0 button was pressed with Tab/space until `qubes-clipboard.bin.source` changed.
- `qubes-desktop-linux-manager` RPMs from the repository's spec (Fedora 41 container). Restored to the official RPM at the end (header SHA-256 match, `rpm -V` clean).

## Environment

Bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel `6.18.64-1.qubes.fc41`. KSM is off in this dom0.

## Files

`t365.log`, full-screen screenshots `365-<build>-{tool,after-dom0-copy,paste-result}.png` for both builds, `tclip.sh` (`t365.sh` calls it), `l2e_clip.py`, `trace-*.txt`, `traces.md`.

## Not covered

The size limit (a >256,000-byte copy) was not re-run here; the PR body shows its error dialog from an earlier live run.
