# qubes-gui-daemon#190: large clipboard image paste, live on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/190, head `f14872854767c358e0fd8c4f3e67f612cc1d06ae` (tested unchanged), merge base `9d1dc964`.

Pasting a 2560x1600 image (16,384,000 bytes of RGBA, under the default `max_clipboard_image_size` of 32 MiB) into a qube makes that qube's `qubes-guid` exit on the merge base: the target qube's windows disappear and the qube's GUI has to be restarted. With the PR the image arrives in the target qube intact.

| Copy 2560x1600 image in `e2e-l2-ca` (Ctrl+Shift+C), paste into `e2e-l2-cb` (Ctrl+Shift+V) | merge base `9d1dc96` RPM | PR `f1487285` RPM |
|---|---|---|
| dom0 clipboard after the copy | `.image` 16,384,000 bytes, `"successful":1` | same |
| `qubes-guid` of the target qube after the paste | exited (`alive: NO`), the `L2E-DST` window is gone (`190-gdmb9d1-2560x1600.png`) | running |
| what the target qube's clipboard holds | nothing (`TEXT None`) | `IMAGE 2560x1600`, shown in its window (`190-gd190-2560x1600.png`) |

Regression with the PR build: a 400x300 image and a short text both paste normally (`190-gd190-regress-400x300.png`, `190-gd190-regress-text.png`).

## Setup

- dom0: `qubes-gui-daemon` RPMs from `rpm_spec/gui-daemon.spec.in` (Fedora 41 container, Qubes R4.3 repositories): `4.4.0-1.gdmb9d1` (merge base) and `4.4.0-1.gd190` (PR head), installed over the stock 4.3.20 set and restored afterwards (official RPMs reinstalled, header SHA-256 match, `rpm -V` clean). Image clipboard needs protocol 1.9, which 4.3.20 doesn't have, so this comparison is between the two `main`-based builds.
- Qubes `e2e-l2-ca` and `e2e-l2-cb`: AppVMs on a fedora-44-xfce clone with `qubes-gui-agent` 4.4.2 built from `main` `2ff799ab` (image clipboard support), no network. Both qubes were restarted before each build (after the merge-base crash, the target qube's agent needs a restart).
- `l2e_clip.py` (GTK3) owns the source qube's clipboard with a generated gradient image, and in the target qube shows what its clipboard holds. Keys were sent with `xdotool key` (XTEST) to the focused qube window.

## Environment

Bare-metal Qubes OS 4.3.2, Xen `4.19.6-7`, dom0 kernel `6.18.64-1.qubes.fc41`, `xorg-x11-server-Xorg-21.1.23-3.fc41`. KSM is off in this dom0. Package freshness against `current` + `security-testing` was not checked.

## Files

`t190.log` (xdotool usage noise removed), the four full-screen screenshots named above, `l2e_clip.py`, `t190.sh`, `trace-*.txt`, `traces.md`. The merge-base `qubes-guid`'s own error message was not captured: its log file is overwritten when the qube's GUI daemon restarts.

## Not covered

Images between 16 MB and the 64 MiB maximum; a slow target qube that stops reading the vchan (the PR's geometric growth path).
