# qubes-gui-agent-linux#280: dummyqbs shares grant pages only for window pixmaps

With this change the qube's Xorg used about a third less CPU time on Fedora 44 and about half on Debian 13 for the same GTK3 repaint load. Every window type still shows normally in dom0.

The pull request is https://github.com/QubesOS/qubes-gui-agent-linux/pull/280. Tested commit: `fc714cd90bc70d0c169c7b30ac539ea0701b7ce2`, tree `b69eff53fb9752158ed0819590fcd364be78fa32`. The base is `main` at `2ff799ab85421dcbb34a2983c8c4e23dd611fc28`.

| Template | Build | Qube Xorg CPU ticks in 20 s (frames drawn) |
|---|---|---|
| Fedora 44 | base `2ff799a` | 63 (602), 63 (602), 41 (603) |
| Fedora 44 | this PR | 38 (602), 38 (602), 30 (602) |
| Debian 13 | base `2ff799a` | 66 (602), 42 (602) |
| Debian 13 | this PR | 26 (603) |

The arms ran in this order: Fedora base, PR, base, PR, base, PR, then Debian base, PR, base. A tick is 10 ms of user and system time of the qube's Xorg process. KSM was off in dom0 during these CPU timing measurements.

## What each arm checked

- The installed packages and the hash of the driver file, so the log shows which driver ran.
- A GTK3 window that repaints a 480x320 area every 33 ms. The program counts its own repaints and reads the Xorg CPU time over the same 20 s.
- The GTK window is resized to 640x400, hidden and shown again. Its size is read in dom0 after each step.
- Two full-screen dom0 screenshots 2 s apart show that the repainting window keeps changing. Between 68% and 78% of its pixels changed in every arm.
- Five window types in dom0: an xterm, the GTK window, a window with an RGBA visual, a tray icon and an override-redirect GTK popup.
- The qube's current Xorg log, searched for the driver messages "can't dump window" and "Failed to allocate". The check only counts a log that is newer than the arm's start and shows the driver loading. Every arm found 0 lines.

## Setup

- Bare-metal Qubes OS 4.3.2 with dom0 `qubes-gui-daemon` 4.3.20, Xen 4.19.6 and kernel 6.18.64.
- One throwaway qube without network per template, on `fedora-44-xfce` with Xorg 21.1.26 and on `debian-13-xfce` with Xorg 21.1.16. Both were removed after the run, and their lab names appear in the log.
- Fedora 44 RPMs were built from the spec file with `rpmbuild` in a Fedora 44 container. The base RPMs are the ones built from the same base commit for the earlier proof of this PR.
- Debian 13 packages were built with `dpkg-buildpackage` in a trixie container, against `qubes-gui-common` from its main branch. Both builds compile the agent with the repository's `-Werror`.
- Each arm installs the packages into the qube's non-persistent root. Then it restarts the GUI agent in the qube and the GUI daemon for the qube in dom0.

## Known limits

- The Debian packages were unpacked but left unconfigured by `dpkg`. The build container had a newer `libxengnttab1` than the template, 4.20.4 against 4.20.3. The files were in place, and Xorg loaded the built driver in every arm, as the different driver hashes show.
- Only one load was measured, the GTK3 repaint. Not tested: openQA, Qubes 4.4, glamor in the qube, the Wayland agent and other templates.
- The screenshots show a qrexec confirmation dialog from another test. It was already open on the shared dom0 screen and is the same in every arm.

## Stub check, not part of the PR

The earlier head `595931b` of this PR carried a stub-based unit test of the pixmap hooks. The rework doesn't ship it, because the repository has no unit tests and its CI doesn't run them. Run against the driver as supporting evidence, it exits 2 on the base, where glyph, shared, client and scratch pixmaps get grant pages. It exits 0 on this PR and 2 again with this PR reverted. The script is `stubcheck.sh` and its output is `stubcheck.log`.

## Files

- `e2e-run.log` is the complete run with all nine arms.
- The PNG files are the full dom0 screen in each arm, two per arm taken 2 s apart.
- The shell and Python scripts are the test itself, started by `run.sh`.

Models used: first patch of 8 Dec not recorded (that session's transcript is missing, so the code was rewritten); rework of the patch and commit message, test scripts, test runs and this page by Claude Opus 5.5 (anthropic/claude-opus-5-5); plan, patch and final-tree reviews by GPT 6.3 Astra (openai/gpt-6.3-astra); PR description by Claude Opus 5.5, cut by GPT 6.3 Astra.

Written with AI assistance: AI agents rewrote the patch, ran every test and wrote this page, and nothing was checked by hand.

<!-- models: QubesOS/qubes-gui-agent-linux#280 -->
## Models used for each step of QubesOS/qubes-gui-agent-linux#280

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| code | anthropic/claude-opus-5-5 (lane RESUBMIT-V3-gui-agent-linux; code rewritten, nothing reused from 595931b) |
| text | anthropic/claude-opus-5-5 via prose_writer.py (WRITER-OUT model=claude-opus-5-5); cut by openai/gpt-6.3-astra; disclosure sentence by the lane |
| review | openai/gpt-6.3-astra: plan round 1, patch round 2, shape round 3 (ship, tree b69eff53), openai/gpt-6.3-astra: prose cut and reader round 1 (clean), openai/gpt-6.3-astra: hold-fix plan round 1 (clean, commit-message rewrap only) |
| commit message rewrap | anthropic/claude-opus-5-5 (lane RESUBMIT-V3-gui-agent-linux, hold fix 16 Dec) |
<!-- /models: QubesOS/qubes-gui-agent-linux#280 -->
