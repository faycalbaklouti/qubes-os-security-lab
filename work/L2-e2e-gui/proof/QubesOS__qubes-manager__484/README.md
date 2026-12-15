# qubes-manager#484: Log Viewer copy after a qube image copy, live on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-manager/pull/484, head `4d4202a404c1`, tested as a backport onto `release4.3` (= 4.3.25) (`24b7c5d1`), because a dom0 package built from `main` doesn't install on 4.3.

After a qube copies an image to the global clipboard, pressing Log Viewer's **Copy to global clipboard** button (`qubes-log-viewer` on a 30-line test log) in dom0 replaces the text but leaves the old image and its metadata. With the official 4.3.25-1 RPM, the next paste into another qube delivered the old 400x300 image from `e2e-l2-ca` instead of the log text. With the PR, the image is truncated, the metadata says `dom0`, and the paste delivered the text.

| step | official `4.3.25-1` RPM | `release4.3` + PR RPM |
|---|---|---|
| 1. image copied in `e2e-l2-ca` (Ctrl+Shift+C) | `.image` 480000 B, metadata `vmname: e2e-l2-ca` | same |
| 2. Log Viewer copy in dom0 | `.bin` 471 B, `.image` still 480000 B, metadata still `e2e-l2-ca` with the old timestamp | `.bin` 471 B, `.image` 0 B, metadata `vmname: dom0`, new timestamp |
| 3. paste into `e2e-l2-cb` (Ctrl+Shift+V) | `IMAGE 400x300`, notification "copied 480000 bytes" (`484-stock-paste-result.png`) | the text, notification "copied 471 bytes" (`484-bpqm484-paste-result.png`) |

This needs image clipboard support, which is in `qubes-gui-daemon` and `qubes-gui-agent` `main` (protocol 1.9) and not in the 4.3.20 packages. Released 4.3 systems with the stock GUI daemon only pass text, so there the stale `.image` is not used. The text copy itself works with both builds.

## How the test was run

- dom0 `qubes-gui-daemon` `4.4.0-1.gdmain` (built from `main` `4d8c2519`) and qubes `e2e-l2-ca`, `e2e-l2-cb` (fedora-44-xfce clone) with `qubes-gui-agent` `4.4.2` from `main` `2ff799ab`. The stock 4.3.20 GUI daemon set was reinstalled at the end (`rpm -V` clean).
- `l2e_clip.py` (GTK3) owns `e2e-l2-ca`'s clipboard with a generated 400x300 image, and in `e2e-l2-cb` shows what its clipboard holds. Keys went in with `xdotool key` to the focused qube window. The dom0 button was pressed with Tab/space until `qubes-clipboard.bin.source` changed.
- `qubes-manager` RPMs from the repository's spec (Fedora 41 container). Restored to the official RPM at the end (header SHA-256 match, `rpm -V` clean).

## Environment

Bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel `6.18.64-1.qubes.fc41`. KSM is off in this dom0.

## Files

`t484.log`, full-screen screenshots `484-<build>-{tool,after-dom0-copy,paste-result}.png` for both builds, `tclip.sh` (`t484.sh` calls it), `l2e_clip.py`, `trace-*.txt`, `traces.md`.

## Not covered

The size limit (a >256,000-byte copy) was not re-run here; the PR body shows its error dialog from an earlier live run.
