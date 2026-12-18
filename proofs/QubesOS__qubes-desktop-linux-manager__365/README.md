# qubes-desktop-linux-manager#365: with the PR, a dom0 text copy no longer pastes the previous qube image

After a qube copied an image to the global clipboard, pressing Global Config's **Copy system information to global clipboard** button in dom0 replaced the text but left the old image and its metadata. With the official 4.3.26-1 RPM, the next paste into another qube delivered the old 400x300 image instead of the system information text. With the PR, the image is truncated, the metadata says `dom0`, and the paste delivered the text. Both builds ran on bare-metal Qubes OS 4.3.2. The raw output is in [`t365.log`](t365.log).

This needs image clipboard support, which is in `qubes-gui-daemon` and `qubes-gui-agent` `main` (protocol 1.9) and not in the 4.3.20 packages. Released 4.3 systems with the stock GUI daemon only pass text, so there the stale `.image` is not used. The text copy itself works with both builds.

Pull request: [QubesOS/qubes-desktop-linux-manager#365](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/365), open on 18 December 2026. This page covers head `ce1a405d0f54`. The pull request now has head `8f33cf98`, a later revision with the fix and its test in two commits. That revision has its own record: [QubesOS__qubes-desktop-linux-manager__365-r2](../QubesOS__qubes-desktop-linux-manager__365-r2/README.md).

## Result

The image was copied in qube A with Ctrl+Shift+C and pasted into qube B with Ctrl+Shift+V. The button is on the This Device page of Global Config (`copy_to_global_clipboard()` in `gtk_utils.py`).

| Step | official `4.3.26-1` RPM | `v4.3.26` + PR RPM |
|---|---|---|
| 1. qube A copies an image | `.image` 480000 B, metadata `vmname` is qube A | same |
| 2. Global Config copy in dom0 | `.bin` 323 B, `.image` still 480000 B, metadata still qube A with the old timestamp | `.bin` 323 B, `.image` 0 B, metadata `vmname: dom0`, new timestamp |
| 3. paste into qube B | `IMAGE 400x300`, notice "copied 480000 bytes" | the text, notice "copied 323 bytes" |

The paste into qube B with the official 4.3.26-1 RPM: the target window holds the old image, and the notification says 480000 bytes were copied.

![Official 4.3.26-1: the target qube receives the old 400x300 image](365-stock-paste-result.png)

The same paste with the PR: the target window holds the system information text, and the notification says 323 bytes.

![With the PR: the target qube receives the system information text](365-bpdlm365-paste-result.png)

## How the test was run

- dom0 ran `qubes-gui-daemon` `4.4.0-1.gdmain`, built from `main` `4d8c2519`. Qubes A and B (on a fedora-44-xfce clone) ran `qubes-gui-agent` `4.4.2` from `main` `2ff799ab`. The stock 4.3.20 GUI daemon set was reinstalled at the end (`rpm -V` clean).
- `l2e_clip.py` (GTK3) owns the clipboard of qube A with a generated 400x300 image, and in qube B shows what its clipboard holds. Keys went in with `xdotool key` to the focused qube window. The dom0 button was pressed with Tab/space until `qubes-clipboard.bin.source` changed.
- The `qubes-desktop-linux-manager` RPMs were built from the repository's spec in a Fedora 41 container ([`rpmb.sh`](rpmb.sh)). The PR was backported to `v4.3.26` as commit `5e1cbdc4`, because a dom0 package built from `main` doesn't install on 4.3. At the end the official RPM was restored (header SHA-256 match, `rpm -V` clean).

## Environment

- Bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel `6.18.64-1.qubes.fc41`.
- KSM is off in this dom0, and no result here is a timing or memory figure.

## Not covered

- The size limit (a >256,000-byte copy) was not re-run here. The PR body shows its error dialog from an earlier live run.

## Files

- [`t365.log`](t365.log): the whole run with both builds.
- Full-screen screenshots `365-<build>-{tool,after-dom0-copy,paste-result}.png` for both builds: the Global Config window, the state after the dom0 copy, and the paste result.
- [`t365.sh`](t365.sh), [`tclip.sh`](tclip.sh) (`t365.sh` calls it) and [`l2e_clip.py`](l2e_clip.py): the test scripts.
- [`trace-1-before.txt`](trace-1-before.txt), [`trace-2-after.txt`](trace-2-after.txt), [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces as files and in folded blocks, with the clipboard sizes and metadata of each step, and the summary written for the pull request.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
