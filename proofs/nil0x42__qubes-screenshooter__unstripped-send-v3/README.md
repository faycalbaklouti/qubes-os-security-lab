# qubes-screenshooter: don't send the screenshot if stripping fails (end-to-end proof)

When a stripping tool is missing in dom0, the upstream scripts still send the screenshot to the qube and show "Screenshot sent". The active-window script then sends the window border with the qube name in the title bar. The chosen-qube script sends the image with its metadata. With the change in [nil0x42/qubes-screenshooter#4](https://github.com/nil0x42/qubes-screenshooter/pull/4), nothing is sent and a notification says why. With both tools installed, the scripts behave as before.

## Where it ran

- Real hardware, Qubes OS 4.3.2, dom0 Xfce session, xfce4-screenshooter 1.11.1, xfwm4 4.18.0, xfce4-notifyd 0.9.6, zenity 4.0.5, perl 5.40.3.
- The scripts were copied to `/opt/qubes-screenshooter`, as the README says.
- The driver added and removed `xwininfo` 1.1.5-9.fc41 and ImageMagick 7.1.1.47-1.fc41 with `dnf`. With their dependencies that is 28 Fedora 41 packages, each checked with `rpm -K`.
- Three states: A has both tools installed, B has no `xwininfo`, C has no ImageMagick.
- Test qube: a throwaway AppVM of `fedora-44-xfce` with no net qube and a purple label, showing an `xterm` titled "SCREENSHOT TEST WINDOW".
- Three arms per state:

  | Arm | Scripts | sha256 of active-vm script |
  |---|---|---|
  | stock | upstream `master` `8ac06ad8e06a` | `9b2b49a2188c...` |
  | patched | the PR branch (tree `ad49022d9332`) | `8670ac3bc6b3...` |
  | reverted | the PR commit reverted | `9b2b49a2188c...` (same as stock) |

  The patched and reverted arms were exported from commit `d4289dbc54a1`. Its tree is the same as the final commit's. Only the commit message changed after that. `ss-run.log` prints the refs and every script's sha256.
- Active-window script: started exactly like the README's Print shortcut, `xfce4-screenshooter -m -w -o /opt/qubes-screenshooter/send-screenshot-to-active-vm`, with the test window focused.
- Chosen-qube script: called with a 120x80 test PNG carrying the comment `secret-metadata-marker` (as `xfce4-screenshooter -r -o` calls it after a region selection). The qube was picked in the real zenity list by typing its name.

## Result (`ss-run.log`)

| State | Script | stock and reverted | patched |
|---|---|---|---|
| A: both installed | active-vm | 379x160 image (client area only) received | same |
| A | chosen-vm | 120x80 image received, marker removed | same |
| B: no `xwininfo` | active-vm | 387x188 image with title bar "[qube] SCREENSHOT TEST WINDOW" and border received | nothing received, "Could not get window geometry, screenshot not sent" |
| B | chosen-vm | 120x80, marker removed | same (this script doesn't use `xwininfo`) |
| C: no ImageMagick | active-vm | 387x188 image with title bar and border received | nothing received, "Could not strip window border, screenshot not sent" |
| C | chosen-vm | 120x80 image received with `secret-metadata-marker` still in the file | nothing received, "Could not strip EXIF info, screenshot not sent" |

The reverted arm matches stock in every state.

Decisive lines, state B, active-window script:

```text
### B-no-xwininfo / stock scripts (stock: upstream master 8ac06ad8e06a)
  stderr: sh: line 1: xwininfo: command not found
  received in qube: ~/QubesIncoming/dom0/Screenshot_2026-12-16_06-23-38.png (387x188), metadata marker present: no

### B-no-xwininfo / patched scripts (patched: branch ef322ba894e1)
  stderr: sh: line 1: xwininfo: command not found
  stderr: Could not get window geometry, screenshot not sent
  received in qube: nothing
```

Before, without `xwininfo`, the file the qube received has the title bar with the qube name and the label-colored border:

![file received by the qube from the upstream script without xwininfo](out/B-no-xwininfo-stock-active-received.png)

After, nothing is sent and dom0 shows why. This is the whole dom0 screen, with the notification in the top right:

![dom0 screen after the patched script ran without xwininfo](out/B-no-xwininfo-patched-active-desktop.png)

dom0 was restored: `/opt/qubes-screenshooter` and the test qube removed, and every package the run added removed again. The package list and `/opt` are identical to the start of the run (`rpm-qa.before.txt` and `rpm-qa.after.txt`).

## Stub run (`stubtest.sh`, `stubtest.log`)

This run puts fake versions of the dom0 tools on `PATH` and runs both scripts from upstream `master` and from the branch in five cases. It records each command called, the notification text and the exit status. It covers one case the live run can't make: the strip failing after a successful crop.

On the branch, each failure case exits non-zero and shows the failure notification. None of them moves the file or starts the clipboard step. On `master` all ten runs move the file and report success. Both normal paths are the same on master and on the branch. The chosen-qube script doesn't crop, so its "crop fails" case is a normal send.

## Caveats

- Other test sessions were using the same machine, so the desktop captures show their windows and a qrexec confirmation dialog. That dialog also covers part of the test window, so it appears in the received screenshots. It doesn't affect the border and title-bar checks.
- Not covered: a successful `xwininfo` whose output doesn't match the geometry patterns, and `qvm-move-to-vm` or clipboard errors. The change doesn't check those.
- A first attempt stopped before any change, because dom0 lacks ghostscript's `libgs` and `dnf` couldn't resolve ImageMagick. Nothing was installed and `rpm -qa` was unchanged (`attempt1-missing-libgs/ss-run.log`). The run was repeated with the ghostscript libraries and fonts added.
- An earlier run on 12 Dec 2026 tested the first version of this change, with the same results: [proof of 12 Dec](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/94b5a931f01d64176059886f718041956f58c39c/proofs/nil0x42__qubes-screenshooter__unstripped-send/README.md).

## Files

`ss-run.sh` is the driver, run as root. `shot.sh` runs as the dom0 user and takes the screenshots the way the README's shortcuts do. `out/` has every whole-screen capture, received file and stderr. The logs, the stub run and the package lists are next to them. `patch/0001-Don-t-send-the-screenshot-if-stripping-fails.patch` is the final commit, and it applies with `git am`.

Written with AI assistance: AI wrote the change, the test scripts and this page and ran the tests, and nothing was checked by hand.

<!-- models: nil0x42/qubes-screenshooter#4 -->
## Models used for each step of nil0x42/qubes-screenshooter#4

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json after DEEP-ATTRIB: no lane or judge-queue record names the finder) |
| verification | Claude Fable 5.2 and Gemini 4 Carbon (earlier: tracker advisory 56 review field, per attribution.json); Claude Opus 5.5 (this lane, 16 Dec: live run of stock, patched and reverted scripts in three dom0 states on bare-metal Qubes OS 4.3.2, and the stub run) |
| code | Claude Opus 5.5 (this lane, 16 Dec: every changed line written again on 8ac06ad, because DEEP-ATTRIB records the author of 4f7b115 as unknown; transcript /srv/lanes/RESUBMIT-V3-nil0x42-qubes-screenshooter/out.jsonl on aws2) |
| tests | none added: the repository has no tests and no CI |
| review | earlier pre-posting review: unknown (attribution.json), GPT 6.3 Astra: plan round 1, 16 Dec (blocking, 5 points answered), GPT 6.3 Astra: patch round 2, 16 Dec (1 blocking point, commit message fixed), GPT 6.3 Astra: shape round 3, 16 Dec, VERDICT ship, tree ad49022d, GPT 6.3 Astra: prose round 1 of the body, 16 Dec (cuts and reader, clean) |
| text | Claude Opus 5.5 (prose_writer.py, clean context; then this lane's three factual fixes before the round), cut-only edits by GPT 6.3 Astra, one deleted sentence and the disclosure sentence by Claude Opus 5.5 (this lane) |
| kind judgement | Claude Opus 5.5 (K1a-sub, 12 Dec, opened the PR as [bug:low]); Claude Opus 5.5 (this lane, DECISION.md: kept, no attacker and no isolation boundary) |
<!-- /models: nil0x42/qubes-screenshooter#4 -->
