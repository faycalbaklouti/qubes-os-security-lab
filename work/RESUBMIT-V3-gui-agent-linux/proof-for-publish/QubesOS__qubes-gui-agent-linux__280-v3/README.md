# qubes-gui-agent-linux#280: dummyqbs shares grant pages only for window pixmaps

PR: https://github.com/QubesOS/qubes-gui-agent-linux/pull/280, commit `fc714cd90bc70d0c169c7b30ac539ea0701b7ce2` (tree `b69eff53fb9752158ed0819590fcd364be78fa32`), base `main` `2ff799ab85421dcbb34a2983c8c4e23dd611fc28`.

With this change the qube's Xorg used about a third less CPU time on Fedora 44 and about half on Debian 13 for the same GTK3 repaint load. Every window type still shows normally in dom0.

| Template | Build | Qube Xorg CPU ticks in 20 s (frames drawn) |
|---|---|---|
| Fedora 44 | base `2ff799a` | 63 (602), 63 (602), 41 (603) |
| Fedora 44 | this PR | 38 (602), 38 (602), 30 (602) |
| Debian 13 | base `2ff799a` | 66 (602), 42 (602) |
| Debian 13 | this PR | 26 (603) |

Arms ran in this order: Fedora base, PR, base, PR, base, PR; then Debian base, PR, base. A tick is 10 ms of `utime+stime` of the qube's Xorg process.

## What each arm checked

- Installed packages and the sha256 of `dummyqbs_drv.so`, so the log shows which driver ran.
- A GTK3 window repainting a 480x320 area every 33 ms. The program counts its own repaints and reads the qube Xorg's CPU ticks over the same 20 s.
- The GTK window resized to 640x400, hidden and shown again, with its size read in dom0 after each step.
- Two full-screen dom0 screenshots 2 s apart, to check that the repainting window keeps changing on screen (68-78% of its pixels changed in every arm).
- Five window types in dom0: an xterm, the GTK window, an RGBA-visual GTK window, a tray icon and an override-redirect GTK popup.
- The qube's current Xorg log, checked for the driver messages "can't dump window" and "Failed to allocate". The check counts only a log newer than the arm's start that shows `dummyqbs` loading. Every arm found 0 lines.

## Setup

- Bare-metal Qubes OS 4.3.2, dom0 `qubes-gui-daemon-4.3.20-1.fc41`, Xen 4.19.6, kernel 6.18.64. KSM was off in dom0 (`/sys/kernel/mm/ksm/run` 0).
- Throwaway AppVMs `e2e-rv3ga-fedora` (on `fedora-44-xfce`, Xorg 21.1.26) and `e2e-rv3ga-debian` (on `debian-13-xfce`, xserver-xorg-core 21.1.16), no network. Both were removed after the run.
- Fedora 44 RPMs built from `rpm_spec/gui-agent.spec.in` with `rpmbuild` in a Fedora 44 container (the base RPMs are the ones built from the same `2ff799a` for the earlier proof of this PR). Debian 13 packages built with `dpkg-buildpackage` in a trixie container, against `qubes-gui-common` built from its `main`. Both builds run `make appvm` with the repository's `-Werror`.
- Packages are installed into the qube's non-persistent root for each arm. Then `qubes-gui-agent` and dom0's `qubes-guid` for the qube are restarted.

## Known limits

- The Debian packages were unpacked but left unconfigured by `dpkg`. The build container had a newer `libxengnttab1` (4.20.4) than the template (4.20.3), and `xserver-xorg-qubes-common` was taken from the template. The files were in place, and Xorg loaded the built driver in every arm (the driver hash differs between base and PR).
- One load only (GTK3 repaint). Not tested: openQA, Qubes 4.4, glamor (GPU) in the qube, the Wayland agent, other templates.
- The screenshots show a qrexec confirmation dialog from another test that was already open on the shared dom0 screen. It is the same in every arm.

## Stub check (not part of the PR)

The old head `595931b` of this PR carried a stub-based unit test of the pixmap hooks. It is not shipped with the rework, because the repository has no unit tests and its CI doesn't run them. Run against the driver as supporting evidence (`stubcheck.sh`), it exits 2 on the base (glyph, shared, client and scratch pixmaps get grant pages), 0 on this PR, and 2 with this PR reverted (`stubcheck.log`).

## Files

- `e2e-run.log`: the complete run, all nine arms.
- `fedora-<n>-<build>-a.png`, `-b.png` and `debian-...`: the full dom0 screen in each arm, 2 s apart.
- `t280v3.sh`, `inst.sh`, `gtkload.py`, `diffshot.py`, `orwins.py`, `run.sh`: the test scripts.
- `stubcheck.sh`, `stubcheck.log`: the stub check.

## Models used for each step

| Step | Model |
|---|---|
| Finding and first patch (old head `595931b`, 8 Dec) | not recorded (the session transcript is missing), so the code was rewritten |
| Rework of the patch, commit message, test scripts, test runs, this page | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| Plan and patch critique (council rounds 1-2), shape review (round 3) | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| PR description | Claude Opus 5.5 through `prose_writer.py`; cut round by GPT 6.3 Astra |
