# W5-1-01 verdict: hostile pre-submission check (Claude Opus 5.5)

**Verdict: `VERIFIED_REAL_QSB_READY`** for commit `52a144925f5eba4b9e138eb143c7ca555919c585`, tree `7c638e32ee6116c4e954dc1a864d06a82c0b65bc`, with the non-code conditions in the last section met before anything is posted.

**Tag: `[sec:high]`**, not the triage's `[sec:mid]`. The triage set mid "pending live `:0` verification", and that verification now exists.

Nothing was edited, pushed or posted. No child agents were used.

## 1. Is the bug real?

Yes. In a default Qubes OS 4.3.2 Xfce session, any program in a qube can map a normal managed window. It can then move that window above the screen and make it larger than the workarea. xfwm4 puts the title bar and all four colored borders off screen, and the qube's own pixels cover the whole workarea below the panel.

### Code path (read on the cloned trees myself)

| Step | Where | What happens |
|---|---|---|
| VM sends `MSG_CONFIGURE` | `qubes-gui-daemon` `xside.c:2397-2478` (`handle_configure_from_vm`, main `04fa479d`) | Clamps only to ±16384/±6144. Calls `force_on_screen()` **only** when `override_redirect` is set. A managed window goes straight to `moveresize_vm_window(g, w, false)`. |
| gui-daemon moves the window | `xside.c:2101-2159` | Subtracts `_NET_FRAME_EXTENTS` and calls `XMoveResizeWindow`. xfwm4 gets a `ConfigureRequest` with `CWX|CWY|CWWidth|CWHeight`. |
| xfwm4 flags | `client.c` `clientMoveResizeWindow` (stock) | Sets `CFG_REQUEST|CFG_CONSTRAINED`. `CFG_KEEP_VISIBLE` is set only for resize-without-move. |
| xfwm4 constrain | `placement.c:349-584` `clientConstrainPos(c, FALSE)` | Only keeps `min_visible` pixels on screen. The top-edge check `(win.y <= monitor.y) && (win.y >= monitor.y - frame_top)` misses any `win.y < monitor.y - frame_top`. The top-strut check `segment_overlap(win.y, win.y + title_visible, 0, strut)` is empty when `c->y < 0`. An oversized window has `min_visible` pixels on screen on every side, so nothing moves. |
| What a VM can't influence | gui-daemon | It doesn't forward `_NET_WM_WINDOW_TYPE`, MOTIF decoration hints or `_NET_WM_STATE_ABOVE`. A VM window is always a decorated normal window inside `CONSTRAINED_WINDOW`. So the bug lives entirely in xfwm4's constrain logic. |

### Live result on Qubes OS 4.3.2 dom0 `:0`

From `live/live-qubes-4.3.2.log` and `live/live-qubes-4.3.2-after-r2.log`. Setup: 1280x800, 31 px top panel, `vault` qube, `gui-allow-fullscreen` unset, stock `xfwm4-4.18.0-4.fc41`, `qubes-gui-dom0-4.3.18-1`.

| Run | Client | Frame | Title bar |
|---|---|---|---|
| Stock, after VM `XMoveResizeWindow(-10,-1,1300,820)` | (-10,-1) 1300x820 | (-14,-25) 1308x848 | y = -25..-1, off screen; all four borders off screen |
| R2 binary `13ca8a93...`, same request | (4,55) 1272x741 | (0,31) 1280x769 | visible below the panel |
| R2, `PMinSize 3000x2000` then `ConfigureRequest(-20,-20,3000,2000)` | (4,55) 1272x741 | (0,31) 1280x769 | visible |
| R2, normal move 240,160 560x340 | unchanged | (236,136) 568x368 | visible |

The stock numbers fit the real guest path. The client lands exactly on the requested (-10,-1) and the frame lands at (-14,-25). That only happens when the request was pre-shifted by `_NET_FRAME_EXTENTS` [4,4,24,4], which is what `moveresize_vm_window()` does. A plain dom0 `XMoveResizeWindow(-10,-1)` would put the *frame* at (-10,-1) instead.

I looked at both screenshots. `before-configure-request-bypass.png` shows the panel, then solid VM red over the whole workarea, with no `[vault]` title and no frame. `after-configure-request-clamped.png` shows the black `vault` frame and the `[vault] W5-1-01-TEST-MANAGED` title bar.

### Threat-model grounds

| Ground | Answer |
|---|---|
| Attacker | Any compromised qube. An ordinary X client in the qube is enough: the log names `XCreateSimpleWindow`/`XMoveResizeWindow` in the qube, so no GUI-agent replacement and no root. |
| Boundary | The qube's GUI protocol against dom0's trusted window decorations, which are the only reliable sign of which qube owns a window. |
| Precondition | Default R4.3 Xfce desktop, `allow_fullscreen=false`, `override_redirect_protection=true`. No user action. |
| Shown | A full-workarea fake desktop with no Qubes decoration, live on 4.3.2 dom0, with before/after geometry and screenshots. |

### Qubes precedent

QSB-026 says the window manager manages decorations and position for managed windows. It also lists "present fake whole-screen content (even without `allow_fullscreen` permission)" as QSB impact. QSB-073 treated hiding even *some* sides of the frame as QSB-worthy. W5-1-01 has the QSB-026 impact through the WM path that QSB-026 says Qubes relies on.

## 2. Duplicate check

**Not a duplicate.**

| Item | Mechanism | Same as W5-1-01? |
|---|---|---|
| QSB-026, QSB-072, QSB-073, QSB-128, QSB-132 (read in `qubes-secpack/QSBs`) | gui-daemon `override_redirect` handling or its border drawing | No. Every one is an override-redirect window. W5-1-01 is a managed window positioned by xfwm4. |
| qubes-issues#11351 / qubes-gui-daemon#193 (ours, closed; read on GitHub) | Switching a framed but minimized window to override-redirect | No. Different component and mechanism, and it leaves a thin colored band. |
| qubes-issues#6152 (open) | xfwm4 segfault in `clientCycle` | No. |
| qubes-issues#4705 / #6518 | override-redirect protection | No. |
| My own GitHub API search (8 queries: off-screen title bar, offscreen decoration, xfwm4 position, `clientConstrainPos`, allow_fullscreen bypass, and others) plus `w5-github-dedup.md` | | No match in QubesOS. |

## 3. Tag: why `[sec:high]`

- The impact is the QSB-026 class: a whole-screen fake with no frame at all. It's stronger than #11351, which we filed as `[sec:high]` and which left a colored band.
- It runs on the default install with zero interaction, and any unprivileged X program in any qube can trigger it.
- It's now proven live on 4.3.2 dom0. That was the only reason the triage held it at mid.
- What argues against high: the top panel still shows the window's taskbar entry, and Alt-Tab lists it. QSB-026 had the same mitigations and was still a QSB. KWin, i3 and sys-gui were not tested, and that limits scope, not severity.
- Mapping: `high` means the qubes-issues "Bug report (Markdown template)" and `P: major`, like QSB-128. If the priority judge insists on mid, it should say why this is weaker than #11351.

## 4. Attacking the round-2 patch

I rebuilt the source myself: the `xfwm4-4.18.0` tarball (SHA512 matches the repo's `.sha512`) plus 0001..0010 from `git archive HEAD`, applied with `--fuzz=0`. All ten apply, and the result is byte-identical to `build/fc41-r2/src/client.c`.

Note: `work/final-src` is the **round-1** tree and has no `clientFitWorkarea`. Don't review from it.

| Attack | Result |
|---|---|
| Another way for a VM to move a mapped window | None. gui-daemon's only geometry outputs are `XMoveResizeWindow` → `clientMoveResizeWindow` (now `CFG_KEEP_VISIBLE` for every VM window), `XSetWMNormalHints` → `clientGetWMNormalHints` (now `CFG_KEEP_VISIBLE`), and the fullscreen→maximize `_NET_WM_STATE` message (borderless maximize keeps the title bar). A VM can't send `_NET_MOVERESIZE_WINDOW` or `_NET_WM_MOVERESIZE`; it has no dom0 X connection. Neon's probe covered `_NET_MOVERESIZE_WINDOW` anyway. |
| Unmap, reconfigure, remap with `USPosition`/`PPosition` | Initial placement goes through `clientInitPosition` → `clientKeepVisible` → `clientConstrainPos(c, TRUE)`. The left and top clamps run after the right and bottom ones, then the top-strut push, so the top-left corner and title bar are always on the workarea. Without a position, smart, center and mouse placement all floor at `full_x+frameLeft` and `full_y+frameTop`. Both-direction oversize is auto-maximized. The title bar can't be hidden at map time. |
| Leave `CONSTRAINED_WINDOW` or drop decorations | Not possible. See the code-path table in section 1. |
| Interactive user drag | Not affected. `CFG_CONSTRAINED` has exactly three producers (`client.c:1121` move/resize request, `1467` hints, `4229` screen resize); `moveresize.c` has none, which I checked by grep. SUMMARY-R2 says its XTest drag attempt failed, while the Neon review reports XTest drags passing. The code audit settles it either way. |
| gui-daemon ack loop during a drag | No snap-back. The VM's ack of a dom0-initiated configure has the same geometry, so `handle_configure_from_vm` returns before `moveresize_vm_window`. |
| Multi-monitor | The bounded re-lookup in `clientFitWorkarea` uses the same frame-centre rule as `clientConstrainPos`. Each monitor shrinks the window at most once, so n passes always end on a size that fits the final monitor. It's correct by argument and covered by the mixed, mixed-rev, multi-panel and 3-monitor cascade tests. If `myScreenMaxSpaceForGeometry` returns FALSE, the patch falls back to `show_full` positioning, which still pins the title bar. |
| dom0 windows | Excluded (`QUBES_LABEL_DOM0` = 0xFFFFFFFF). Tested unchanged. |
| Black `vault` label | 0x000000 ≠ 0xFFFFFFFF, and `getQubesLabel` falls back to red on bogus or missing VM properties. Fitted like any VM; tested. |
| `allow_fullscreen=true` | Fullscreen windows are excluded. Non-fullscreen windows of such qubes are fitted too, because xfwm4 doesn't know the per-qube setting. See behaviour changes below. |
| `clientAutoMaximize`, `PMinSize` | Untouched at map time. A post-map `PMinSize` larger than the workarea is now shrunk below the minimum. Tested in the suite and live. |
| Borderless maximized | `clientMoveResizeWindow` already drops geometry bits for a fully maximized window when `borderless_maximize` is set. A partial maximize is removed and then fitted; Neon tested it. |
| Packaging | `Patch9:` is correct for 0010. `series-debian.conf` puts 0010 before the stale `0009-XXX-Reduce-error-trap-leak.patch` line. That file doesn't exist in the repo, so the order is harmless, and Neon reports `debian-quilt` rc=0. |

**No bypass or correctness bug found.**

### Behaviour changes the PR must state (none blocking)

1. **Spanning more than one monitor.** A VM window can no longer span more than one monitor through its own requests, even in an `allow_fullscreen=true` qube. Remote-desktop multi-monitor clients are an example. User drags are still free.
2. **Oversized windows at map time.** A new window bigger than the workarea in one direction can still have its right or bottom border off screen. The title bar and left and top borders stay visible. The commit message already says new-window placement is unchanged. If QSB-073's "some sides" bar is used to justify the hint hunk, the PR should say why this initial-map case is left as is.
3. **Minimum size above the screen.** An app whose minimum size is larger than the screen gets a smaller window than it asked for. A GTK/Qt app that keeps re-requesting its size could ping-pong. This hasn't been tried with a real app.

## 5. Conditions before posting (no code change needed)

1. **Reproducer and commands.** Put the exact in-qube reproducer (the `XCreateSimpleWindow`/`XMoveResizeWindow` program) and the dom0 observer commands into the proof page. The live logs have results only, not the commands that produced them.
2. **Normal-use regression on live dom0.** On the R2 binary, check real apps: a browser, a terminal font resize, a dialog-heavy app, and an app with a large minimum size. The live log has one synthetic control move, and rule 6a asks for normal-use regression checks.
3. **Scope statement.** State the untested scope plainly: KWin, i3, sys-gui, live multi-monitor (only dummy X servers were used), Xfce 4.20 (applies but wasn't compiled), and Debian builds.
4. **Issue reference.** Add the `Fixes QubesOS/qubes-issues#N` line once the issue exists. Amending only the message keeps the tree hash. Then sign.
5. **Title.** Re-run the priority judge with this report. Recommended title tag: `[sec:high]`.

## Evidence used

- The triage (section 2), SUMMARY-R2, review-r2-gemini-neon and both live logs, all read in full.
- Both live PNGs, viewed.
- `git show` of the commit, plus my own rebuild of the source.
- `xside.c` at lines 2101-2478, 3540-3730 and 3836-3890.
- xfwm4 `placement.c` (`clientConstrainPos`, `clientKeepVisible`, `clientInitPosition`, the placement helpers) and `client.c` (`getQubesLabel`, `clientConfigure`, `clientMoveResizeWindow`, the flag producers).
- QSB-026, QSB-072, QSB-073, QSB-128 and QSB-132.
- qubes-issues#11351 and #6152 on GitHub, plus the GitHub search API.
