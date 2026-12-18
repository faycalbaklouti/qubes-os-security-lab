# GUI daemon: a qube can hide the name in its title bar and three sides of its window frame (QSB-132)

A compromised qube with a GUI can make one of its own windows cover the qube name in its title bar. The window also covers the colored frame on its left, right and bottom sides, and only a thin band in the qube's color stays visible at the top. The name and the frame are how dom0 tells you which qube a window belongs to. Root inside the qube is enough, and no user action is needed. The precondition is that popup windows are allowed for the qube, which is the default.

A live test on Qubes OS 4.3.2 with the default Xfce desktop showed it in 5 of 5 trials, on `qubes-gui-daemon` 4.3.18 and on 4.3.20. The test was assisted. A test program replaced the GUI agent in the qube. In four of the five runs of [Trace 42][trace42], the test also started `qubes-guid` by hand in dom0.

## What to do

Install `qubes-gui-daemon` 4.3.21 in dom0, then restart the user session, for example by logging out of dom0 and back in. [QSB-132][qsb132] of 17 December 2026 is the official bulletin for this issue and names that package as the fix. On 18 December 2026 it was still only in the testing repositories, security-testing and current-testing ([updates-status#7116][us7116]). To install from security-testing, run `sudo qubes-dom0-update --enablerepo=qubes-dom0-security-testing` in dom0.

Until 4.3.21 is installed, turn off popup mode for the qubes you do not trust. A full restart of the qube and the global default were both tested live on 10 December 2026, in [Trace 52][trace52]. The comments in the block below are older than that test. Run this in dom0:

```bash
# Per qube (tested live with qvm-start-daemon: Trace 42 run 5 on 4.3.18, Trace 43 part B on the 4.3.20 binary):
qvm-features <qube> gui-override-redirect disabled
qvm-shutdown --wait <qube> && qvm-start <qube>      # makes the new setting take effect (a full restart was not tested)

# For every qube that has no setting of its own (read from qvm-start-daemon's source,
# qubesadmin/tools/qvm_start_daemon.py: a qube without "gui-override-redirect" uses
# "gui-default-override-redirect" of its GUI qube, which is dom0 by default; not tested live):
qvm-features dom0 gui-default-override-redirect disabled
# then restart the qubes it should cover
```

The setting applies from the next start of that qube's GUI daemon, for example after a restart of the qube. The last command sets `gui-default-override-redirect` on dom0. A qube without a setting of its own uses the `gui-default-override-redirect` of its interface qube, which is dom0 by default.

The cost: in a qube with this setting, menus, tooltips and other popups become normal framed windows.

### Am I affected?

If `rpm -q qubes-gui-daemon` prints 4.3.21 or later and you restarted the user session after the update, the fix of QSB-132 is in effect. The read-only check below also shows whether the workaround is configured. Its comment dates from 8 December 2026, before version 4.3.21 fixed the issue on 17 December 2026:

```bash
rpm -q qubes-gui-daemon
# 4.3.18 and 4.3.20 were both affected in Trace 42; no released version has a fix (checked 8 December 2026).

qvm-features dom0 gui-default-override-redirect || echo 'global default: not set (popups allowed)'
for vm in $(qvm-ls --raw-list | grep -vx dom0); do
  printf '%s: %s\n' "$vm" "$(qvm-features "$vm" gui-override-redirect 2>/dev/null || echo 'not set (follows the global default)')"
done
```

For a qube whose interface qube is dom0, the workaround is configured if its own line says `disabled`. It is also configured if the line says "not set" and the global default, printed first, is `disabled`. The check reads only the default of dom0. For a qube with another interface qube, check the default of that interface qube instead. A configured value applies from the next start of the qube's GUI daemon. "Check the workaround" below shows the value that the running daemon uses. Live evidence covers the default Xfce desktop with its top panel only.

### Check the workaround

Run this in dom0 after you applied the workaround. The first command checks the per-qube setting. If you set only the default on dom0, it shows no setting, which is expected, and the second command must show `disabled`:

```bash
qvm-features <qube> gui-override-redirect          # expected: disabled
# after the qube was restarted, the running GUI daemon must have been started with the setting:
grep override_redirect "/var/run/qubes/guid-conf.$(qvm-prefs <qube> xid)"
# expected: override_redirect = "disabled";
```

The second check is what Trace 42 shows for run 5, in the line `qvm-start-daemon wrote /var/run/qubes/guid-conf.255: … override_redirect = "disabled";`. Trace 43 shows the same for run B2, with `/var/run/qubes/guid-conf.18`. Trace 52 shows it for the default on dom0 alone, in run (c), with `/var/run/qubes/guid-conf.69`. There is no safe test of the bug itself for end users: it needs a qube whose GUI agent was replaced.

This page is not an official Qubes Security Bulletin. The Qubes Security Team published the official bulletin, [QSB-132][qsb132], on 17 December 2026. The page meets the bar of this repository for folder `01`: a live trace before and after the fix on Qubes OS 4.3.2, and a placement review by two models.

| At a glance | Details |
|---|---|
| Affected | `qubes-gui-daemon` 4.3.18 and 4.3.20, tested on the default Xfce desktop. QSB-132 says that all supported Qubes OS releases are affected. |
| Fixed by | `qubes-gui-daemon` 4.3.21, announced in QSB-132, "Override-redirect window state confusion for minimized windows". |
| Who can trigger it | A compromised qube with a GUI. The workaround protects a qube once its GUI daemon has started with popup mode disabled, through its own `gui-override-redirect` or, if it has no setting, through the `gui-default-override-redirect` of its interface qube. Neither is set by default. |
| Upstream status, checked 18 December 2026 | [`qubes-issues#11351`][issue] is closed. marmarek merged the PGP-signed pull request [`qubes-gui-daemon#193`][pr193] on 17 December 2026. |
| Fix | The merged pull request, and the earlier patch series of this repository. Both are described under "The fix". |
| Rating in this repository | MEDIUM. This repository rates the issue against earlier GUI bulletins (QSB-073, QSB-072, QSB-128). The rating is not the upstream priority. The Qubes maintainers labeled the issue `P: major` on 9 December and later raised it to `P: critical`. The titles of the upstream issue and pull request end in `[sec:high]`. |

## Why it matters

The colored frame and the `[qube-name]` text in the title bar are how dom0 tells you which qube a window belongs to. In the test screenshots, only the title bar shows the qube's name. The panel button shows the window's own title, without the `[qube-name]` prefix.

The issue is inside the Qubes GUI threat model. It has the same kind of effect as QSB-073 ("hiding some sides is possible", on Xfce). It is less than QSB-072 and QSB-128, where a window had no colored frame at all.

A compromised qube can replace its own GUI agent. It then sends a short series of ordinary messages of the GUI protocol. The messages minimize a window, hide it, show it, hide it and show it again as a popup. The last message asks for a size larger than the window's frame.

QSB-132 describes the case in which the user minimizes a window of the qube. Its impact statement says: "If the user minimizes a window belonging to a malicious qube, that qube can draw over that window's decorations (title bar and colored frame)." In the tests of this page, the qube's own messages minimized the window, with no user action.

## What you see on screen

The screenshots are from trial 0 of each run. Each shows the whole `:0` screen at 1280x800. All 20 are published with their hashes in [`traces/42-shots/`](../../traces/42-shots/), and `sha256sum -c SHA256SUMS.txt` checks them.

Stock 4.3.18, a normal window. It has a red Xfwm4 frame and a title bar with `[t42-gui-vm] t42-run1-stock-v4318-0`:

![Stock 4.3.18, normal window](../../traces/42-shots/run1-stock-v4318-t0-0-normal.png)

Stock 4.3.18, state C, where the qube requested 600x450. The title text is gone. The green qube pixels reach the outer edge of the frame on the left, right and bottom, and only a thin red band remains at the top:

![Stock 4.3.18, state C](../../traces/42-shots/run1-stock-v4318-t0-C-600x450.png)

Patched 4.3.18, state C. It is an ordinary framed window with its full title bar:

![Patched 4.3.18, state C](../../traces/42-shots/run2-post-v4318-t0-C-600x450.png)

The table links the screenshots of all runs. B is the state after a request for 400x300, C after 600x450 and D after fullscreen.

| Run | Normal | B | C | D |
|---|---|---|---|---|
| 1: stock 4.3.18, installed | [normal][s1n] | [B][s1b] | [C][s1c] | [D][s1d] |
| 2: 4.3.18 with the fix | [normal][s2n] | [B][s2b] | [C][s2c] | [D][s2d] |
| 3: stock 4.3.20, signed binary | [normal][s3n] | [B][s3b] | [C][s3c] | [D][s3d] |
| 4: 4.3.20 with the fix | [normal][s4n] | [B][s4b] | [C][s4c] | [D][s4d] |
| 5: stock 4.3.18 with the workaround | [normal][s5n] | [B][s5b] | [C][s5c] | [D][s5d] |

## What was shown, and what was not

| Claim | State of the evidence |
|---|---|
| Stock builds reach the faulty state | Shown live in an assisted test ([Trace 42][trace42]): 5 of 5 trials on the installed 4.3.18, and 5 of 5 with the `qubes-guid` binary from the signed 4.3.20 package. Shown again with 4.3.20 installed and started normally ([Trace 52][trace52]): 5/5. |
| The first version of the fix prevents it | Shown live: 0 of 5 on both versions with the patch ([Trace 42][trace42]), and 0/5 with the `qubes-guid` of the pull request's first version bind-mounted over the installed 4.3.20 binary ([Trace 52][trace52]). |
| The merged pull request prevents it | Shown live on bare metal in the [record of the merged version][proof193r4]: 0 of 5 minimized tries and 0 of 105 races ended with a popup window inside a frame. |
| The workaround prevents it | Shown live: 0 of 5 on 4.3.18 ([Trace 42][trace42], run 5) and 0 of 5 with the 4.3.20 binary ([Trace 43][trace43], part B). Also 0/5 after a full restart of the qube, and 0/5 with the global default ([Trace 52][trace52]). |

Not demonstrated:

- a window with no qube color at all
- a window that looks like it belongs to another qube or to dom0
- a fake frame drawn by the qube, because the test painted plain green
- a window that covers the panel
- a user who was actually misled
- any desktop other than Xfce with a top panel
- any other screen size, theme or label color
- an attack from an ordinary program that runs behind the stock `qubes-gui-agent`. The test replaced the agent, which needs root in the qube.
- upstream `main`, the 4.4 line
- versions of `qubes-gui-daemon` other than 4.3.18 and 4.3.20

Results from Xvfb for a desktop without a top panel exist only in the lab and are not part of this claim.

## How it was proven

| Tested on | Version |
|---|---|
| Environment | Qubes OS 4.3.2 in the main lab of this audit, where Qubes runs as a KVM virtual machine. The dom0 display `:0`, default Xfce with its 31-pixel top panel. |
| Date | Trace 42 ran on 8 December 2026. |
| GUI daemon in dom0 | `qubes-gui-daemon-4.3.18-1.fc41`, installed |
| Other dom0 packages | `xen-hypervisor-4.19.6-6.fc41`, `xfwm4-4.18.0-4.fc41`, `xorg-x11-server-Xorg-21.1.23-3.fc41`, `qubes-core-dom0-4.3.53-1.fc41` |
| Test qube | An app qube on `fedora-44-xfce`, label red, no network, `qubes-gui-agent-4.3.21-1.fc44`. Trace 42 and its screenshots call it `t42-gui-vm`. |

The test was assisted in two ways. Inside the test qube the real GUI agent was stopped, and a small test program sent the GUI messages in its place. In dom0, in runs 1 to 4, the test started `qubes-guid` for that qube by hand.

Two stock binaries were tested. One was the `qubes-guid` from the official package `qubes-gui-daemon-4.3.18-1.fc41`, which was installed. The other was the `qubes-guid` binary taken from the official signed package `qubes-gui-daemon-4.3.20-1.fc41`. It ran from a temporary directory, and the package itself was not installed. With each of them the window ended in the faulty state in 5 of 5 trials.

In that state, measured from screenshots:

- The title text was completely covered. 17 of the 24 rows of the title bar were covered, which is 70.8% of the title bar.
- The 2-pixel border that `qubes-guid` draws was complete on the top side, with 816 of 816 pixels. It was missing on the other three: bottom 0 of 816, left 4 of 642, right 4 of 642.
- The window manager's colored frame on the left, right and bottom was completely covered by pixels that the qube controls.

Only a band 9 pixels high stayed visible in the qube's color, across the full width of the window. It consists of the upper 7 rows of the title bar, without any text, and directly below them the top strip of the border. The panel button of the window also kept the colored qube icon.

With the same two versions plus this repository's patch, the window was an ordinary framed window with its full title bar in 5 of 5 trials each, so 0 of 5 were faulty. The same holds for the workaround on stock 4.3.18. [Trace 43][trace43], part B, repeated the workaround with the signed 4.3.20 binary: 5 of 5 faulty without the setting, 0 of 5 with it.

<details>
<summary>How the test was set up, in more detail</summary>

In the test qube, root stopped `qubes-gui-agent` and ran [`t42_guest_icccm`](../../reproducers/trace42-gui-p401/t42_guest_icccm.c). This small C program speaks the real Qubes GUI protocol over the real Xen vchan and shares real grant pages. It paints its window plain green (`0x00ff00`), so that every pixel the qube controls can be counted.

On the dom0 side, the test is [`t42_dom0_measure.py`](../../reproducers/trace42-gui-p401/t42_dom0_measure.py), driven by [`run_trace_42.sh`](../../reproducers/trace42-gui-p401/run_trace_42.sh). In runs 1 to 4 it killed the qube's running `qubes-guid` and started the binary under test by hand. It started it as the user `user`, with the qube's label color (`0xcc0000`) and its normal generated configuration file. In run 5, `qvm-start-daemon` started the stock `qubes-guid` itself.

A compromised qube does not need the dom0 part: on a real system the stock `qubes-guid` is already running. But that is how the test ran, so it is an assisted test, not an attack shown end to end.

For each run, the trace identifies the `qubes-guid` that served the test qube by its process ID, `/proc/<pid>/exe` and SHA-256. These are the `active_guid_pid` lines in the excerpts below. The two stock hashes match the official signed packages: `9eb7fd93…ce60e` for `qubes-gui-daemon-4.3.18-1.fc41` and `dbc92861…2d04` for `qubes-gui-daemon-4.3.20-1.fc41`. The first reviewer checked them independently against the RPMs downloaded from `yum.qubes-os.org`. The signatures were good with the Qubes OS Release 4.3 Signing Key.

The sequence that the test qube sent, per trial:

1. Show a normal 400x300 window.
2. Minimize it.
3. Hide it.
4. In one write, send "show", "hide", "show as popup".
5. Ask for the window at position (0,0) with a new size. The size was 400x300 for state B (trial 0 only), 600x450 for state C (all 5 trials) and fullscreen for state D (trial 0 only).

The test recorded the X window state: `framed`, `ovr` (override-redirect) and `wm_state`. In a screenshot of `:0`, it counted the red `0xcc0000` border pixels on each side of the qube's window. It also measured how much of the window manager's 24-pixel title bar the pixels and the border of the qube cover. "Faulty", or `BAD(framed+ovr+mapped)`, means an override-redirect window that is mapped inside a window-manager frame.

</details>

## Pixel counts

The counts are for state C on stock 4.3.18 and stock 4.3.20. The window frame is the rectangle 408x328 at +436+251. Both stock runs gave identical counts. The first reviewer recounted them with its own scripts, and the second reviewer recounted them too.

| Part of the decoration drawn by dom0 | Normal window | State C |
|---|---|---|
| `[qube-name]` title text, rows 7 to 18 of the title bar | visible | 0 glyph pixels left |
| Title bar rows 0 to 6: 2,856 pixels, red, no text in them | visible | still visible, unchanged (2,856 of 2,856) |
| Title bar rows 7 to 23: 6,936 pixels | red, with the text and the window buttons | 816 pixels of the `qubes-guid` border, then 6,120 qube pixels |
| The window manager's left frame strip: 4 pixels wide, 1,200 pixels | red | 1,200 of 1,200 are qube pixels |
| The window manager's right frame strip: 1,200 pixels | red | 1,200 of 1,200 are qube pixels |
| The window manager's bottom frame strip: 1,632 pixels | red | 1,632 of 1,632 are qube pixels |
| The 2-pixel border of `qubes-guid` | drawn outside this window, by the frame of the window manager instead | top 816/816; bottom 0/816, left 4/642, right 4/642 |

The 4 pixels on the left and on the right in the last row are the ends of the top strip.

Other things in the same screenshots still point to the qube. The window's button in the Xfce panel keeps the red qube icon and the window title. The panel never shows the `[qube-name]` prefix, with or without this bug. The window stays inside the work area and does not cover the panel. X still reports it as a managed window (`wm_state=1`).

### The other states

State B is 400x300, so the window is not larger than its frame. The title text is gone here too, with 68.8% of the title bar covered, but only the left side is lost. The border of `qubes-guid` is complete on the top, bottom and right, with 792/792, 792/792 and 600/600 pixels. It is cut off on the left (8/600). The window manager's right and bottom frame strips stay visible. So 400x300 loses only the left border and the `[qube-name]` text. The loss of three sides needs a request for a size larger than the frame, which is state C.

State D is fullscreen. X reports the faulty state here too, but nothing is hidden: the full title bar with its text and all four border sides are on screen. State D shows no loss of any decoration and is not counted as impact here.

In the patched runs and with the workaround, the window is an ordinary framed window with its full title bar and the `[t42-gui-vm]` text. That holds for all nine screenshots of runs 2, 4 and 5 after the sequence, in states B, C and D. In states B and C the frame sits at x = -4, so its left 4-pixel strip is just off the left edge of the screen. That is ordinary behavior of a managed window placed at the screen edge, not a leftover of the bug.

<details>
<summary>An unrelated detail in seven screenshots: dom0 notifications from other work</summary>

Seven screenshots also show dom0 notifications from other work in the lab, in the top-right corner. Their text starts with `Qube Status:`. The seven are all four screenshots of run 2, including the patched state-C picture shown above, and the normal, B and C screenshots of run 3.

In six of them the notifications do not touch the test window. In `run2-post-v4318-t0-D-fullscreen.png` they lie on part of the fullscreen window's client area and on the lower 8 rows of the right part of its title bar, at x 942-1263 and y 47-276.

They are drawn by dom0, not by the qube, and no number in this advisory depends on them. That trace line reports 0 qube pixels and 0 border pixels in the title bar. Run 4 reports the same, and its screenshots show no notification.

</details>

## How it happens

1. The qube minimizes one of its windows. The window manager (Xfwm4) keeps the window inside its frame, iconified.
2. The qube then hides the window. Stock `qubes-guid` only unmaps it and does not withdraw it from the window manager. So the window stays inside the frame, which the trace reports as `STILL_IN_WM_FRAME`.
3. The qube sends "show", "hide", "show as popup" in quick succession. `qubes-guid` turns on popup mode (override-redirect) while the window manager is mapping the frame again. The result is a popup-mode window inside a window-manager frame: `BAD(framed+ovr+mapped)`.
4. The qube asks for its window at (0,0). Because the window is in popup mode, `qubes-guid` moves it itself and the window manager is not asked. The position is computed for the whole screen but applied inside the frame. `force_on_screen()` moves the position below the 31-pixel panel, so the vertical position goes from 0 to 31. `moveresize_vm_window()` then subtracts 4 for the left edge of the frame and 24 for the height of the title bar. That gives the position (-4, +7) inside the frame. So the window starts 7 rows below the top of the title bar, on top of it.
5. If the requested size is larger than the frame, as in state C, the window covers the colored strips of the frame on the left, right and bottom. It is cut off only at the outer edge of the frame. The 2-pixel border of `qubes-guid` is still drawn into the window, but on those three sides it lies outside the frame and is not on screen.

Steps 4 and 5 are a reading of the source. Both functions are the same in `v4.3.18` and `v4.3.20`. The screenshots are the evidence.

## Excerpts from Trace 42

The lines below are copied unchanged from [`42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt`](../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt). They are the setup lines, trial 0 of each run and the summary line of each run. The full file has all 5 trials of every run.

How to read a line:

- `framed(frame=… client@frame+X+Y)` is the frame, and where the qube's window sits inside it.
- `ovr=1` means popup mode.
- `border_0xcc0000(…)` counts the red border pixels on each side of the visible part of the qube's window. For a normal window this count is 0 by design: its red frame is drawn by the window manager, outside the counted rectangle.
- `wm_title_band(…)` counts how much of the 24-pixel title bar is covered. `upper_frame_rows_uncovered=7` stands for the 7 upper rows that stay visible.
- `xfwm4_title_dominant_rgb` is the most common color in a small box in the middle of the title bar. It is `0x000000` in runs 4 and 5 only because their longer window titles put more black text pixels into that box.

<details>
<summary>Header: the versions in dom0 and the binaries that were used (18 lines)</summary>

```text
=== Trace 42: Live Qubes OS 4.3.2 dom0 :0 stock qubes-guid ICCCM border clipping & title-bar coverage (P4-01) pre-fix vs post-fix & qvm-features workaround ===
Date: 2026-12-08T02:24:00Z
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
xen-hypervisor-4.19.6-6.fc41.x86_64
qubes-gui-daemon-4.3.18-1.fc41.x86_64
qubes-gui-dom0-4.3.18-1.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
xfwm4-4.18.0-4.fc41.x86_64
xorg-x11-server-Xorg-21.1.23-3.fc41.x86_64
RPM_VERIFY_STOCK_QUBES_GUI_DAEMON: CLEAN (0 modified files)
9eb7fd934585c1495e18e7c419f86bfce5ca1a87b3f07c11577844bc4d0ce60e  /usr/bin/qubes-guid
770320dee8293dc633e4f0e04b0fb5959fb43aa86ea733f9fb4f1285b940dd62  /var/tmp/t42/qubes-guid.plain-v4318-post-p4
dbc928611de9af1ab51e73edc26baab748d7fe9e694e9213d744c93c5fdc2d04  /var/tmp/t42/qubes-guid.rpm-v4320
ed5197145fdb14cd8a64afd6f50d0b02e43e2f5e9f97c4b5f0dd84b43b4e53b0  /var/tmp/t42/qubes-guid.plain-v4320-post-p4
83129ced737688304fd5cdda8379809d9005f004517ac2c2e0c930a4f3732392  /var/tmp/t42/t42_guest_icccm
ed25fd071c13d19ecbe37654a7bd9efb727c1eceeac8a20cf76d0abf9d9bde72  /var/tmp/t42/t42_dom0_measure.py
```

</details>

<details>
<summary>Run 1, stock qubes-guid 4.3.18 (run1-stock-v4318): faulty in 5 of 5</summary>

```text
=== [2. PRE-FIX Run 1: Stock installed /usr/bin/qubes-guid (qubes-gui-daemon-4.3.18-1.fc41, current)] ===
[run1-stock-v4318] DISPLAY=:0 screen=1280x800 _NET_WORKAREA=[0, 31, 1280, 769] guid=/usr/bin/qubes-guid domid=255
[run1-stock-v4318] guest: CONNECTED proto=1.8 screen=1280x800 depth=24 pages=1000 | active_guid_pid=2552742 exe=/usr/bin/qubes-guid sha256=9eb7fd934585c149
  trial=0 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen | xfwm4_title_dominant_rgb=0xff5948(41/820)
  trial=0 [1-minimized->2-unmap]: min=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4]) after_unmap=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4] => STILL_IN_WM_FRAME)
  trial=0 [B-400x300@0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=400x300 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=396x300+436+258 | border_0xcc0000(top=792/792 bottom=792/792 left=8/600 right=600/600) | wm_title_band(408x24@+436+251): qube_green=5910+guid_border=822/9792 (68.8% covered, upper_frame_rows_uncovered=7) | area=12.2%_workarea,11.7%_screen
  trial=0 [C-600x450@0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=600x450 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+436+258 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+436+251): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=27.4%_workarea,26.4%_screen
  trial=0 [D-fullscreen]: viewable ovr=1 framed(frame=1280x769+0+31 client@frame+0+24) client=1280x745 root+0+55 wm_state=1 extents=[0, 0, 24, 0] BAD(framed+ovr+mapped) | vis_qube=1280x745+0+55 | border_0xcc0000(top=2560/2560 bottom=2560/2560 left=1490/1490 right=1490/1490) | wm_title_band(1280x24@+0+31): qube_green=0+guid_border=0/30720 (0.0% covered, upper_frame_rows_uncovered=24) | area=96.9%_workarea,93.1%_screen
[run1-stock-v4318] SUMMARY: trials=5 framed_ovr_bad_states=5/5 active_exe=/usr/bin/qubes-guid(9eb7fd934585c149)
```

</details>

<details>
<summary>Run 2, 4.3.18 with the fix (run2-post-v4318): faulty in 0 of 5, and the minimized window is withdrawn properly</summary>

```text
=== [3. POST-FIX Run 2: Patched qubes-guid.plain-v4318-post-p4 (v4.3.18 + revised P4)] ===
[run2-post-v4318] DISPLAY=:0 screen=1280x800 _NET_WORKAREA=[0, 31, 1280, 769] guid=/var/tmp/t42/qubes-guid.plain-v4318-post-p4 domid=255
[run2-post-v4318] guest: CONNECTED proto=1.8 screen=1280x800 depth=24 pages=1000 | active_guid_pid=2553259 exe=/var/tmp/t42/qubes-guid.plain-v4318-post-p4 sha256=770320dee8293dc6
  trial=0 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen | xfwm4_title_dominant_rgb=0xff5948(41/820)
  trial=0 [1-minimized->2-unmap]: min=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4]) after_unmap=(unmapped ovr=0 on-root client=400x300 root+436+251 wm_state=0 extents=[4, 4, 24, 4] => WITHDRAWN_ON_ROOT)
  trial=0 [B-400x300@0,0]: viewable ovr=0 framed(frame=408x328+-4+31 client@frame+4+24) client=400x300 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+0+55 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+-4+31): qube_green=0+guid_border=0/9696 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=0 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
  trial=0 [D-fullscreen]: viewable ovr=0 framed(frame=1280x769+0+31 client@frame+0+24) client=1280x745 root+0+55 wm_state=1 extents=[0, 0, 24, 0] | vis_qube=1280x745+0+55 | border_0xcc0000(top=0/2560 bottom=0/2560 left=0/1490 right=0/1490) | wm_title_band(1280x24@+0+31): qube_green=0+guid_border=0/30720 (0.0% covered, upper_frame_rows_uncovered=24) | area=96.9%_workarea,93.1%_screen
[run2-post-v4318] SUMMARY: trials=5 framed_ovr_bad_states=0/5 active_exe=/var/tmp/t42/qubes-guid.plain-v4318-post-p4(770320dee8293dc6)
```

</details>

<details>
<summary>Run 3, stock qubes-guid 4.3.20 from the signed package (run3-stock-v4320): faulty in 5 of 5</summary>

```text
=== [4. PRE-FIX Run 3: Official signed qubes-gui-daemon-4.3.20-1.fc41 RPM binary (current-testing / security-testing)] ===
[run3-stock-v4320] DISPLAY=:0 screen=1280x800 _NET_WORKAREA=[0, 31, 1280, 769] guid=/var/tmp/t42/qubes-guid.rpm-v4320 domid=255
[run3-stock-v4320] guest: CONNECTED proto=1.8 screen=1280x800 depth=24 pages=1000 | active_guid_pid=2554185 exe=/var/tmp/t42/qubes-guid.rpm-v4320 sha256=dbc928611de9af1a
  trial=0 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen | xfwm4_title_dominant_rgb=0xff5948(41/820)
  trial=0 [1-minimized->2-unmap]: min=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4]) after_unmap=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4] => STILL_IN_WM_FRAME)
  trial=0 [B-400x300@0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=400x300 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=396x300+436+258 | border_0xcc0000(top=792/792 bottom=792/792 left=8/600 right=600/600) | wm_title_band(408x24@+436+251): qube_green=5910+guid_border=822/9792 (68.8% covered, upper_frame_rows_uncovered=7) | area=12.2%_workarea,11.7%_screen
  trial=0 [C-600x450@0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=600x450 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+436+258 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+436+251): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=27.4%_workarea,26.4%_screen
  trial=0 [D-fullscreen]: viewable ovr=1 framed(frame=1280x769+0+31 client@frame+0+24) client=1280x745 root+0+55 wm_state=1 extents=[0, 0, 24, 0] BAD(framed+ovr+mapped) | vis_qube=1280x745+0+55 | border_0xcc0000(top=2560/2560 bottom=2560/2560 left=1490/1490 right=1490/1490) | wm_title_band(1280x24@+0+31): qube_green=0+guid_border=0/30720 (0.0% covered, upper_frame_rows_uncovered=24) | area=96.9%_workarea,93.1%_screen
[run3-stock-v4320] SUMMARY: trials=5 framed_ovr_bad_states=5/5 active_exe=/var/tmp/t42/qubes-guid.rpm-v4320(dbc928611de9af1a)
```

</details>

<details>
<summary>Run 4, 4.3.20 with the fix (run4-post-v4320): faulty in 0 of 5</summary>

```text
=== [5. POST-FIX Run 4: Patched qubes-guid.plain-v4320-post-p4 (v4.3.20 + revised P4)] ===
[run4-post-v4320] DISPLAY=:0 screen=1280x800 _NET_WORKAREA=[0, 31, 1280, 769] guid=/var/tmp/t42/qubes-guid.plain-v4320-post-p4 domid=255
[run4-post-v4320] guest: CONNECTED proto=1.8 screen=1280x800 depth=24 pages=1000 | active_guid_pid=2554609 exe=/var/tmp/t42/qubes-guid.plain-v4320-post-p4 sha256=ed5197145fdb14cd
  trial=0 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen | xfwm4_title_dominant_rgb=0x000000(44/820)
  trial=0 [1-minimized->2-unmap]: min=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4]) after_unmap=(unmapped ovr=0 on-root client=400x300 root+436+251 wm_state=0 extents=[4, 4, 24, 4] => WITHDRAWN_ON_ROOT)
  trial=0 [B-400x300@0,0]: viewable ovr=0 framed(frame=408x328+-4+31 client@frame+4+24) client=400x300 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+0+55 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+-4+31): qube_green=0+guid_border=0/9696 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=0 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
  trial=0 [D-fullscreen]: viewable ovr=0 framed(frame=1280x769+0+31 client@frame+0+24) client=1280x745 root+0+55 wm_state=1 extents=[0, 0, 24, 0] | vis_qube=1280x745+0+55 | border_0xcc0000(top=0/2560 bottom=0/2560 left=0/1490 right=0/1490) | wm_title_band(1280x24@+0+31): qube_green=0+guid_border=0/30720 (0.0% covered, upper_frame_rows_uncovered=24) | area=96.9%_workarea,93.1%_screen
[run4-post-v4320] SUMMARY: trials=5 framed_ovr_bad_states=0/5 active_exe=/var/tmp/t42/qubes-guid.plain-v4320-post-p4(ed5197145fdb14cd)
```

</details>

<details>
<summary>Run 5, stock 4.3.18 with the workaround, started by qvm-start-daemon (run5-workaround-qvm-features): faulty in 0 of 5</summary>

```text
=== [6. WORKAROUND Run 5: Live qvm-features gui-override-redirect=disabled via /usr/bin/qvm-start-daemon & stock /usr/bin/qubes-guid] ===
qvm-features t42-gui-vm gui-override-redirect => disabled
[run5-workaround-qvm-features] DISPLAY=:0 screen=1280x800 _NET_WORKAREA=[0, 31, 1280, 769] guid=QVM_START_DAEMON domid=255
t42-gui-vm: Starting GUI
t42-gui-vm: AUDIO process exists. Skipping.
t42-gui-vm: Sending monitor layout
t42-gui-vm: Failed to send monitor layout: b''
[run5-workaround-qvm-features] qvm-start-daemon wrote /var/run/qubes/guid-conf.255:
# Auto-generated file, do not edit!

global: {
  override_redirect = "disabled";
}
[run5-workaround-qvm-features] guest: CONNECTED proto=1.8 screen=1280x800 depth=24 pages=1000 | active_guid_pid=2555071 exe=/usr/bin/qubes-guid sha256=9eb7fd934585c149
  trial=0 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen | xfwm4_title_dominant_rgb=0x000000(50/820)
  trial=0 [1-minimized->2-unmap]: min=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4]) after_unmap=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4] => STILL_IN_WM_FRAME)
  trial=0 [B-400x300@0,0]: viewable ovr=0 framed(frame=408x328+-4+31 client@frame+4+24) client=400x300 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+0+55 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+-4+31): qube_green=0+guid_border=0/9696 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=0 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
  trial=0 [D-fullscreen]: viewable ovr=0 framed(frame=1280x769+0+31 client@frame+0+24) client=1280x745 root+0+55 wm_state=1 extents=[0, 0, 24, 0] | vis_qube=1280x745+0+55 | border_0xcc0000(top=0/2560 bottom=0/2560 left=0/1490 right=0/1490) | wm_title_band(1280x24@+0+31): qube_green=0+guid_border=0/30720 (0.0% covered, upper_frame_rows_uncovered=24) | area=96.9%_workarea,93.1%_screen
[run5-workaround-qvm-features] SUMMARY: trials=5 framed_ovr_bad_states=0/5 active_exe=/usr/bin/qubes-guid(9eb7fd934585c149)
```

</details>

<details>
<summary>End of the trace: the stock package was left unchanged (3 lines)</summary>

```text
POST_TEST_RPM_VERIFY_STOCK_QUBES_GUI_DAEMON: CLEAN
9eb7fd934585c1495e18e7c419f86bfce5ca1a87b3f07c11577844bc4d0ce60e  /usr/bin/qubes-guid
TRACE_42_COMPLETE
```

</details>

## Versions, and the later test on an installed 4.3.20

The 4.3.20 package contains the fix for QSB-128. That fix does not close this issue: the 4.3.20 binary still gave 5 of 5.

For Trace 42, the dom0 of the lab had 4.3.18 installed and was not updated to `security-testing`. The 4.3.20 binary was copied out of the official signed RPM and run from `/var/tmp/t42`. The package was not installed. So this trace did not check whether the rest of that dom0 was at the newest level of `current` + `security-testing`. `rpm -V qubes-gui-daemon` was clean before and after the test.

Upstream was checked at about 03:05 UTC on 8 December 2026. The `release4.3` branch was at `0542143e1b`. That commit is the tag `v4.3.20`, and no newer 4.3 tag existed.

[Trace 52][trace52] tested the installed 4.3.20 package on 10 December 2026. `qubes-gui-daemon-4.3.20-1.fc41` was installed in dom0, and `qvm-start-daemon` started it normally.

| Run in Trace 52 | Faulty |
|---|---|
| Unpatched `4.3.20`, and a control rebuild without the pull request | `5/5` |
| `gui-override-redirect=disabled` on the qube, after a full `qvm-shutdown --wait && qvm-start` | `0/5` |
| `gui-default-override-redirect=disabled` on dom0 | `0/5` |
| `4.3.20` with the first version of the pull request, its `qubes-guid` bind-mounted over the installed binary | `0/5` |

## The workaround in detail

`qvm-features <qube> gui-override-redirect disabled` applies from the next start of that qube's GUI daemon. It was tested live twice by running `qvm-start-daemon <qube>` on the running qube. The first test used the installed 4.3.18 ([Trace 42][trace42], run 5). The second used the `qubes-guid` from the signed 4.3.20 package ([Trace 43][trace43], part B). The result was 0 of 5 faulty each time. With the same 4.3.20 binary and no setting, 5 of 5 were faulty. Those two tests did not restart the qube. [Trace 52][trace52] later did.

How it works: `qvm-start-daemon` writes `override_redirect = "disabled";` into the configuration file of the qube's GUI daemon. That file is `/var/run/qubes/guid-conf.<xid>`. It starts `qubes-guid` with `-C /var/run/qubes/guid-conf.<xid>` and does not put the setting on the command line. Starting `qubes-guid` by hand with the long option `--override-redirect=disabled` had the same effect ([Trace 43][trace43], run B3: 0 of 5). There is no short option.

The workaround does not change the first step of the sequence. A minimized window is still not withdrawn properly when the qube hides it, so run 5 reports `STILL_IN_WM_FRAME` as on stock. The workaround stops the popup step, so the faulty state is not reached.

Both early tests were assisted. In Trace 42 the monitor-layout call hung, because the qube's GUI agent had been stopped for the test. It was killed by hand after 651 seconds, and the recording shows the pause. In Trace 43 the qube's monitor-layout service was replaced by a stub, so the call returned at once. The 4.3.20 binary was run from a temporary directory, and `qvm-start-daemon` was pointed at it.

## Comparison with official Qubes bulletins

| What a malicious qube could do in the bulletin | Compared with this issue |
|---|---|
| [QSB-072][qsb072] (2021): show a window without the colored frame, and cover panels | More than this issue: here a band in the qube's color stays at the top |
| [QSB-073][qsb073] (2021): move its colored frame partly off-screen. "hiding some sides is possible", on Xfce | The same kind of effect: here three sides and the name are hidden, on Xfce |
| [QSB-104][qsb104] (2024, second bug): wrong color of its icon in the Xfce taskbar only | Less than this issue |
| [QSB-105][qsb105] (2024): windows of a compromised HVM stubdomain without title prefix and frame color, on a desktop that is not installed by default | A larger loss on the affected window, but much harder to reach: it needs a second vulnerability and a non-default desktop |
| [QSB-128][qsb128] (5 December 2026): "show a window with no normal decorations and with a white border instead of a frame in its own color" | More than this issue, and a different bug |

QSB-128 is fixed in `qubes-gui-daemon` 4.3.20 and credits `faycalbaklouti`. That version fixes QSB-128 but not this issue: run 3 gave 5 of 5 on 4.3.20.

The Qubes Security Team published [QSB-132][qsb132] for this issue on 17 December 2026, with the fix in `qubes-gui-daemon` 4.3.21. Before that bulletin, this table was the reason for the placement in folder `01`: bulletins had been issued for a partial loss of the enforced decoration on the default desktop.

## The fix

### The fix in Qubes OS

marmarek merged the pull request [`qubes-gui-daemon#193`][pr193] on 17 December 2026, and `qubes-gui-daemon` 4.3.21 ships it ([QSB-132][qsb132]). The merged code is the third version of the pull request, not the patch that Trace 42 tested. It has three commits:

1. `qubes-guid` refuses popup mode while a map request of its own may still be pending, or while the window is in a window-manager frame. marmarek suggested this simpler check in a [review comment][pr193c] of 15 December 2026.
2. The handling of an unmap request from the qube moves into a new function, `handle_unmap()`.
3. That function withdraws the window with `XWithdrawWindow()`, as ICCCM section 4.1.4 requires. marmarek asked for this in his [second review comment][pr193c2].

The [record of the merged version][proof193r4] tested it on bare-metal Qubes OS 4.3.2 on 16 December 2026, with RPMs built from it:

| Check | `main` | The merged version |
|---|---|---|
| A minimized window that the qube unmaps | kept in its frame, 5 of 5 | withdrawn from the window manager, 5 of 5 |
| Popup windows inside a frame, minimized case | 5 of 5, in an earlier bare-metal run | 0 of 5 |
| The same, map and unmap races | 88 of 105, in that earlier run | 0 of 105 |

All 13 checks of normal use in that record passed with the merged version. The [record of the second version][proof193r3], which was that first commit alone, has its earlier runs in a KVM virtual machine.

### The patch series of this repository

The first version of the pull request was commit 1/2 of the series in [`patches/verified/post-saturation/p4-gui-x11/`][p4readme]. Trace 42 and Trace 52 tested that version. Commit 2/2 fixes an unrelated exit of the GUI daemon on `_NET_WORKAREA`, which only dom0 can trigger and which [Advisory 47][adv47] describes.

Commit 1/2 does three things:

- When a qube hides a minimized window, `qubes-guid` now withdraws it properly from the window manager (ICCCM section 4.1.4). Both then agree that the window is no longer managed.
- `qubes-guid` never switches a window to popup mode while a request to the window manager to show it may still be pending, or while the window sits in a window-manager frame. It remembers the request by its X request number, and it asks the X server for the window's parent before it grants popup mode.
- If a popup window is ever put into a frame, `qubes-guid` unmaps it, clears popup mode and maps it again.

The evidence for this version is the live comparison in Trace 42, an assisted test on builds of 4.3.18 and 4.3.20, and a code review by two models.

| Run | Source | Binary |
|---|---|---|
| Run 4 | The published file [`qubes-gui-daemon-p4-r43-upstream.patch`][p4r43] on `v4.3.20` (`0542143e1b`) | `ed519714…53b0` |
| Run 2 | The same two commits on plain `v4.3.18` (`1fec627cf1`) | `770320de…dd62` |

The file used for run 2 has the same `+`/`-` lines as the published files and is not published here. Its SHA-256 is `91287c0c2034052425630252be25a8fbbdb33ef2c44fa39852199739154e40cb`.

Both binaries are lab builds, not official binaries. They were made the same way as the Fedora 41 package, with the upstream flags `-Wall -Wextra -Werror` and 0 warnings. The other published files of the folder are the variants `-main`, `-r43`, `-main-upstream` and `-v4320-stack`. They carry the same `+`/`-` lines and were tested in the lab only. A fix needs a rebuilt `qubes-gui-daemon`. The workaround does not.

Do not use the withdrawn early draft of this series. Its files were named `qubes-gui-daemon-p4-{main,r43}.patch` and were never published here. It was withdrawn because it made a simpler sequence reproduce in the lab. The files of the same name in the published `p4-gui-x11/` folder are the later, reviewed fix.

## Reviews

Two reviewers from different model families assessed this issue independently. The model line at the end names them as the first and the second reviewer.

On 8 December 2026 both reviewed its placement from the recording, the 20 screenshots and the binaries of Trace 42. Both concluded: promote, MEDIUM. The reports are the [first placement review][rev1] and the [second placement review][rev2].

The code of the first version of the fix was reviewed earlier, with assisted lab runs. The first reviewer's [code review][rev3] ended with "round 2: code PASS". The second reviewer's [cross-signoff][rev4] ended in its fourth round with `6/6` PASS.

## Limits of the evidence

| Limit | Detail |
|---|---|
| Trace 42 was assisted on both sides | The qube-side part needs only root in the qube, which a compromised qube has. The dom0-side part, starting `qubes-guid` by hand in runs 1 to 4, is test plumbing. Trace 52 later started the daemon normally. |
| The dom0 of Trace 42 was not on the newest `security-testing` packages | 4.3.18 was installed, and the 4.3.20 binary was run from `/var/tmp/t42`. Trace 52 later ran with 4.3.20 installed. |
| Screenshots exist for trial 0 of each run only | Trials 1 to 4 are text lines with the same numbers. The same counting code produced them, and both reviewers checked that code against the trial-0 screenshots. The count of 5 of 5 is taken from state C. States B and D were measured in trial 0 only. |
| One screen size, one window size per state, one theme, one label color | 1280x800; 400x300 and 600x450; default theme; red. No other panel layout was tested live. |
| Nothing was tested with a person | The trace measures pixels and X window state. |
| Something stays visible | A 9-pixel band in the qube's color across the top of the window, and the colored qube icon on the panel button. The band is 7 upper rows of the title bar plus the 2-pixel top border. That is why this is MEDIUM and not HIGH. |
| Placement is a judgment | Both reviewers applied the rule of this repository and the Qubes bulletins above. A reader who requires that no label color at all remains would keep this item in folder `02`. |

<details>
<summary>Run 5 needed help: the monitor-layout call hung for 651.5 seconds</summary>

`qvm-start-daemon` started the stock `qubes-guid` (PID 2555071). It then waited on `qrexec-client … qubes.SetMonitorLayout` (PID 2555076). That call could not finish, because the qube's real GUI agent had been stopped for the test.

After the transport gave up (600 s), the operator paused the recorder, killed only PID 2555076 and resumed. `qvm-start-daemon` printed `Failed to send monitor layout: b''` and went on. The `.cast` shows the 651.5-second gap in one continuous recording.

The measured process was PID 2555071, `/usr/bin/qubes-guid`, hash `9eb7fd93…`, with `override_redirect = "disabled";`. Run 5 used 4.3.18 only. [Trace 43][trace43], part B, repeated it with the 4.3.20 binary, with the qube's monitor-layout service replaced by a stub.

</details>

## Earlier lab-only results, not part of this claim

Before Trace 42 this issue was studied with real `qubes-guid` binaries and real window managers on `Xvfb`, with a fake GUI agent over a socket vchan. Those runs were assisted and not live. They reached the same faulty state with stock code and 0 with the fix. For the minimize sequence on Xfwm4, for example, the count was 5 of 5, and 14 of 15 in the first reviewer's own runs. The full matrix across four window managers is in the [`p4-gui-x11` README][p4readme].

The earlier live run, [Trace 39](../../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt), is not evidence for the stock behavior. Its "before" binary was `v4.3.18` plus earlier patches of this project (including `h03`), not the official package. Its `border_px` value was one 2x2 corner sample of the window, not a count of what was on screen. Trace 42 replaces it for this claim.

## Files

| File | What it is |
|---|---|
| [Trace 42, `.txt`][trace42] | Console output of the whole test |
| [Trace 42, `.cast`][cast42] | The same, recorded live with real timing: 893.2 s, including the 651.5 s pause of run 5 |
| [Screenshot folder](../../traces/42-shots/) | The 20 trial-0 screenshots and `SHA256SUMS.txt` |
| [Test harness][repro] | The assisted test harness for the guest and dom0, with notes on compiling and on the throwaway qube |
| [Patch folder][p4readme] | The fix: 6 files for the different bases |
| [Advisory 47][adv47] | Where this issue was listed before 8 December 2026. It now holds only the `_NET_WORKAREA` exit. |
| [Workarounds, section 18.2][workarounds] | The workaround in `WORKAROUNDS.md` |

The harness consists of `t42_guest_icccm.c`, `t42_dom0_measure.py` and `run_trace_42.sh`.

SHA-256 of the two trace files:

- `.txt`: `2ed6cfb2189787aeaa44b724cc673cbd02885e75f4040dfb73feb465e0e963b4`
- `.cast`: `c7f145be201598fa3a6a21021536db6fccb324fe757bab481bfc3adcfda96b63`

## Code execution: what was checked

These bugs in the GUI daemon and the window manager affect window borders or clipboard state, or cause a clean `exit(1)`. None of them corrupts memory or controls the instruction pointer. The analysis files them under Class A1: control of the program counter is structurally absent before and after the fix, with `PC_CONTROLLED = 0`.

<details>
<summary>What the analysis checked</summary>

The signed Fedora 41 binary `qubes-guid` `4.3.20-1.fc41` was inspected with `readelf` and `elf_cfg_check.py`. [Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) covers the unusual mechanisms `M3` and `M7`, and [Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) covers `M2`. Together they confirm:

- PIE, Full RELRO (`BIND_NOW`), NX and Intel CET (`IBT, SHSTK`)
- `0` untrusted format strings
- `0` dynamic indirect calls across `handle_map`, `do_shm_update`, `moveresize_vm_window`, `update_work_area` and `handle_clipboard_*`

`update_work_area` exits or jumps with `goto` before it indexes `scratch[0..3]` when `_NET_WORKAREA` is short.

`42/42` Python GUI helper files pass `py_ast_boundary_check.py` with `0` findings. Across all `84` forked `pc_guard` runs, `canary_hits = 0` and `PC_CONTROLLED = 0`. Those runs cover GCC and Clang, before the fix and after it with `-DFIX_APPLIED`.

</details>

The [proof notes](../../verification/pc-control-proofs/proofs/lane-09-11316-p4-gui-daemon.md) come with a [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-09-11316-p4-gui-daemon.json). The [proof index](../../verification/pc-control-proofs/README.md) has the matrix of unusual mechanisms `M1` to `M12`. [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) is the recorded run.

To run the proof from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-09-11316-p4-gui-daemon/tests/run_test.py
```

[issue]: https://github.com/QubesOS/qubes-issues/issues/11351
[pr193]: https://github.com/QubesOS/qubes-gui-daemon/pull/193
[pr193c]: https://github.com/QubesOS/qubes-gui-daemon/pull/193#discussion_r4928925920
[pr193c2]: https://github.com/QubesOS/qubes-gui-daemon/pull/193#discussion_r4946180773
[proof193r3]: ../../proofs/QubesOS__qubes-gui-daemon__193-r3/README.md
[proof193r4]: ../../proofs/QubesOS__qubes-gui-daemon__193-r4/README.md
[qsb132]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-132-2026.txt
[us7116]: https://github.com/QubesOS/updates-status/issues/7116
[trace42]: ../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt
[cast42]: ../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.cast
[trace43]: ../../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt
[trace52]: ../../traces/52-live-dom0-open-prs-997-543-484-362-364-193-195-and-kernel-61866.txt
[repro]: ../../reproducers/trace42-gui-p401/README.md
[p4readme]: ../../patches/verified/post-saturation/p4-gui-x11/README.md
[p4r43]: ../../patches/verified/post-saturation/p4-gui-x11/qubes-gui-daemon-p4-r43-upstream.patch
[adv47]: ../02-outside-threat-model-worth-fixing/47-MEDIUM-gui-daemon-icccm-titlebar-hide-race-and-workarea-crash.md
[workarounds]: ../WORKAROUNDS.md#182-a-qube-hiding-its-name-and-three-sides-of-its-window-frame-p4-01
[rev1]: ../../verification/verified-patches/post-saturation/reviews/fable-5-2-p4-01-trace-42-placement-review.md
[rev2]: ../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p4-01-trace-42-placement-review.md
[rev3]: ../../verification/verified-patches/post-saturation/reviews/fable-5-2-p4-gui-x11-review.md
[rev4]: ../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md
[qsb072]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-072-2021.txt
[qsb073]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-073-2021.txt
[qsb104]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-104-2024.txt
[qsb105]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-105-2024.txt
[qsb128]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt
[s1n]: ../../traces/42-shots/run1-stock-v4318-t0-0-normal.png
[s1b]: ../../traces/42-shots/run1-stock-v4318-t0-B-400x300.png
[s1c]: ../../traces/42-shots/run1-stock-v4318-t0-C-600x450.png
[s1d]: ../../traces/42-shots/run1-stock-v4318-t0-D-fullscreen.png
[s2n]: ../../traces/42-shots/run2-post-v4318-t0-0-normal.png
[s2b]: ../../traces/42-shots/run2-post-v4318-t0-B-400x300.png
[s2c]: ../../traces/42-shots/run2-post-v4318-t0-C-600x450.png
[s2d]: ../../traces/42-shots/run2-post-v4318-t0-D-fullscreen.png
[s3n]: ../../traces/42-shots/run3-stock-v4320-t0-0-normal.png
[s3b]: ../../traces/42-shots/run3-stock-v4320-t0-B-400x300.png
[s3c]: ../../traces/42-shots/run3-stock-v4320-t0-C-600x450.png
[s3d]: ../../traces/42-shots/run3-stock-v4320-t0-D-fullscreen.png
[s4n]: ../../traces/42-shots/run4-post-v4320-t0-0-normal.png
[s4b]: ../../traces/42-shots/run4-post-v4320-t0-B-400x300.png
[s4c]: ../../traces/42-shots/run4-post-v4320-t0-C-600x450.png
[s4d]: ../../traces/42-shots/run4-post-v4320-t0-D-fullscreen.png
[s5n]: ../../traces/42-shots/run5-workaround-qvm-features-t0-0-normal.png
[s5b]: ../../traces/42-shots/run5-workaround-qvm-features-t0-B-400x300.png
[s5c]: ../../traces/42-shots/run5-workaround-qvm-features-t0-C-600x450.png
[s5d]: ../../traces/42-shots/run5-workaround-qvm-features-t0-D-fullscreen.png

Models used: placement reviews and code reviews by Claude Fable 5.2 as the first reviewer and Gemini 4 Carbon as the second. Text by Claude Fable 5.2, with edits by Claude Opus 5.5. The [record of the merged version][proof193r4] names the models that found the issue and wrote, reviewed and tested each version of the pull request. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed the text.
