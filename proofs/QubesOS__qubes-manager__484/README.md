# qubes-manager#484: Log Viewer copy after a qube image copy, live on bare-metal Qubes OS 4.3.2

After a qube copies an image to the global clipboard, a copy from Log Viewer in dom0 replaces the text but leaves the old image and its metadata. The next paste into another qube then delivers the old image instead of the log text. This run on bare-metal Qubes OS 4.3.2 shows that with the official package, and shows the fix of [QubesOS/qubes-manager#484](https://github.com/QubesOS/qubes-manager/pull/484) at its head of 10 December 2026.

This needs image clipboard support, which is in `qubes-gui-daemon` and `qubes-gui-agent` `main` (protocol 1.9) and not in the 4.3.20 packages. Released 4.3 systems with the stock GUI daemon only pass text, so there the stale `.image` is not used. The text copy itself works with both builds.

As of 18 December 2026 the pull request is open. On 16 December it was revised into three commits: a size limit, the metadata update and the tests. The [record of that version](../QubesOS__qubes-manager__484-v3/README.md) runs it live on bare metal too.

## Result

The tested head `4d4202a404c1` was applied to `release4.3` (= 4.3.25) as `24b7c5d1`, because a dom0 package built from `main` doesn't install on 4.3. In dom0, `qubes-log-viewer` showed a 30-line test log. Both builds are RPMs: the official `4.3.25-1` and `release4.3` + PR.

| Step | Official `4.3.25-1` | With the PR |
|---|---|---|
| 1. The source qube copies an image | `.image` 480000 B, metadata of the source qube | same |
| 2. Log Viewer copy in dom0 | `.bin` 471 B, `.image` still 480000 B, metadata still of the source qube, with the old timestamp | `.bin` 471 B, `.image` 0 B, metadata `vmname: dom0`, new timestamp |
| 3. Paste into the destination qube | `IMAGE 400x300`, notification "copied 480000 bytes" | the text, notification "copied 471 bytes" |

The official package after the paste (`484-stock-paste-result.png`):

![Official 4.3.25-1 after the paste: the destination qube shows IMAGE 400x300, and the notification says 480000 bytes](484-stock-paste-result.png)

With the PR, after the same steps (`484-bpqm484-paste-result.png`):

![With the PR after the paste: the destination qube shows the log text, and the notification says 471 bytes](484-bpqm484-paste-result.png)

## How the test was run

- In dom0, `qubes-gui-daemon` `4.4.0-1.gdmain`, built from `main` `4d8c2519`. Two qubes, the source and the destination, on a fedora-44-xfce clone with `qubes-gui-agent` `4.4.2` from `main` `2ff799ab`. The stock 4.3.20 GUI daemon set was reinstalled at the end (`rpm -V` clean).
- `l2e_clip.py` (GTK3) owns the clipboard of the source qube with a generated 400x300 image. In the destination qube it shows what the clipboard holds.
- Keys went in with `xdotool key` to the focused qube window: Ctrl+Shift+C to copy, Ctrl+Shift+V to paste. The dom0 button was pressed with Tab/space until `qubes-clipboard.bin.source` changed.
- `qubes-manager` RPMs from the repository's spec (Fedora 41 container). Restored to the official RPM at the end (header SHA-256 match, `rpm -V` clean).

The qubes appear by role here and by names starting with e2e-l2 in the logs and screenshots.

## Environment

Bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel `6.18.64-1.qubes.fc41`. KSM is off in this dom0, and nothing here depends on timing or memory.

## Not covered

The size limit (a >256,000-byte copy) was not run here. The record of the revised pull request runs it live: a 300000-byte copy is refused, and the clipboard files stay unchanged.

## Files

- [`t484.log`](t484.log): the full run
- `484-<build>-{tool,after-dom0-copy,paste-result}.png`: full-screen screenshots of each step, for both builds
- [`tclip.sh`](tclip.sh), which [`t484.sh`](t484.sh) calls, and [`l2e_clip.py`](l2e_clip.py): the scripts
- `trace-*.txt` and [`traces.md`](traces.md): the traces as quoted in the PR at the time
- [`tested-paragraph.md`](tested-paragraph.md), [`rpmb.sh`](rpmb.sh): the PR text of that time and the RPM build

Written with AI assistance: AI agents ran this test, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
