# qubes-gui-daemon#190, first commit: a large pasted image no longer stopped the target qube's GUI daemon

Pasting a large image into a qube made that qube's windows disappear on the merge base, because its GUI daemon in dom0 exited. The qube's GUI then had to be restarted. With the first commit of this pull request, the target qube received a 2560x1600 image and showed it in its window. The test compared the size of the pasted image, not its bytes. The image had 16,384,000 bytes of RGBA, under the default `max_clipboard_image_size` of 32 MiB. Both builds ran as dom0 RPMs on bare-metal Qubes OS 4.3.2. The raw output is in [`t190.log`](t190.log).

Pull request: [QubesOS/qubes-gui-daemon#190](https://github.com/QubesOS/qubes-gui-daemon/pull/190), open on 18 December 2026. This page covers its first commit, head `f14872854767c358e0fd8c4f3e67f612cc1d06ae` (tested unchanged, merge base `9d1dc964`). A revision on 16 December replaced that commit, and the head is now `a3b86af8`. The revision has its own record: [QubesOS__qubes-gui-daemon__190-revision](../QubesOS__qubes-gui-daemon__190-revision/README.md).

## Result

Ctrl+Shift+C copied the image in the source qube, and Ctrl+Shift+V pasted it into the target qube.

| | merge base `9d1dc96` RPM | PR `f1487285` RPM |
|---|---|---|
| dom0 clipboard after the copy | image stored | same |
| `qubes-guid` of the target qube after the paste | exited (`alive: NO`), the target window is gone | running |
| what the target qube's clipboard holds | nothing (`TEXT None`) | a 2560x1600 image, shown in its window |

After the copy, the dom0 clipboard held `.image` with 16,384,000 bytes, and its metadata said `"successful":1`. With the PR, the clipboard of the target qube held `IMAGE 2560x1600`.

The paste on the merge base, from [`trace-1-before.txt`](trace-1-before.txt):

```text
   after Ctrl+Shift+V in e2e-l2-cb: guid of e2e-l2-cb (pid 1146209) alive: NO
```

The same paste with the PR, from [`trace-2-after.txt`](trace-2-after.txt):

```text
   after Ctrl+Shift+V in e2e-l2-cb: guid of e2e-l2-cb (pid 1147175) alive: yes
   e2e-l2-cb clipboard log:
     DST clipboard now: TEXT None targets=
     DST clipboard now: IMAGE 2560x1600 targets=image/png
```

Merge base after the paste: only the source window remains on the right.

![Merge base: the target qube's window is gone after the paste](190-gdmb9d1-2560x1600.png)

The PR after the paste: the target window below the source window shows the 2560x1600 image.

![With the PR: the target qube shows the pasted image](190-gd190-2560x1600.png)

The windows on the left belong to other tests on the same machine.

Regression with the PR build: a 400x300 image and a short text both paste normally ([`190-gd190-regress-400x300.png`](190-gd190-regress-400x300.png), [`190-gd190-regress-text.png`](190-gd190-regress-text.png), [`trace-3-regression.txt`](trace-3-regression.txt)).

## How the test was run

- dom0: `qubes-gui-daemon` RPMs from `rpm_spec/gui-daemon.spec.in`, built in a Fedora 41 container with the Qubes R4.3 repositories ([`rpmb.sh`](rpmb.sh)). The merge base became `4.4.0-1.gdmb9d1` and the PR head `4.4.0-1.gd190`. Both were installed over the stock 4.3.20 set and restored afterwards: official RPMs reinstalled, header SHA-256 match, `rpm -V` clean. Image clipboard needs protocol 1.9, which 4.3.20 doesn't have, so this comparison is between the two `main`-based builds.
- The source and target qubes are AppVMs on a fedora-44-xfce clone, with `qubes-gui-agent` 4.4.2 built from `main` `2ff799ab` (image clipboard support) and no network. Both qubes restarted before each build because the merge-base crash required restarting the target agent.
- [`l2e_clip.py`](l2e_clip.py) (GTK3) owns the clipboard of the source qube with a generated gradient image, and in the target qube shows what its clipboard holds. Keys were sent with `xdotool key` (XTEST) to the focused qube window.

## Environment

- Bare-metal Qubes OS 4.3.2, Xen `4.19.6-7`, dom0 kernel `6.18.64-1.qubes.fc41`, `xorg-x11-server-Xorg-21.1.23-3.fc41`.
- KSM is off in this dom0, and no result here is a timing or memory figure.
- Package freshness against `current` + `security-testing` was not checked.

## Not covered

- Images between 16 MB and the 64 MiB maximum.
- A slow target qube that stops reading the vchan (the PR's geometric growth path).
- The error message of the merge-base `qubes-guid`. Its log file is overwritten when the qube's GUI daemon restarts, so it was not captured.

## Files

- [`t190.log`](t190.log): the whole run (xdotool usage noise removed).
- The four full-screen screenshots named above.
- [`t190.sh`](t190.sh), [`l2e_clip.py`](l2e_clip.py) and [`rpmb.sh`](rpmb.sh): the test scripts and the RPM build.
- [`trace-1-before.txt`](trace-1-before.txt), [`trace-2-after.txt`](trace-2-after.txt), [`trace-3-regression.txt`](trace-3-regression.txt), [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces as files and in folded blocks, and the summary written for the pull request.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
