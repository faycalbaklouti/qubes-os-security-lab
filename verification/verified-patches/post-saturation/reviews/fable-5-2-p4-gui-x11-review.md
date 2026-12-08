> **Published copy.** Copied on 7 December 2026 from the lab run directory `verify-fable-p4-v2/review.md` (SHA-256 `4b9244da3a5f4f6786664d3a9103b052fd5ad5c61ef0bf08a527a851a74c1f96`). Only these changes were made: public lab IP addresses and cloud instance IDs were replaced by placeholders, and links to files outside this repository were turned into plain text or re-pointed to the same file in this repository. Paths under `/srv/qubes-lab/` name lab directories that are not published.

# Independent review of the published `qubes-gui-daemon` P4 patches (`p4-gui-x11`)

**Reviewer: `anthropic/claude-fable-5-2`** (subagent `Fable-QA-P4-GUI`), independent defensive X11/ICCCM
code-correctness review and Qubes QSB-policy review.
**Date:** 6 December 2026 (UTC). **Reviewed directory (read-only):**
`/srv/qubes-lab/tracker/patches/verified/post-saturation/p4-gui-x11/`.
**Everything this review wrote is under** `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/verify-fable-p4-v2/`
(`review.md` and `logs/`). The tracker, `/srv/qubes-lab/repos/` and dom0 were not modified (the six files still
match `SHA256SUMS.txt`). One container at a time, 2 CPUs, builds with `-j2`.

This is the Fable review that the `p4-gui-x11` README and advisory 47 list as missing. It is complete. It does
**not** sign the series off unchanged: commit 1/2 needs one small change.

## 1. Result

| Item | Verdict | In one sentence |
|---|---|---|
| **Commit 1/2** `gui-daemon: do not change override_redirect of a window the WM manages` | **NEEDS-CHANGE** (one required change: about ten new lines and one helper moved) | It closes P4-01 in every test of this review and its ICCCM handling is correct on xfwm4, i3 and awesome, but its new `ReparentNotify` guard clears override-redirect of a *mapped* window in place and can act on an out-of-date event, which leaves a qube window with no window-manager frame and no `qubes-guid` border (finding F1; reached only with lab help). |
| **Commit 2/2** `gui-daemon: read _NET_WORKAREA from its start in update_work_area()` | **PASS** | Bounds, the `nitems` check and `XFree()` are correct on every path; the entry of the current desktop is used; before/after reproduced. |
| `qubes-gui-daemon-p4-main.patch` | **NEEDS-CHANGE** (commit 1/2 NEEDS-CHANGE, commit 2/2 PASS) | applies, builds and passes every functional check; carries the commit 1/2 lines of F1 |
| `qubes-gui-daemon-p4-r43.patch` | **NEEDS-CHANGE** (1/2 NEEDS-CHANGE, 2/2 PASS) | same |
| `qubes-gui-daemon-p4-main-upstream.patch` | **NEEDS-CHANGE** (1/2 NEEDS-CHANGE, 2/2 PASS) | same |
| `qubes-gui-daemon-p4-r43-upstream.patch` | **NEEDS-CHANGE** (1/2 NEEDS-CHANGE, 2/2 PASS) | same |
| `qubes-gui-daemon-p4-main-v4320-stack.patch` | **NEEDS-CHANGE** (1/2 NEEDS-CHANGE, 2/2 PASS) | same |
| `qubes-gui-daemon-p4-r43-v4320-stack.patch` | **NEEDS-CHANGE** (1/2 NEEDS-CHANGE, 2/2 PASS) | same |
| **Placement of P4-01** | **Stays in `02-outside-threat-model-worth-fixing/` for now — as a QSB candidate, not as a borderline hardening fix** | The attacker and the asset are inside the Qubes GUI threat model and the effect is of the QSB-072 / QSB-073 kind, but the decoration effect has so far been shown only in the lab, and the one live trace used a lab-patched "before" binary and shows no covered title bar. It should move to `01-in-qubes-threat-model-qsb/` when the two gaps in section 8.5 are closed. |
| **Placement of P4-02** | stays in `02-…`, "no security impact demonstrated" | Only a dom0 X client can create the mismatch. |

The six files carry byte-identical `+`/`-` lines (183 lines; sha256 of those lines starts `62931aea2b0ffa65`
for all six), so every code verdict applies to all six. "NEEDS-CHANGE" for a file means: the file itself is
sound (strict `git am`, clean build, all functional checks pass), but its commit 1/2 should be revised as in
F1 before it is submitted upstream or described as finally verified.

**What the published series does well (measured here on all six variants):** 0 framed override-redirect
windows in 1,040 seeded random message sequences and in 221 deterministic checks, on Qubes-patched xfwm4
4.18.0, stock xfwm4 4.18.0, Qubes-patched i3 4.25.1 and awesome 4.3; a minimized window is withdrawn properly
on `MSG_UNMAP`; the upstream `#11316` border fix is intact; 0 compiler warnings; no sanitizer report caused
by P4. The unpatched builds fail the same checks. Nothing here argues for withdrawing the series; F1 should be fixed in it.

**Two statements that this review was asked to take as given did not hold up** (details in section 8.4):
"the 2-pixel border stays visible on all four sides" and "the title bar is covered whenever `work_y < 24`".
Both describe the lab's own stack, which includes the `h03` prerequisite. On plain upstream code (v4.3.18,
v4.3.20, `main`) the lab runs of this review show a title band that is 90–100% covered with or without a top
panel, and three or all four border sides hidden.

## 2. What the parent session should do

1. **Change the `ReparentNotify` guard of commit 1/2 (F1).** Do not clear `override_redirect` of a mapped
   window in place. Unmap, clear, map again — what the existing 90% rule already does. A tested suggestion is
   in `logs/candidate/fable-suggested-followup-on-r43-v4320-stack.diff` (it also contains two small optional
   items, F2 and F4). With it, both reproductions of F1 end as an ordinary framed window.
2. **Correct the statements listed in section 9** in the README and in advisory 47, and record this review's
   result (commit 1/2 NEEDS-CHANGE, commit 2/2 PASS) in place of "Fable review missing".
3. **Placement:** keep advisory 47 where it is, relabel it as a QSB candidate, and close the two gaps in
   section 8.5: a live before/after trace whose "before" binary is the *stock package* `qubes-guid` and which
   counts border pixels on all four sides and the covered share of the title bar, and a `gemini-4-carbon`
   review of exactly that claim. Do not contact the Qubes security team before that.

## 3. How this review was done

Evidence is kept in separate tiers; no tier is presented as another one.

| Tier | What | Where |
|---|---|---|
| Source reading | The six resulting trees, function by function (`handle_map`, `handle_unmap`, `map_vm_window`, `process_xevent_mapnotify`, `process_xevent_reparent`, `x11_error_handler`, `moveresize_vm_window`, `validate_override_redirect`, `force_on_screen`, `do_shm_update`, `update_work_area`, the main loop); xfwm4 4.18.0 (`events.c`, `client.c`, `hints.c`, `workspaces.c`); the four bulletins from `qubes-secpack` | this file; `logs/qsb/` |
| Apply and build | Each file on its stated base in a private clone (base commit ids equal to the GitHub heads), strict `git am --whitespace=error` (no `-3`); 24 builds (6 variants × before/after × production and ASan/UBSan) | `logs/01-apply-trees.log`, `logs/03-build.log` |
| Lab-assisted, real binaries | The real `qubes-guid` on Xvfb 21.1.21 in a Fedora 41 container with a real window manager. The qube side is a simulated GUI agent written for this review (`logs/harness/fq_agent.py`) that speaks the real protocol over the socket vchan; the Xen grant device is emulated by the lane's `p4-fakegnt.c`. 144 runs. | `logs/04-matrix.log`, `logs/05-followup.log`, `logs/07-extra-impact.log`, `logs/09-gadget.log`, `logs/11-final-batch.log`, `logs/runs/` |
| Forced schedule, real binaries | As above, plus: xfwm4 handles its `MapRequest` / `UnmapNotify` / `WM_CHANGE_STATE` events one at a time when the test releases them (`fq_wmgate.so`), and in one variant `qubes-guid` waits once before one `XQueryTree()` (`fq_shim.so`). Nothing is dropped or reordered; only the timing is chosen by the lab. | `logs/05-followup.log`, `logs/11-final-batch.log`, `logs/13-forced-c.log` |
| Lab-only (another dom0 client) | The test script itself reparents or destroys a `qubes-guid` window. A qube cannot do this. | marked "lab-only" everywhere |
| Standalone model | Exhaustive exploration of the map / unmap state machine for one window against an abstract X server and an abstract xfwm4 (`logs/model/p4_model.py`). It was used to find schedules, which were then replayed on the real binaries. A model result alone is never called a reproduction here. | `logs/model/` |
| **Not done** | No live Qubes OS dom0 test (this review may not touch dom0), so the package state of the live lab is **unverified by this review**. KWin and non-reparenting window managers were not tested. `gemini-4-carbon` has not seen F1 or section 8. | |

Environment: AWS host `<aws-lab-host>`, container image `localhost/verify-opus-s4-fc41c` (Fedora 41): gcc 14.3.1,
libX11 1.8.11-1.fc41, libxcb 1.17.0-3.fc41, Xvfb 21.1.21-1.fc41, stock xfwm4 4.18.0-4.fc41, awesome 4.3-15.fc41;
Qubes-patched xfwm4 4.18.0 and i3 4.25.1 from `verify-carbon-p4/prefix-wm` (used read-only). Screen 1280×1024.

Upstream freshness: `git ls-remote https://github.com/QubesOS/qubes-gui-daemon.git` at 23:35 UTC on 5 December
and again at 03:10 UTC on 6 December 2026 gave `main` = `4d8c2519ec` and `release4.3` = `0542143e1b` (= tag
`v4.3.20`), the heads the README names. `qubes-gui-common` (`main` `f8237f662f`, `release4.3` `66b879e36d`)
and `qubes-core-vchan-socket` (`main` `e1da6dacf1`) also matched upstream.

Provenance: the trees this review built from the lab mirror and the tracker files have the same git tree ids
as the lane's tested trees (`main` `c11c9472…`, `r43` `8c3f2ae5…`, `main-upstream` `758e479c…`, `r43-upstream`
`5d44592a…`, `main-v4320-stack` `de9daf18…`, `r43-v4320-stack` `a837196b…`).

## 4. Commit 1/2, item by item

"Checks C…" are the deterministic checks of `logs/harness/sc_icccm.py`; every line of a run log states the
expected and the observed X server state.

| Requested item | What the code does | Verified by | Result |
|---|---|---|---|
| `!XGetWindowAttributes` early return in `handle_map()` | Returns without touching the window. libX11 delivers exactly one error for a destroyed window (`BadWindow` / `X_GetWindowAttributes`, already tolerated); it swallows the `BadDrawable` of the paired `GetGeometry` itself | Source; lab-only: window destroyed before the query (`sc_destroyed.py`, plain and with the `attr` shim) | **Correct.** Before: `qubes-guid` exits on `X_ChangeWindowAttributes`. After: stays connected. (On the stack variants a later `MSG_UNMAP` for that window still exits, in a line that the `h03` prerequisite added — outside P4, see F6.) |
| `win_attr.map_state != IsUnmapped` checked before `map_request_pending \|\| local_frame_winid != None` | A window that is already mapped only gets `is_mapped = 1`: no attribute change, no second `XMapWindow()` | C9: `[MAP(0), UNMAP]` in one write; the window manager maps the window anyway; `qubes-guid` asks the agent to confirm; the agent answers `MAP(1)` | **Correct.** After, on xfwm4 and i3: stays managed 10/10, a later popup works 10/10 (no stuck flag). Before, on xfwm4 (eight runs, seven bases): framed and override-redirect 10/10 — a further way into the P4-01 state that needs neither the minimize flag nor a race. (awesome does not map the window in this sequence.) |
| `attr_serial = XNextRequest(g->display)` as the threshold after the query | On the re-map path a `MapNotify` sent after the query (which saw the window unmapped) clears the flag; an older one does not | Source: the serial of an X event is the last request of the receiving client that the server has processed, and the query's reply fixes the map state at exactly that serial. C6 and C7 with their follow-up popups; 1,040 random sequences with no refused popup caused by a stuck flag | **Correct for what it is meant to do** (it removes the stuck flag on the re-map path). It does not make the flag exact: F2. The normal path still uses the `XMapWindow()` serial; F2 suggests `attr_serial` there too. |
| `(long)(ev->serial - vm_window->map_request_serial) >= 0` in `process_xevent_mapnotify()` | Wrap-safe "the event is not older than the threshold" | Source: both operands are `unsigned long` values in the same widened sequence space; `XNextRequest()` takes the connection back from XCB before it reads the counter, which the `NextRequest()` macro does not | **Correct.** |
| `XQueryTree` parent check | Override-redirect is granted only if the window's parent is the root window at that moment | Source; forced schedule C (`sc_forced.py C`): xfwm4 frames the window while `qubes-guid` waits between the attribute query and the parent query — a moment the flag does not see | **Correct**, and needed: it is the only check that asks the server instead of relying on `qubes-guid`'s own bookkeeping. In schedule C the grant was refused on 3 of 3 builds (`r43-v4320-stack`, `r43-upstream`, `main-v4320-stack`), the window stayed an ordinary framed window, and two later popup requests both gave a popup. |
| `X_QueryTree` `BadWindow` tolerance in `x11_error_handler()` | The error is ignored for non-root windows | Lab-only shim: window destroyed right before `XQueryTree()` | **Works as written but does not achieve its purpose:** `handle_map()` continues and `qubes-guid` exits on the next request. F3. Not a regression. |
| `XWithdrawWindow()` when a minimized (`IconicState`) window is unmapped | `XUnmapWindow()` plus the synthetic `UnmapNotify` to the root window that ICCCM 4.1.4 requires — only when the window was mapped for the qube, no `MapRequest` is pending, it is in a frame and the server says it is unmapped | C4a–C4d on four window managers | **Correct.** Table below. Before: the window stays framed and iconified. One case is still not covered, as before the patch: F5. |
| `ReparentNotify` clears `override_redirect` | When an override-redirect window is reparented into a non-root window, the flag is cleared in place | C13 (lab-only reparent) passes when the window really is in the frame | **NEEDS-CHANGE: F1.** |
| Upstream `#11316` `border-bypass` fix preserved | In all six variants `map_vm_window()` only wraps `XMapWindow()` and stays in front of `do_shm_update()`; on the v4.3.20 bases upstream's own lines are kept, on the old bases the lab's `11316` lines | Source (function bodies compared across the six trees); C2a: a popup mapped with no content has the full border; C2b, C3, C4c | **Preserved** in all six: border complete in every check (for example 360/360, 360/360, 220/220, 220/220 pixels for a 180×110 popup). |

**Window managers and variants covered by the 17 deterministic checks (published patch):** Qubes xfwm4 with
all six variants; stock xfwm4, Qubes i3 and awesome with `r43-v4320-stack`; Qubes i3 and awesome with
`main-v4320-stack`; awesome with `r43-upstream`; Qubes i3 with `r43`. **13 configurations, 17/17 each
(221 checks, 0 failures).** The same checks on unpatched builds: Qubes xfwm4 11/17 or 12/17 on seven bases
(the six bases and plain v4.3.18), awesome 13/17, Qubes i3 15/17 — 50 failed checks in 10 runs. The failing
checks are the withdrawal of a minimized window, the popup after it, the minimized-window sequence, the confirm
sequence, the lab-only reparent check and, on some bases, the back-to-back race.

**ICCCM 4.1.4 transitions observed with the published patch:**

| Transition | xfwm4 (stock and Qubes) | awesome | i3 (Qubes) |
|---|---|---|---|
| Withdrawn → Normal (`MAP(0)`) | framed, viewable, `WM_STATE` 1 | framed, viewable | framed (tiled), viewable |
| Normal → Iconic (minimize flag) | client unmapped inside its frame, `WM_STATE` 3 | same | i3 has no iconic state; stays Normal |
| Iconic → Withdrawn (`MSG_UNMAP`) | `XWithdrawWindow()`: child of the root window, `WM_STATE` 0 | same | Normal → Withdrawn on the real `UnmapNotify` |
| Withdrawn → popup (`MAP(1)`) | on the root window, override-redirect, full border | same | same |
| popup → Withdrawn → Normal (`UNMAP`, `MAP(0)`) | managed again, override-redirect cleared | same | same |

**Seeded random sequences** (`sc_fuzz.py`: `MAP(0)`, `MAP(1)`, `UNMAP`, minimize, fullscreen request and
`CONFIGURE`, partly written back to back; in the "window manager paused" half of the runs the window manager
is also stopped and continued at random points, which is lab assistance):

| Build | Runs | Sequences | Framed + override-redirect at the end | Such samples while running | No decoration at all | Popup without full border | Guard log lines | Sanitizer reports |
|---|---|---|---|---|---|---|---|---|
| published patch: six variants, four window managers | 22 | 1,040 | **0** | **0** | **0** | **0** | 0 | 0 |
| unpatched: v4.3.20 + 5, plain v4.3.20, plain v4.3.18, v4.3.18 + 7; xfwm4, i3, awesome | 8 | 390 | 27 (1 to 7 per run) | 1,385 (34 to 333 per run) | 0 | 0 | – | 0 |
| unpatched plain v4.3.18 and v4.3.20 with `--override-redirect=disabled` (the documented workaround) | 2 | 80 | 0 | 0 | 0 | 0 | – | – |

In 4 of the 1,040 sequences the closing check "after `UNMAP`, a wait and a small `CONFIGURE`, `MAP(1)` gives a
popup" did not give a popup. All four are the case of F5 (the window was still an iconified managed window);
none is a stuck flag. With the workaround no popup is ever granted, as intended (80 of 80 refused).

Sanitizers: 95 of the 144 runs used ASan/UBSan builds; 94 had 0 reports. The one report is the known
`gui-common/double-buffer.c:82` stop of plain upstream code (section 7), not P4.

## 5. Findings on commit 1/2

### F1 (required change) — the `ReparentNotify` guard changes override-redirect of a mapped window in place and can act on an out-of-date event

**The code** (`process_xevent_reparent()`, identical in all six files):

```c
    } else {
        vm_window->local_frame_winid = ev->parent;
        if (vm_window->override_redirect) {
            ...
            vm_window->override_redirect = 0;
            attr.override_redirect = 0;
            XChangeWindowAttributes(g->display, vm_window->local_winid,
                                    CWOverrideRedirect, &attr);
```

**Why this is not safe as written.**

- A window manager looks at `override_redirect` only when it handles a `MapRequest` (or adopts windows at
  start-up). Clearing the flag of a window that is already mapped does not make any window manager frame it.
  This is the rule QSB-072 wrote down for `qubes-guid`: the flag may change only "when the window is not yet
  visible", or when the 90% protection clears it, "in which case the window is unmapped, the flag is cleared,
  and the window is mapped again". The guard adds a third way that follows neither.
- The guard looks only at the event. A `ReparentNotify` says where the window was put *when the event was
  generated*. If the window is a child of the root window again when `qubes-guid` reads the event, the guard
  turns a mapped, unmanaged override-redirect popup into a mapped, unmanaged window that is *not*
  override-redirect. From then on `do_shm_update()` draws no border for it (`border_width = 0` for windows
  without override-redirect: "Window Manager will take care of the frame"), and no window manager frames it.
  The qube repaints its window and the border is gone.
- When the event is current (the window really sits in a frame), clearing in place is harmless, because the
  window manager already manages the window. That is the only case the lane's `S10` check and check C13 of
  this review cover, and there the guard does its job.

**Evidence, three separate tiers.**

1. *Lab-only, deterministic (another dom0 X client does the reparenting; a qube cannot do this).*
   `sc_guard.py`: a mapped popup is reparented into another window and straight back to the root window in one
   flush, so `qubes-guid` reads both events when the window is on the root window again.

   | Build | Popup afterwards | Label-colour border after the qube repaints (top, bottom, left, right) |
   |---|---|---|
   | unpatched (`release4.3` v4.3.20 + 5) | still an override-redirect popup | 480/480, 480/480, 320/320, 320/320 |
   | **published patch**, all six variants on Qubes xfwm4 (`main`, `r43`, `main-v4320-stack`, `r43-v4320-stack` as ASan/UBSan builds, `main-upstream`, `r43-upstream` as production builds); also `r43-v4320-stack` on Qubes i3 | viewable, child of the root window, **not override-redirect, not framed** | **0/480, 0/480, 0/320, 0/320**; qube content 38,400 of 38,400 px |
   | published patch + suggested change | framed by xfwm4 (ordinary managed window) | window-manager frame; no `qubes-guid` border needed |

2. *Forced schedule with qube-only messages, real `qubes-guid` and real Qubes-patched xfwm4 4.18.0.* The
   simulated qube sends nine ordinary messages for one window: `MAP(0)`, minimize, `UNMAP`, `MAP(0)` —
   minimize, `UNMAP`, `MAP(0)`, `UNMAP` — `MAP(1)`. The lab chooses when xfwm4 handles each of its own events
   and lets `qubes-guid` wait once before `XQueryTree()`. Result on **6 of 6 builds** of the published patch
   (all six variants, same build types as above): the window ends viewable on the root window, not
   override-redirect, not framed, `WM_STATE` Withdrawn, **0 label-colour border pixels on all four sides,
   38,400 of 38,400 pixels qube content**; the guard's log line appears once. Verbatim (`logs/runs/S-r43-v4320-stack-post-asan-B/run.log`; long lines
   shortened with `…`, four explanatory lines left out):

   ```text
   1-4  qube sends MAP(0), minimize, UNMAP, MAP(0) in one write (xfwm4 has handled nothing yet)
        xfwm4 holds: MapRequest | window: unmapped ovr=0 on-root 240x160 root+300+300 wm_state=None
      xfwm4 handled MapRequest               -> window: viewable ovr=0 framed(frame 250x194+515+415) … wm_state=1 | xfwm4 now holds: WM_CHANGE_STATE
      xfwm4 handled WM_CHANGE_STATE          -> window: unmapped ovr=0 framed(frame 250x194+515+415) … wm_state=3 | xfwm4 now holds: MapRequest
   9-12 qube sends minimize, UNMAP, MAP(0), UNMAP in one write (MapRequest #2 still held by xfwm4)
      xfwm4 handled MapRequest               -> window: viewable ovr=0 framed(frame 250x194+515+415) … wm_state=1 | xfwm4 now holds: UnmapNotify
      xfwm4 handled UnmapNotify              -> window: viewable ovr=0 framed(frame 250x194+515+415) … wm_state=1 | xfwm4 now holds: WM_CHANGE_STATE
      xfwm4 handled WM_CHANGE_STATE          -> window: unmapped ovr=0 framed(frame 250x194+515+415) … wm_state=3 | xfwm4 now holds: UnmapNotify(synthetic)
      xfwm4 handled UnmapNotify(synthetic)   -> window: unmapped ovr=0 on-root 240x160 root+515+415 wm_state=0 | xfwm4 now holds: MapRequest
   21   qube sends MAP(1); qubes-guid is made to wait right before XQueryTree()
        qubes-guid waiting before XQueryTree: True
      xfwm4 handled MapRequest               -> window: viewable ovr=0 framed(frame 250x194+515+415) … wm_state=1 | xfwm4 now holds: UnmapNotify
      xfwm4 handled UnmapNotify              -> window: unmapped ovr=0 on-root 240x160 root+515+415 wm_state=0 | xfwm4 now holds: None
   21+  qubes-guid continued (XQueryTree, then its queued X events); window: viewable ovr=0 on-root 240x160 root+515+415 wm_state=0
   end  final: viewable ovr=0 on-root 240x160 root+515+415 wm_state=0 | label-colour border top=0/480 bottom=0/480 left=0/320 right=0/320 | qube content pixels 38400/38400
   FORCED RESULT variant=B schedule_as_expected=True final_bad1=False final_borderless_unmanaged=True
   qubes-guid log: ReparentNotify guard lines ("Cleared override_redirect ..."): 1
   ```

   With the suggested change the same forced schedule ends as
   `viewable ovr=0 framed(frame 250x194+515+415) … wm_state=1` (`final_borderless_unmanaged=False`).
   Screenshots: `logs/runs/S-*-B/final.png`.

3. *No lab help.* The same nine-message pattern with random gaps of 0–16 ms between the three writes and a
   free-running window manager (`sc_gadget.py`): 750 attempts on five builds of the published patch (Qubes
   xfwm4 on four, stock xfwm4 on one). 705 ended as an ordinary framed window, 38 as an ordinary popup with
   the full border, 7 not viewable. **0 undecorated windows, 0 framed override-redirect windows; the guard
   never fired.** So the state was **not** reached without lab help in this review.

**How to read this.** It is not an unassisted reproduction. The forced schedule needs two things to coincide:
`qubes-guid` must handle the second group of messages after xfwm4 has iconified the window and before xfwm4
handles the older `MapRequest` (F2 explains why that matters), and xfwm4 must frame and unframe the window
once more while the `ReparentNotify` of that framing is still unread by `qubes-guid` at the moment
override-redirect is granted. The lab forced the first by holding xfwm4's events and the second by letting
`qubes-guid` wait once. This review did not try to build a qube-only sequence beyond the random-gap test in
tier 3 (for example one that keeps the window manager and `qubes-guid` busy with other windows), so it cannot
say that the state is unreachable without lab help. A failed attempt leaves an ordinary window.

The reason to change it anyway: the end state has no enforced decoration at all, which is worse than the
state the patch removes, and it exists only because the new "second line of defence" does not follow the
existing rule for changing this flag. A security patch should not add that, however unlikely the timing.

**Suggested change (tested).** In the guard, do what `moveresize_vm_window(…, true)` already does when the
90% rule clears the flag: `XUnmapWindow()` if `is_mapped`, clear the attribute, `map_vm_window()` if
`is_mapped`. The window manager then frames the window whether the event was current or out of date. This
needs `map_vm_window()` to be defined before `process_xevent_reparent()`. Full diff:
`logs/candidate/fable-suggested-followup-on-r43-v4320-stack.diff` (29 lines added, 14 removed; a suggestion
for the patch author, deliberately not placed in the tracker). Checks of the suggestion on
`release4.3` v4.3.20 + 5: production and ASan/UBSan builds with 0 warnings; 17/17 deterministic checks on
Qubes xfwm4 (both builds), Qubes i3 and awesome; 100 random sequences (Qubes xfwm4 and awesome, window manager
paused at random points) with 0 bad states; `_NET_WORKAREA` checks 12/12; the lab-only reparent check and the
forced schedule both end as a framed window; 120 unassisted attempts of the nine-message pattern with 0
undecorated and 0 framed override-redirect windows. It was tested on this one base only. An alternative that
also removes the state in the model is to call `XQueryTree()` in the guard and act only when the window really
is not a child of the root window; that variant was not built.

### F2 (note, with an optional change) — `map_request_pending` is one flag for possibly several outstanding `MapRequest`s

The flag is cleared by the first `MapNotify` whose serial is at or after the threshold. When two `MapRequest`s
of `qubes-guid` are outstanding (`MAP(0)`, `UNMAP`, `MAP(0)` back to back), the window manager's map for the
first one already satisfies the threshold of the second, so the flag is clear while the second `MapRequest` is
still queued at the window manager. Normally that is harmless: xfwm4 treats a `MapRequest` for a client that
is already visible as a no-op. It matters when the client is not visible at that moment — a qube can ask for
that with the minimize flag (`MSG_WINDOW_FLAGS` → `XIconifyWindow()`) — because xfwm4 then maps the window
again when it gets to the queued `MapRequest` (`handleMapRequest()` → `clientShow()`, xfwm4 4.18.0
`events.c:1133-1176`).

- *Forced schedule, real binaries, variant A (xfwm4 single-stepped, `qubes-guid` not paused), 3 of 3 builds
  (`r43-v4320-stack`, `r43-upstream`, `main-v4320-stack`):* `qubes-guid` used `XWithdrawWindow()` — which it
  does only when the flag is clear — while its second `MapRequest` was still unhandled, and later **granted
  override-redirect while its third `MapRequest` was still queued**. xfwm4 then declined to frame the
  override-redirect window (`clientFrame()` reads the attribute under a server grab), so the end state was an
  ordinary popup with the full border (480/480, 480/480, 320/320, 320/320). No harm on xfwm4 by itself.
- *Forced schedule C, real binaries, 3 of 3 builds:* when xfwm4 handled that queued `MapRequest` one step
  earlier, between the attribute query and the parent query of `handle_map()`, the parent check saw the frame
  and refused override-redirect. The window stayed an ordinary framed window.
- *Model only:* in the same situation the window manager can also frame the window between the parent check
  and `XChangeWindowAttributes()`. The grant then lands on a framed window for a moment and the guard corrects
  it; this is the case the guard was written for, and the model run without the guard ends in the framed
  override-redirect state. On the normal path of `handle_map()` the flag can also stay set after such a
  schedule (the threshold there is the `XMapWindow()` serial, and the window was already mapped for the older
  `MapRequest`). Without the minimize message the model finds none of this in sequences of up to 12 messages.

Consequence: the flag is a good first filter, not a proof that no `MapRequest` is pending. Either threshold
(`attr_serial` or the `XMapWindow()` serial) has this property; it comes from using one flag for several
requests. The parent check and the guard are what the safety of the grant finally rests on, which is why F1
matters. Options, none of them required:

- leave the code as it is and say in the comment that the flag is a filter, not a guarantee;
- use `attr_serial` as the threshold on the normal path of `handle_map()` too. In the model this removes the
  stuck flag, at the price of the same early clearing that the re-map path already accepts. It is in the
  suggested diff, passed the same checks, and can be dropped from it without affecting F1;
- take a server grab around `XQueryTree()` → `XChangeWindowAttributes()` → `XMapWindow()` on the grant path,
  so that no window manager can frame the window between the check and the change (not built or tested).

### F3 (note) — tolerating `BadWindow` from `XQueryTree()` does not keep `qubes-guid` alive

When the window is destroyed between `XGetWindowAttributes()` and `XQueryTree()`, the error is ignored,
`window_parent_is_root()` returns false, and `handle_map()` goes on to `XChangeWindowAttributes()`, whose
`BadWindow` is fatal. Lab-only shim on `r43-upstream` (production build) and `r43-v4320-stack` (ASan):
`qubes-guid` exits, last X error `Major opcode: 2 (X_ChangeWindowAttributes)`. Unpatched code exits at the same
request, so this is not a regression, but the README's "fix 3" and the commit message read as if the case
were handled. Either return from `handle_map()` when `XQueryTree()` fails, or say that only the
`XGetWindowAttributes()` leg is covered. Only another dom0 client can destroy the window.

### F4 (nit) — two existing comments are separated from their functions

`map_vm_window()` was inserted between the comment "fix position of docked tray icon…" and
`fix_docked_xy()`; `window_parent_is_root()` and `handle_unmap()` were inserted between the comment "handle VM
message: MSG_MAP" and `handle_map()`. The suggested diff puts both comments back.

### F5 (note, behaviour not made worse) — a minimize request directly followed by `UNMAP` can still leave an iconified managed window

Two shapes were seen: `[MAP(0), minimize, UNMAP]` in one write, and `[minimize, UNMAP]` on a mapped window
while the window manager is slow. In both, `MSG_UNMAP` is handled before the window manager has acted on the
minimize request, so `handle_unmap()` uses plain `XUnmapWindow()`; xfwm4 then iconifies the window and treats
the unmap as its own. The window stays framed and iconified (in the taskbar) although the qube has unmapped
it, until the qube maps it again. The unpatched code does the same and, in addition, lets the next `MAP(1)`
make it override-redirect inside the frame. With the patch the next `MAP(1)` maps it as a managed window (seen
4 times in 1,040 random sequences). Fail-closed and recoverable; a possible later improvement is to withdraw
in the "WM tried to map, revert" branch of `process_xevent_mapnotify()`.

### F6 (note, outside P4) — on the stack variants `MSG_UNMAP` for a window destroyed by another dom0 client is fatal

The `h03` prerequisite added `XDeleteProperty(…, g->frame_extents)` after the unmap; `BadWindow` for
`X_DeleteProperty` is not on the tolerated list (`X_UnmapWindow` is). Lab-only: `r43-v4320-stack` exits there,
`r43-upstream` (no `h03`) does not. P4 only passes this line through as context.

## 6. Commit 2/2 — `_NET_WORKAREA` (PASS)

| Requested item | Finding |
|---|---|
| `work_area_items = (current_desktop + 1UL) * desktop_coordinates_size` integer bounds | `current_desktop` is a `uint32_t` that was just checked against `max_display_width` (2^20; a larger value still ends in the existing "Absurd current desktop" exit). The product is at most (2^20 + 1) × 4 = 4,194,308: no overflow with a 32-bit or a 64-bit `unsigned long`, and it fits the `long long_length` parameter. In the X server `4 * longLength` is at most 16,777,232, far from overflow; libX11 rejects replies with `nItems >= INT_MAX >> 4`, far above this. |
| Offset 0 | The server returns `BadValue` only when the offset lies past the end of the property; with offset 0 that cannot happen. This removes the fatal path. |
| `nitems == work_area_items` | Exactly the entries 0 … current desktop were returned, so `work_area = scratch + current_desktop * 4` and `work_area[0..3]` are inside the returned array. A shorter property, a wrong format, or a wrong type (the server then returns 0 items) all take the existing "Invalid _NET_WORKAREA … Using old values" path. A longer property is fine: only the first `work_area_items` items are requested. |
| `XFree(scratch)` on every path | First property: freed after the desktop number is copied (or the process exits). Second property: `ret != Success` exits; property absent (`act_fmt == 0`) – libX11 leaves the pointer `NULL`, nothing to free; invalid – `XFree()` then `goto`; value above the limit and the normal case – both fall through to the final `XFree()`. `work_area` points into `scratch` and is not used after that `XFree()`. No path leaks or double-frees. |

Checked on the real binary without a window manager (the test plays the dom0 client that sets the two root
properties; the work area that `qubes-guid` really uses is read off the position it forces on a popup that
asks for (0,0)); `sc_workarea.py`, all six patched variants, 12/12 each:

| Check | Published patch (six variants) | Unpatched (six bases) |
|---|---|---|
| W1 one entry `[100,200,800,600]`, desktop 0 → popup at (100,200) | PASS | PASS |
| W2 three different entries, desktop 1 → (10,20); desktop 2 → (30,40); desktop 0 → (0,0) | PASS ×3 | PASS ×3 |
| W10 4,001 entries, desktop 4,000 → (200,50), the 4,001st entry | PASS | PASS |
| W4 desktop 1 with one entry (offset = length, no X error) → old values kept | PASS | PASS |
| W5 `_NET_WORKAREA` with format 16; with type `ATOM` → old values kept | PASS ×2 | PASS ×2 |
| W9 width 2^21 → old values kept | PASS | PASS |
| W8 no `_NET_WORKAREA` → whole root window | PASS | PASS |
| W6 desktop 2^20 with one entry | **stays alive**, old values | **exits** (`BadValue`, `X_GetProperty`) |
| W3 desktop 2 with one entry (the published P4-02 case) | **stays alive**, old values | **exits** (`BadValue`, `X_GetProperty`); run separately on `r43-v4320-stack` and `r43-upstream`, because the unpatched binary already exits at W6 |
| W7 desktop 2^20 + 1 | exits ("Absurd current desktop") – existing behaviour, unchanged | same |

A LeakSanitizer run (`detect_leaks=1`) of the patched `r43-v4320-stack` build through W1–W10, W6 and W7
reported only two libconfig allocations made in `parse_config()` (75 bytes, unrelated to P4); no reported
frame names `update_work_area` or `XGetWindowProperty`. No ASan or UBSan report in any `_NET_WORKAREA` run.

Scope, as the README says: no qube can create the mismatch, and xfwm4 4.18.0 does not publish it
(`workspaceSetCount()`, `workspaces.c:444-459`, moves the current desktop before it shortens `_NET_WORKAREA`).
The cost of the change is that each root-window property change now reads (current desktop + 1) × 4 values
instead of 4, which is negligible for real desktop counts. "No security impact demonstrated" is the right label.

## 7. The six files

Same checks for every file: strict `git am --whitespace=error` on the stated base in a private clone;
`git diff --check` clean; both commits keep the author and the `Co-authored-by: sisyphus-dev-ai` trailer; tree
id equal to the lane's tested tree; production build (upstream `-Wall -Wextra -Werror … -Werror=missing-prototypes`
plus Fedora 41 `%{optflags}`) and ASan/UBSan build with 0 warnings and `-Wall -Wextra -Werror` on 7/7 compile
commands, before and after.

| File (sha256, first 12) | Base used here | Apply | Builds | Deterministic checks (after) | `_NET_WORKAREA` (after) | Random sequences (after) | Commit 1/2 | Commit 2/2 | File |
|---|---|---|---|---|---|---|---|---|---|
| `…-p4-main.patch` (`f3e1dda91b46`) | `main` @ `9d1dc9648e` + 7 verified patches | OK | 0 warnings | Qubes xfwm4 17/17 | 12/12 | 80, 0 bad | NEEDS-CHANGE | PASS | **NEEDS-CHANGE** |
| `…-p4-r43.patch` (`021b89019622`) | `release4.3` @ `1fec627cf1` + 7 | OK | 0 warnings | Qubes xfwm4 17/17, Qubes i3 17/17 | 12/12 | 80, 0 bad | NEEDS-CHANGE | PASS | **NEEDS-CHANGE** |
| `…-p4-main-upstream.patch` (`b081ba39a010`) | `origin/main` @ `4d8c2519ec` | OK | 0 warnings | Qubes xfwm4 17/17 (production build) | 12/12 | 80, 0 bad | NEEDS-CHANGE | PASS | **NEEDS-CHANGE** |
| `…-p4-r43-upstream.patch` (`c698b7a4df68`) | `origin/release4.3` @ `0542143e1b` (= `v4.3.20`) | OK | 0 warnings | Qubes xfwm4 17/17, awesome 17/17 (production build) | 12/12 | 80, 0 bad | NEEDS-CHANGE | PASS | **NEEDS-CHANGE** |
| `…-p4-main-v4320-stack.patch` (`460d365baf79`) | `4d8c2519ec` + 5 verified patches | OK | 0 warnings | Qubes xfwm4, Qubes i3, awesome 17/17 each | 12/12 | 240, 0 bad | NEEDS-CHANGE | PASS | **NEEDS-CHANGE** |
| `…-p4-r43-v4320-stack.patch` (`fffa2783d805`) | `0542143e1b` + 5 | OK | 0 warnings | Qubes xfwm4, stock xfwm4, Qubes i3, awesome 17/17 each | 12/12 | 480, 0 bad | NEEDS-CHANGE | PASS | **NEEDS-CHANGE** |

Notes per group:

- **`-upstream` files (plain v4.3.20 heads).** The rebase kept upstream's `border-bypass` lines and only
  replaced `XMapWindow()` by `map_vm_window()`; the border check C2a passes. As the README says, plain upstream
  ASan/UBSan builds cannot be used for functional runs: the patched `r43-upstream` ASan/UBSan build stopped
  at the first vchan write with `gui-common/double-buffer.c:82:5: runtime error: null pointer passed as
  argument 2` (exit code 98) — the bug that the verified `11326e` patch fixes, present without P4. The
  functional runs of these two files therefore used production builds.
- **`-v4320-stack` files.** The one context difference to the `-upstream` files is the `h03` line
  `XDeleteProperty(…, g->frame_extents)` after `handle_unmap()`; order and semantics are as on the tested base.
- **Files for the old base (`main`, `r43`).** `handle_map()` differs from the v4.3.20 variants only in the
  lab's own `11316` lines (comment wording and where `XFlush()` sits); the P4 lines are the same.
- The patched function bodies of `x11_error_handler`, `update_work_area`, `process_xevent_reparent`,
  `map_vm_window`, `window_parent_is_root` and `handle_unmap` are identical in all six trees.
- F1 was observed directly on each of the six files: the lab-only reparent check and the forced schedule
  both end with 0 border pixels on all four sides on every variant (section 5).

## 8. Qubes threat model and QSB placement

### 8.1 What the four bulletins were issued for

Read from `QubesOS/qubes-secpack` (`main`, fetched 5 December 2026; copies and checksums in `logs/qsb/`).

| Bulletin | Who attacks | What went wrong | Which enforced indicator was lost |
|---|---|---|---|
| QSB-072 (2021), "Inconsistent handling of the override-redirect flag" | a malicious qube | "the window manager and GUI daemon do not agree on the override-redirect flag state, leading to neither of them imposing the appropriate constraints" | "a window that has no such colored frame"; also "bypassing limits normally imposed on windows with the override-redirect flag" (the 90% rule) |
| QSB-073 (2021), "Race condition when setting override-redirect flag" | a malicious application in a qube | "some window managers get confused if the override-redirect flag is set shortly before making the window visible" | "Hiding all four sides is prevented by another constraint (forbidding a override-redirect window from covering more than 90% of the screen), but hiding some sides is possible. The issue is known to affect XFCE and KDE." |
| QSB-104 (2024), second bug | a compromised qube or application | wrong icon conversion in `libwnck3` | taskbar icon colour only; "does not affect other window decorations (i.e., window borders, title bars, or icons in title bars)" |
| QSB-105 (2024) | a compromised HVM stubdomain | GUI daemon of the stubdomain not told to set the KDE properties | title prefix and border colour under KDE only (not installed by default); icons still correct |

What this says about the bar: the attacker is always a compromised qube acting through the GUI protocol; the
protected asset is the decoration that dom0 enforces (border colour, title bar with the `[name]` prefix, icon
colour); a bulletin was issued when a qube could remove or alter *part* of it (some border sides; taskbar
icons only; one non-default desktop); and no bulletin needed proof that a user was actually deceived.

### 8.2 Where P4-01 sits

P4-01 has the same cause as QSB-072 (daemon and window manager disagree about override-redirect, so the window
gets the constraints of neither) and the same kind of trigger as QSB-073 (the flag is set shortly before the
window becomes visible to the window manager). The attacker is a compromised qube, the configuration is the
default one (xfwm4, `gui-override-redirect` not disabled), and no user action is needed. So P4-01 is **inside
the Qubes GUI threat model**; the folder name "outside threat model" does not describe it, and advisory 47
already says so. Whether it is a bulletin-class issue depends on one thing only: **which enforced indicator a
qube can actually remove with it.**

### 8.3 What a qube can remove — measured in this review (lab-assisted, not live)

Method (`sc_impact.py`): real `qubes-guid`, Xvfb 1280×1024, xfwm4 4.18.0 with the compositor off, simulated
agent. The agent creates a normal 400×300 window, minimizes it, sends `MSG_UNMAP`, then `MAP(0)`, `UNMAP`,
`MAP(1)` in one write, then `MSG_CONFIGURE` to (0,0) with size 800×600 (larger than the window's frame, 36.6%
of the screen, far below the 90% rule), and repaints. A screenshot of the *screen* is then counted: pixels of
the label colour in the 2-pixel strips along the four edges of the visible part of the qube window, and the
share of the window manager's title band that shows qube-controlled pixels. The top panel is simulated by a
dock window with a 31-pixel top strut; the title bar of this theme is 29 pixels high.

| Unpatched code | Top strut | Client position in its frame | Border pixels visible: top, bottom, left, right | Title band covered by qube pixels | Runs |
|---|---|---|---|---|---|
| **plain upstream** v4.3.18, v4.3.20 (`release4.3`) and `main` | none | (−5, −29) | **0/820, 0/820, 0/668, 0/668** | **99.9%** (11,874 of 11,890 px; the rest are the frame's rounded corners) | 5 (Qubes xfwm4 ×3, stock xfwm4 ×2) |
| **plain upstream**, same three | 31 px | (−5, +2) | 816/820, **0/820, 2/664, 2/664** | **93.1%** | 4 (Qubes xfwm4 ×3, stock ×1) |
| lab stack (with `h03`): v4.3.18 + 7, v4.3.20 + 5 | none | (0, 0) | 808/820, **3/820**, 661/668, **0/668** | 99.9% | 3 (Qubes xfwm4) |
| lab stack (with `h03`): v4.3.20 + 5, `main` and `release4.3` | 31 px | (0, +31) | 820/820, **3/820**, 605/606, **4/606** | 0% | 2 (Qubes xfwm4) |
| published patch (`r43-v4320-stack`, `r43-upstream`, `main-upstream`) | none and 31 px | – | state not reached: the window is an ordinary framed window, override-redirect 0 | 0% | 5 |

Further observations from the same runs:

- **How reliable the trigger is.** On xfwm4 the framed override-redirect state was reached in 14 of 15 runs of
  this sequence on unpatched builds. In one run (plain v4.3.20, Qubes xfwm4) the window manager was faster
  and the window ended unmapped and withdrawn. "Reliable" is accurate; "100% deterministic" is not.
- **When the client is not larger than its frame** (400×300), the lab stack without a strut shows the border
  on all four sides (794/800, 800/800, 594/600, 600/600) with 97.5% of the title band covered. That is the
  geometry behind "the border stays visible on all four sides". On plain upstream the same step already hides
  the top and left sides (4/790, 790/790, 4/542, 542/542).
- **Why plain upstream differs from the lab stack.** In v4.3.18, v4.3.20 and `main`, `moveresize_vm_window()`
  subtracts the left and top values of `_NET_FRAME_EXTENTS` from the position whenever that property exists,
  also for an override-redirect window; the window manager's property is still on the window, and the
  coordinates given to `XMoveResizeWindow()` are relative to the frame. `force_on_screen()` only clamps the
  stored position to the work area as if it were a screen position. A request for (0,0) therefore puts the
  client at (−left, `work_y` − top) inside its frame. The lab's `h03` patch stopped that subtraction for
  override-redirect windows, which is why the lab stack shows (0, `work_y`).
- **The 90% excess alone hides nothing.** After a fullscreen request (which `qubes-guid` turns into
  "maximize") the framed override-redirect window is 97.6–97.7% of the work area, but it sits below the title
  bar with its border complete (2,560/2,560, 2,560/2,560, 2,000/2,000, 2,000/2,000). The next `MSG_CONFIGURE`
  from the qube at that size makes the 90% rule clear the flag again. One run on plain v4.3.20 without a strut
  then showed a window of 89.9% of the screen whose top border was hidden (8/2,560) and whose title band was
  100% covered.
- **awesome and i3.** With this sequence on awesome 4.3 the state is reached but the frame stays unmapped, so
  nothing is visible (2 runs). On Qubes i3 this sequence does not reach the state (i3 does not iconify); the
  back-to-back race reached it once in 20 attempts and once in 60 lab-assisted random sequences. What it looks
  like on these two was not measured here.
- **The documented workaround.** With `qubes-guid --override-redirect=disabled` on unpatched plain v4.3.18
  and v4.3.20 the sequence gives an ordinary framed window (1 run) and 80 random sequences give 0 bad states.
  (The `qvm-features` plumbing that sets this option was not checked here.)

### 8.4 The two statements this review was asked to take as given

1. *"The qube's 2-pixel border remains visible on all four sides."* True for one case: a build that contains
   the lab's `h03` prerequisite and a client no larger than its frame. Not true otherwise: with `h03`, a
   client larger than its frame loses the right and bottom sides (3/820, 0/668 above); on plain upstream code
   three sides are hidden with a 31-pixel top strut and all four without one.
2. *"The title bar is covered whenever `work_y < 24`."* That condition also belongs to builds with `h03`. On
   plain upstream the client lands `work_y` − (title height) below the top of the frame, so with a 31-pixel
   top strut and a 29-pixel title bar 93.1% of the title band was covered.

**The live trace does not contradict this, because it did not measure it.** Trace 39 used
`qubes-guid.pre-p4` as the "before" binary. That binary is v4.3.18 plus the lab's prerequisites, not the stock
package: it contains the strings `xfce4-screensaver` and `kscreenlocker_greet`, which only the lab's `s4`
patch adds, and five `XDeleteProperty` call sites like this review's build of v4.3.18 + 7, where plain v4.3.18
has three (`strings` and `objdump` observations, not a live test). So it includes `h03`. All 20 trial lines
of the trace say `covers_titlebar=0`; in the 7 lines with the framed override-redirect state the client is at
`+0+31`, below the title bar. Its `border_px=0xcc0000` is one 2×2 block read from the client window's own
corner (`XGetImage(win, 0, 0, 2, 2)` in `dom0_x11_check.c`), not a count of what is on screen.

For the real desktop the source predicts, from the numbers in trace 39 (frame left 4, title 24, `work_y` 31):
client at (−4, +7), i.e. the upper 7 of the 24 title-bar rows stay and the rest of the title bar is covered;
the left border side is clipped in any case, the right and bottom sides once the client is larger than its
frame. **That is a prediction from the source, not a measurement.**

### 8.5 Placement

**P4-01 stays in `advisories/02-outside-threat-model-worth-fixing/` for now. It should be described there as
a QSB candidate of the QSB-072 / QSB-073 kind, not as a borderline GUI hardening fix. It belongs in
`advisories/01-in-qubes-threat-model-qsb/` as soon as the two gaps below are closed.**

Reasons, in order:

- *If the facts were as the task states them* — the full border visible on all four sides, the window's own
  title bar covered where `work_y < 24`, the 90% size rule exceeded — the window would still show its true
  colour on every side, would still be placed inside the work area and managed by the window manager (it can
  be closed and keeps its taskbar entry), and would cover no panel. What is lost is the `[name]` text of its
  own title bar and the size limit of a popup. That is less than what QSB-073 describes (border sides hidden),
  and keeping it in `02` as a hardening item would be defensible.
- *The lab facts of 8.3 are different.* On plain upstream code a qube can hide three or all four sides of the
  border and cover 90–100% of the title band. QSB-073 was issued for "hiding some sides is possible" on XFCE,
  and QSB-072 for a window without the coloured frame. On those facts P4-01 is a bulletin-class issue, and
  folder `01` with MEDIUM is the fitting place (MEDIUM rather than HIGH: with the default top panel a strip of
  the true colour is predicted to remain at the top, the window manager still manages the window, and a
  per-qube workaround exists).
- *The repository's bar for `01` is not met yet.* That folder requires demonstrated real-world impact in a
  common installation and a passed hostile review by both `claude-fable-5-2` and `gemini-4-carbon`; the claim
  bar requires a live before/after trace or exact verification steps for exactly what is claimed. Today the
  only live trace shows the framed override-redirect state and the 90% excess on a lab-patched binary with
  `covers_titlebar=0`; the decoration loss on stock code is shown on Xvfb with a simulated agent, by this one
  review. Publishing it as a QSB now would state impact beyond what was demonstrated on Qubes OS.

**What closes the gaps:**

1. A live trace on the lab's Qubes OS 4.3.2 dom0, display `:0`, default Xfce with its top panel, in which the
   "before" binary is the **stock package** `/usr/bin/qubes-guid` (record `rpm -q qubes-gui-daemon` and the
   sha256; v4.3.18 from `current`, and v4.3.20 from `security-testing` if installed) and the "after" binary is
   the same source plus the revised series. Sequence as in 8.3. Observable, from a screenshot of the screen:
   label-colour pixels on each of the four edges of the visible qube window, and the share of the title bar
   that shows qube pixels. Expected before, if the source prediction holds: three sides at or near 0, most of
   the title bar covered. Expected after: an ordinary framed window.
2. A `gemini-4-carbon` hostile review of that trace and of the wording of the claim.

If the live trace shows the full border and an untouched title bar on the stock binary, the prediction is
wrong, this section must be retracted visibly, and the advisory stays in `02`. Until both gaps are closed, do
not contact the Qubes security team about P4-01.

**P4-02** stays in `02` with "no security impact demonstrated". This review agrees: no qube can create the
property mismatch.

## 9. Statements in the published texts that should be corrected

In `p4-gui-x11/README.md` and in advisory `47-MEDIUM-gui-daemon-icccm-titlebar-hide-race-and-workarea-crash.md`:

| # | Published statement | What this review found | Suggested wording |
|---|---|---|---|
| 1 | The 2-pixel border "stays visible" / "stays drawn … in every case" | Section 8.3: with a client larger than its frame, sides are clipped by the frame — two sides on the lab stack, three or four on plain upstream. `qubes-guid` still draws the border into the window; what is outside the frame is not on screen. | "is still drawn into the window, but the frame clips the window; in the lab, up to all four sides were not visible on plain upstream code" — and mark it lab-assisted |
| 2 | Title bar "100% covered … on any display or workspace where `work_y < 24`" | The condition describes builds with the lab's `h03` patch. On plain upstream the client lands `work_y` − (title height) below the frame top (section 8.3). | state both cases, or state the plain-upstream case only |
| 3 | "…including secondary monitors in multi-monitor setups" | Not supported. xfwm4 publishes one `_NET_WORKAREA` rectangle for the whole X screen (`hints.c:578-599`), computed from struts on the primary monitor (`workspaceUpdateArea()`, `workspaces.c:523`), and `qubes-guid` applies it to a position that is relative to the frame. Which monitor the window is on makes no difference. No multi-monitor run exists. | remove, or replace by the tested condition ("when `_NET_WORKAREA` has no top margin") |
| 4 | "…Qubes-patched i3, and awesome (`work_y=0`) … 100% hiding the titlebar" | Not reproduced here: on awesome the minimized-window sequence leaves the frame unmapped (nothing visible); on i3 that sequence does not reach the state. Other sequences were not looked at on screen. | keep only what the cited runs measured, with their run names |
| 5 | Trace 39 is described as the unpatched behaviour; "`work_y=31` clamps `client=+0+31` below Xfwm4's 24 px titlebar" | The "before" binary is v4.3.18 + the lab prerequisites including `h03` (section 8.4). The sentence is true for that binary only. `border_px` is one corner sample of the window, not a screen measurement. | say which binary was used; do not present the trace as the behaviour of the stock package |
| 6 | The minimized-window sequence is "100% deterministic (`5/5`, zero-race)" | 14 of 15 here; one run ended with the window withdrawn. | "reliable (5/5 and 14/15 in two lab setups)" |
| 7 | README "fix 3": `BadWindow` from `XQueryTree()` is ignored | True, but `qubes-guid` then exits on the next request (F3). | "only the `XGetWindowAttributes()` failure is survived", or fix as in F3 |
| 8 | "`claude-fable-5-2` hostile review of P4 … remains incomplete" | Completed by this file: commit 1/2 NEEDS-CHANGE (F1), commit 2/2 PASS. | record that result; do not write "Fable PASS" for commit 1/2 before F1 is fixed and re-checked |
| 9 | Classification row of advisory 47: "does not impersonate another qube" | Correct as far as tested. But with no visible border and a covered title bar (section 8.3) nothing on the window says which qube it belongs to. | add the lab result of 8.3 and the pointer to the open live check |

Statements this review checked and found accurate: the six files have identical `+`/`-` lines; each applies
with strict `git am` on its stated base and gives the tested tree; all builds are warning-free; the unpatched
v4.3.20 heads still show both P4-01 effects and the P4-02 exit; plain upstream ASan/UBSan builds stop in
`double-buffer.c:82`; the upstream heads are unchanged since the README was written.

## 10. Limits of this review

- **No live Qubes OS test.** Every functional result is from Xvfb 21.1.21 in a Fedora 41 container with a
  simulated GUI agent and an emulated grant device, one 1280×1024 screen, xfwm4 with the compositor off, the
  default xfwm4 theme (29-pixel title bar; the lab dom0 shows 24) and a simulated panel strut. Whether the
  live dom0 has the current `latest` + `security-testing` packages was not checked by this review.
- **F1 was reached only with lab help** (a forced schedule, or another X client). 870 unassisted attempts
  with random gaps did not reach it (750 on the published patch, 120 on the suggested change). No tuned
  qube-only timing attack was attempted, so "not reachable in practice" is not shown either.
- **The model is an abstraction** of one window, with xfwm4 modelled from its 4.18.0 source and other window
  managers only approximated. It found the schedules; it proves nothing about the binaries by itself.
- **Rates come from single runs** of 5 to 150 attempts in one setup. Read them as "reproducible", not as
  probabilities.
- **The suggested follow-up diff** was built and tested on one base only (`release4.3` v4.3.20 + 5).
- **Not tested:** KWin, non-reparenting window managers, more than one monitor, an active compositor, HiDPI
  scaling, docked (tray) windows, a restart of the window manager while windows are mapped.
- **One reviewer.** `gemini-4-carbon` has not reviewed F1, the suggested change or section 8.

## 11. Files of this review

All below `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/verify-fable-p4-v2/logs/` (about 115 MB).

| Path | Content |
|---|---|
| `01-apply-trees.sh`, `.log` | the six bases rebuilt from a private mirror clone; strict `git am` of each published file |
| `02-export-src.sh`, `03-build-in-container.sh`, `03-build.log` | 24 builds, warning counts, compile-flag check |
| `04-matrix.sh`, `.log` | deterministic checks, `_NET_WORKAREA` checks, destroyed-window checks, random sequences, first on-screen measurements |
| `05-followup.sh`, `.log`; `05-build-cand.sh` | forced schedules, lab-only reparent check, build and checks of the suggested change |
| `07-extra-impact.sh`, `.log`; `07-build-v4318.sh` | plain v4.3.18 and v4.3.20: on-screen measurements before and after |
| `09-gadget.sh`, `.log` | the nine-message pattern without lab help (750 attempts) |
| `11-final-batch.sh`, `.log` | F1 on the remaining variants; the `--override-redirect=disabled` workaround |
| `13-forced-c.sh`, `.log` | forced schedule C: the parent check when the window is framed between the two queries |
| `12-summarize.py`, `.log` | recount of the numbers quoted in this file from `runs/*/run.log` |
| `06-…`, `08-…`, `10-…sh` | wait-and-start helpers for the batches above |
| `harness/fq_agent.py`, `fq_x.py`, `fq_env.sh`, `run1.sh`, `i3-min.conf` | simulated agent, X inspection helpers, container environment |
| `harness/sc_icccm.py`, `sc_fuzz.py`, `sc_workarea.py`, `sc_impact.py`, `sc_destroyed.py`, `sc_guard.py`, `sc_forced.py`, `sc_gadget.py` | the scenarios |
| `harness/fq_wmgate.c`, `fq_shim.c` | lab-only `LD_PRELOAD` shims (single-stepping xfwm4; pausing or destroying in `qubes-guid`) |
| `runs/<label>/` | per run: `run.log`, `guid.log`, window-manager log, screenshots (144 runs) |
| `model/p4_model.py`, `model/model-b10-all.txt`, `model/model-b12-selected.txt` | the standalone model; its output for sequences of up to 10 messages (all 20 configurations) and up to 12 messages (five configurations) |
| `candidate/fable-suggested-followup-on-r43-v4320-stack.diff` | the suggested change for F1, F2 and F4 (29 insertions, 14 deletions; sha256 starts `6ff5f34530d183b5`) |
| `qsb/qsb-072-2021.txt`, `qsb-073-2021.txt`, `qsb-104-2024.txt`, `qsb-105-2024.txt` | the bulletin texts used in section 8 |
| `work/` | private mirror clone, worktrees and build trees (binaries used by the runs) |

To repeat one run: `bash logs/harness/run1.sh <label> <build-dir> <window manager> <scenario.py> "<arguments>"`,
for example `bash logs/harness/run1.sh X1 r43-v4320-stack-post-asan xfwm4-qubes sc_guard.py ""`
(expected last line: `GUARD RESULT guard_log_lines=1 final_viewable_without_wm_frame_and_without_border=True …`).

## Round-2 Code Re-Verification Addendum

**Reviewer:** `anthropic/claude-fable-5-2` (subagent `Fable-QA-P4-GUI`), the reviewer of sections 1–11 above.
**Date:** 6 December 2026, 07:16–10:30 UTC (lab runs 07:35–10:15 UTC).
**Reviewed (read-only):** the six updated patch files in
`/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/p4-fable-fix/out/` (all six match
`out/SHA256SUMS.txt`). They fold the Round-1 findings F1, F2 and F4 into commit 1/2 and reword its message
for F3. Commit 2/2 is unchanged.
**Written:** this addendum and `logs/r2/` below this directory. Sections 1–11 above are unchanged (the first
602 lines of this file still have sha256 `d10b705b9ad0d3f8…`). The tracker, `/srv/qubes-lab/repos/`,
`p4-fable-fix/` and dom0 were not modified. One container at a time, 2 CPUs, builds with `-j2`.
One exception to "only below this directory": an inspection command of this round wrote a temporary copy of
`xside.c` to `/dev/shm/.fable-p4-r2-xside.c` on the AWS host, and the next command deleted it.

**Answer in one line: commit 1/2 now receives code `PASS`, commit 2/2 keeps `PASS`, and each of the six
updated files receives code `PASS`.**

This round did not take the fix lane's results on trust. It cloned the three upstream repositories from
GitHub again, applied each file itself, built every tree itself and made its own lab runs.

### R2.1 Result

| Item | Round 1 (published file) | Round 2 (updated file) | In one sentence |
|---|---|---|---|
| **Commit 1/2** `gui-daemon: do not change override_redirect of a window the WM manages` | NEEDS-CHANGE (F1) | **code `PASS`** | The `ReparentNotify` guard now unmaps the window, clears the flag and maps the window again; every reproduction of F1 ends as an ordinary framed window on all six variants, and the checks of Round 1 pass again. |
| **Commit 2/2** `gui-daemon: read _NET_WORKAREA from its start in update_work_area()` | PASS | **`PASS`** (unchanged) | Same patch-id (`8bdf1f868d5a6c35`) in the published and the updated file of every variant; the `_NET_WORKAREA` checks pass 12/12 on all six again. |
| `out/qubes-gui-daemon-p4-main.patch` (sha256 `d8cc455b3c35…`) | NEEDS-CHANGE | **code `PASS`** (1/2 code `PASS`, 2/2 `PASS`) | applies, builds without warnings, all checks pass (20 runs) |
| `out/qubes-gui-daemon-p4-r43.patch` (`78a313541138…`) | NEEDS-CHANGE | **code `PASS`** (1/2 code `PASS`, 2/2 `PASS`) | same (14 runs) |
| `out/qubes-gui-daemon-p4-main-upstream.patch` (`fa109dc2d550…`) | NEEDS-CHANGE | **code `PASS`** (1/2 code `PASS`, 2/2 `PASS`) | same (16 runs) |
| `out/qubes-gui-daemon-p4-r43-upstream.patch` (`bdcc0544a833…`) | NEEDS-CHANGE | **code `PASS`** (1/2 code `PASS`, 2/2 `PASS`) | same (37 runs) |
| `out/qubes-gui-daemon-p4-main-v4320-stack.patch` (`1cb8ce3aaddf…`) | NEEDS-CHANGE | **code `PASS`** (1/2 code `PASS`, 2/2 `PASS`) | same (18 runs) |
| `out/qubes-gui-daemon-p4-r43-v4320-stack.patch` (`e17499186a13…`) | NEEDS-CHANGE | **code `PASS`** (1/2 code `PASS`, 2/2 `PASS`) | same (43 runs; one of them failed 3 checks for a reason in the test, see R2.6) |

**No item of the updated series is NEEDS-CHANGE in this round.** The six files carry byte-identical `+`/`-`
lines (198 lines; the sha256 of those lines starts `32b83aa504f9ed1f` for all six), so each code verdict
applies to all six.

**What "code `PASS`" covers.** The source was read again, each file applies with strict `git am` on its
stated base, every tree builds with 0 warnings, and the real `qubes-guid` passed the lab runs below on Xvfb
with a simulated qube. **It is not a live Qubes OS result.** Neither round used a dom0, and whether the live
lab has the current `latest` + `security-testing` packages is unverified by this review.

**What this round does not change:**

- The six files in the tracker directory `p4-gui-x11/` are still the Round-1 files (they still match the
  tracker's `SHA256SUMS.txt`). Their verdict stays **NEEDS-CHANGE** until they are replaced by the six files
  above.
- The placement of section 8.5 stands. P4-01 stays in `02-outside-threat-model-worth-fixing/` as a QSB
  candidate; P4-02 stays there with "no security impact demonstrated". Both gaps of section 8.5 are still
  open. Do not contact the Qubes security team about P4-01 yet.
- `gemini-4-carbon` has not reviewed the revised commit 1/2 or this addendum. The Fable + Gemini review that
  the repository rules ask for is therefore still incomplete.

### R2.2 What the parent session should do

1. Replace the six tracker files by the six files of `p4-fable-fix/out/` (checksums in the table above and
   in `out/SHA256SUMS.txt`).
2. Record the result as "Fable code review: commit 1/2 `PASS`, commit 2/2 `PASS`; lab-assisted on Xvfb, not
   live". Do not shorten it to "verified" or "tested live".
3. Get a `gemini-4-carbon` review of the revised commit 1/2.
4. Close the two gaps of section 8.5 (a live trace with the stock package binary as "before"; a Gemini
   review of that claim) before P4-01 is moved or reported.
5. Apply the corrections of section 9 to the README and to advisory 47 if that has not been done. This round
   did not read those two texts again.
6. If the live trace uses a binary from `p4-fable-fix/bin/`, read section R2.8 first: this review did not
   rebuild or run those binaries.

### R2.3 How this round was done

Evidence is kept in the same separate tiers as in section 3.

| Tier | What was done in this round | Where (below `logs/r2/`) |
|---|---|---|
| Source reading | The difference between each published and each updated file; the updated `process_xevent_reparent()`, `map_vm_window()`, `handle_map()`, `handle_unmap()`, `process_xevent_mapnotify()`, `moveresize_vm_window()`, `handle_dock()`, `process_xevent_xembed()`, `handle_configure_from_vm()`, `x11_error_handler()` and the main loop; the new commit message | this addendum; `04-static.log`; `delta-pub-to-fix-*.diff` |
| Apply and build | Fresh clones of `qubes-gui-daemon`, `qubes-gui-common` and `qubes-core-vchan-socket` from GitHub; the six bases rebuilt with the tracker's verified prerequisites (read-only); strict `git am --whitespace=error` (no `-3`) of each published and each updated file; 30 builds | `01-trees.log`, `03-build.log`, `04b-hygiene.log` |
| Lab-assisted, real binaries | As in section 3: the real `qubes-guid` on Xvfb 21.1.21 in the Fedora 41 container with real window managers, the simulated agent `fq_agent.py` and the emulated grant device. 187 runs: 148 on the six updated files, 25 on published files, 10 on unpatched bases, 4 on the extra plain-v4.3.18 file. | `05-matrix.log`, `07-followup.log`, `09-followup2.log`, `10-followup3.log`, `12-followup4.log`, `13-followup5.log`, `runs/` |
| Forced schedule, real binaries | xfwm4 single-stepped (`fq_wmgate.so`); `qubes-guid` made to wait once (`fq_shim.so`, and the new `fq_shim2.so` for schedule D). Nothing is dropped or reordered; the lab chooses the timing. | labels `SA-`, `SB-`, `SC-`, `SD-`, `SD2-` |
| Lab-only (another dom0 client) | The test script reparents, re-maps or destroys a `qubes-guid` window, plays a system tray, or stops and starts the window manager. A qube cannot do any of this. | labels `G-`, `G2-`, `X-`, `DK-`, `WR-`, `WR2-`; check C13 |
| Standalone model | The Round-1 model with the guard and the threshold of the updated series | `model/` |
| `objdump` | One look at the fix lane's dom0 lab binaries (section R2.8). Not a rebuild and not a run. | `11-bin-objdump.log` |
| **Not done** | No live Qubes OS test. No run with a real Xen grant device. KWin, non-reparenting window managers, an active compositor, more than one monitor and HiDPI scaling were not tested. | |

Environment: the container image of section 3 (`localhost/verify-opus-s4-fc41c`: gcc 14.3.1, libX11 1.8.11,
Xvfb 21.1.21, stock xfwm4 4.18.0, awesome 4.3; Qubes-patched xfwm4 4.18.0 and i3 4.25.1 from
`verify-carbon-p4/prefix-wm`, read-only). Screen 1280×1024.

Upstream freshness: `git ls-remote` at 07:16 and again at 09:57 UTC on 6 December 2026 gave
`qubes-gui-daemon` `main` = `4d8c2519ec` and `release4.3` = `0542143e1b` (= `v4.3.20`), `qubes-gui-common`
`main` `f8237f662f` / `release4.3` `66b879e36d`, `qubes-core-vchan-socket` `main` `e1da6dacf1`. Nothing has
changed since Round 1.

Builds: for each of the six variants the published file ("before") and the updated file ("after"), each as
a production build (upstream flags plus Fedora 41 `%{optflags}`) and as an ASan/UBSan build (24 builds);
five builds of unpatched bases as positive controls; one build of the extra plain-v4.3.18 file. All 30
finished with 0 warnings and with `-Wall -Wextra -Werror` on 7 of 7 compile commands. No warning option was
added or removed. The only `-Wno-` option in the build logs is `-Wno-complain-wrong-lang`, which comes from
Fedora's `%{optflags}`.

As in Round 1, the runs of the two `-upstream` files used production builds, because plain upstream
ASan/UBSan builds stop in `gui-common/double-buffer.c:82` without P4. Of the 148 runs on the six updated
files, 95 used ASan/UBSan builds. **None of the 115 ASan/UBSan runs of this round produced a sanitizer
report.**

### R2.4 The six files and what changed in them

Each updated file applies with strict `git am` on its stated base and gives the tree that the fix lane
states. `git diff --check` is clean. Both commits keep the author and the
`Co-authored-by: sisyphus-dev-ai` trailer. No secret pattern, no non-ASCII character, no CRLF, no tab and no
trailing blank in any added line. The rebuilt published trees have the Round-1 tree ids of section 3, so
"before" in this round is the code that Round 1 reviewed.

| File | Base used here | Tree | F1 reproductions end framed (lab-only / schedule B / schedule D) | `sc_guard2.py` | Deterministic checks | `_NET_WORKAREA` | Random sequences | Runs (ASan/UBSan) | Verdict |
|---|---|---|---|---|---|---|---|---|---|
| `…-p4-main.patch` | `9d1dc9648e` + 7 verified patches | `716693c4…` | 1/1, 1/1, 2/2 | 36/36 (Qubes xfwm4, Qubes i3, awesome) | 51/51 (same three) | 12/12 | 60, 0 bad | 20 (20) | **code `PASS`** |
| `…-p4-r43.patch` | `1fec627cf1` (`v4.3.18`) + 7 | `40ebdcbe…` | 1/1, 1/1, 1/1 | 12/12 (Qubes xfwm4) | 51/51 (three) | 12/12 | 60, 0 bad | 14 (14) | **code `PASS`** |
| `…-p4-main-upstream.patch` | `4d8c2519ec` (`main`) | `5191cef5…` | 1/1, 1/1, 2/2 | 12/12 (Qubes xfwm4) | 51/51 (three) | 12/12 | 60, 0 bad | 16 (0; production builds) | **code `PASS`** |
| `…-p4-r43-upstream.patch` | `0542143e1b` (`v4.3.20`) | `80a6d1af…` | 1/1, 1/1, 9/9 | 48/48 (three and stock xfwm4) | 68/68 (four) | 12/12 | 120, 0 bad | 37 (0; production builds) | **code `PASS`** |
| `…-p4-main-v4320-stack.patch` | `4d8c2519ec` + 5 verified patches | `4a238f2d…` | 1/1, 1/1, 1/1 | 36/36 (three) | 51/51 (three) | 12/12 | 120, 0 bad | 18 (18) | **code `PASS`** |
| `…-p4-r43-v4320-stack.patch` | `0542143e1b` + 5 | `6dd869cc…` | 1/1, 1/1, 10/10 | 48/48 (four) | 68/68 (four) | 12/12 | 150, 0 bad | 43 (43) | **code `PASS`** |

The files were not all run equally often. That is acceptable because their `+`/`-` lines are byte-identical.
Where a patched function body differs between two of the six updated trees (`handle_map()`,
`process_xevent_mapnotify()`, `moveresize_vm_window()`, `do_shm_update()`), exactly the same lines differ
between the two bases, so the difference comes from the prerequisites and not from P4 (`04-static.log`,
`04c-base-diff.log`).

Difference between the published and the updated file, the same in all six:

- **Only `gui-daemon/xside.c` differs: 29 lines added, 14 removed.** The changed lines are identical in all
  six files (43 lines, sha256 `94ce4497960ca54d…`) and identical to the change suggested in Round 1
  (`logs/candidate/fable-suggested-followup-on-r43-v4320-stack.diff`). For `r43-v4320-stack`, "published file
  + suggested change" gives the same tree as the updated file.
- Two function bodies changed: `process_xevent_reparent()` (11 lines added: F1) and `handle_map()` (4 lines
  added: F2). `map_vm_window()` moved in front of `process_xevent_reparent()` with the same body, and the
  two comments of F4 are back on their functions. Nothing else changed.
- Commit 2/2 has the same patch-id and the same message as before.
- The message of commit 1/2 changed in three bullets and now matches the code: the flag "is a filter, not a
  proof that none is pending" (F2); `qubes-guid` still exits at `XChangeWindowAttributes()` when the window
  is destroyed between the two queries (F3); the guard unmaps, clears and maps again, and why (F1).

The guard as it is now:

```c
        if (vm_window->override_redirect) {
            XSetWindowAttributes attr;
            vm_window->override_redirect = 0;
            attr.override_redirect = 0;
            if (vm_window->is_mapped)
                XUnmapWindow(g->display, vm_window->local_winid);
            XChangeWindowAttributes(g->display, vm_window->local_winid,
                                    CWOverrideRedirect, &attr);
            if (vm_window->is_mapped)
                map_vm_window(g, vm_window);
```

Why this is right: for a window that the qube has mapped, the three requests reach the X server in this
order, so the flag changes while the window is unmapped. The final `XMapWindow()` of a window without
override-redirect is redirected to the window manager, and the window manager has to answer it. The window
therefore ends managed whether the `ReparentNotify` was current (the window is in a frame) or out of date
(the window is a child of the root window again), and whichever way the window manager read the unmap
before it. It is the rule that `moveresize_vm_window(…, true)` already follows for the 90% size rule. For a
window that the qube has unmapped, only the flag is cleared and nothing is mapped.

### R2.5 F1 before and after

"Before" is the published file, "after" the updated file, in the same harness and session. For a window
that the window manager manages, the decoration is the window manager's frame with its title bar;
`qubes-guid` draws its own 2-pixel border only on override-redirect windows. So the result to look at is
"framed by the window manager", and 0 label-colour edge pixels are expected for a framed window.

| Reproduction | Tier | Published files | Updated files |
|---|---|---|---|
| A popup is reparented into another window and straight back in one flush (`sc_guard.py`) | lab-only | 6 of 6 variants: **no frame and no border** (`ovr=0 on-root`, edge pixels 0/480, 0/480, 0/320, 0/320) | 6 of 6 variants: **framed by the window manager** (`wm_state=1`); the guard fired once |
| The same, then the qube's next steps, plus three related cases (`sc_guard2.py`, 12 checks) | lab-only | 11/12 on the two variants run (`main`, `r43-upstream`); the failing check is the first one, F1 itself | **16 runs, 192 checks, 0 failures**: all six variants on Qubes xfwm4; four variants on Qubes i3 and on awesome; two on stock xfwm4 |
| Forced schedule B of section 5 (qube messages only; xfwm4 single-stepped; `qubes-guid` waits once) | forced schedule | 6 of 6 variants: `final_borderless_unmanaged=True` | 6 of 6 variants: `False`; the window ends framed |
| Forced schedule D (new): override-redirect is granted while xfwm4 frames the window, so the guard acts on a *current* event inside a real xfwm4 frame (`sc_forced2.py`) | forced schedule | 6 of 6 variants: the window ends unmapped although the qube believes it is mapped (not an F1 state) | **25 of 25 runs end managed**: six variants on Qubes xfwm4, `r43-v4320-stack` also on stock xfwm4, and 18 repeats on four variants; both later popup requests give a popup in all 25 |
| Nine-message pattern with random gaps and a free-running xfwm4 (`sc_gadget.py`, `sc_gadget2.py`) | no lab help | Round 1: 750 attempts, not reached. This round: 200 attempts, not reached | **1,200 attempts** on four variants: 0 windows without decoration, 0 framed with override-redirect, the guard never fired; 1,150 ended as a framed window, 44 as a popup with the full border, 6 not visible (see F5 in R2.7) |
| State machine of one window | model only | a window mapped on the root window with neither frame nor border is a reachable end state | no such end state in sequences of up to 9 qube messages (10 configurations) and up to 12 (5 configurations) |

The nine-message pattern is not a weak test: on the unpatched `v4.3.20` build the same pattern, also without
lab help, ended with a framed override-redirect window in 53 of 80 attempts (`U2b-r43-upstream-pre`).

Verbatim, lab-only check, `runs/G-r43-v4320-stack-pub/run.log` and `runs/G-r43-v4320-stack-fix/run.log`:

```text
published: after reparent in + out, qube repainted: viewable ovr=0 on-root 240x160 root+500+400 wm_state=None | label-colour border top=0/480 bottom=0/480 left=0/320 right=0/320 | qube content pixels 38400/38400
updated:   after reparent in + out, qube repainted: viewable ovr=0 framed(frame 250x194+515+415) client@frame+5+29 240x160 root+520+444 wm_state=1 | label-colour border top=0/480 bottom=0/480 left=0/320 right=0/320 | qube content pixels 38400/38400
```

Verbatim, forced schedule B, last state in `runs/SB-r43-v4320-stack-pub/run.log` and
`runs/SB-r43-v4320-stack-fix/run.log` (the schedule lines before it are the same in both runs):

```text
published: end  final: viewable ovr=0 on-root 240x160 root+515+415 wm_state=0 | label-colour border top=0/480 bottom=0/480 left=0/320 right=0/320 | qube content pixels 38400/38400
updated:   end  final: viewable ovr=0 framed(frame 250x194+515+415) client@frame+5+29 240x160 root+520+444 wm_state=1 | label-colour border top=0/480 bottom=0/480 left=0/320 right=0/320 | qube content pixels 38400/38400
```

Verbatim, forced schedule D on the updated file, `runs/SD-r43-v4320-stack-fix/run.log`, from the qube's
`MAP(1)` to the end (the earlier schedule lines set up the queued `MapRequest`):

```text
21   qube sends MAP(1); qubes-guid is made to wait right AFTER XQueryTree() has answered
     qubes-guid waiting after XQueryTree: True; the X server answered: status=1 parent=0x21f root=0x21f  => parent check saw the root window: True
   xfwm4 handled MapRequest               -> window: viewable ovr=0 framed(frame 250x194+515+415) client@frame+5+29 240x160 root+520+444 wm_state=1 | xfwm4 now holds: UnmapNotify
17   xfwm4 framed the window while qubes-guid waited: viewable ovr=0 framed(frame 250x194+515+415) client@frame+5+29 240x160 root+520+444 wm_state=1 (frame 0x400400) => True
21+  qubes-guid continued; states sampled: unmapped ovr=0 framed x157; framed+override-redirect+mapped samples 0/157
     guard log lines: 1 (frame 0x400400); window is still in that frame (xfwm4 has handled nothing since): True  => guard fired on a CURRENT event: True
     state after the guard, before xfwm4 reacts: unmapped ovr=0 framed(frame 250x194+515+415) client@frame+5+29 240x160 root+520+444 wm_state=1
   xfwm4 handled UnmapNotify              -> window: unmapped ovr=0 on-root 240x160 root+515+415 wm_state=0 | xfwm4 now holds: UnmapNotify
   xfwm4 handled UnmapNotify              -> window: unmapped ovr=0 on-root 240x160 root+515+415 wm_state=0 | xfwm4 now holds: MapRequest
   xfwm4 handled MapRequest               -> window: viewable ovr=0 framed(frame 250x194+515+415) client@frame+5+29 240x160 root+520+444 wm_state=1 | xfwm4 now holds: None
end  final: viewable ovr=0 framed(frame 250x194+515+415) client@frame+5+29 240x160 root+520+444 wm_state=1 | label-colour border top=0/480 bottom=0/480 left=0/320 right=0/320  => managed
p1   first later popup request (UNMAP, CONFIGURE, MAP(1)): viewable ovr=1 on-root 200x150 root+300+300 wm_state=0  => popup
p2   second later popup request (UNMAP, MAP(1)): viewable ovr=1 on-root 240x160 root+520+444 wm_state=0  => popup
```

**How to read this.** As in Round 1, none of this is an unassisted reproduction. F1 was reached only with a
forced schedule or with another X client, and the same lab help is what shows that the updated guard ends
in a framed window. Without lab help neither round reached the F1 state.

### R2.6 What the new unmap-and-map could disturb, and what was checked

The guard used to send one request and now sends up to three. These are the ways that could go wrong.

| Question | From the source | Lab check | Answer |
|---|---|---|---|
| Does the guard act on windows it must leave alone? | It acts only while `qubes-guid` holds the window as override-redirect and the new parent is not the root window. Managed windows do not have the flag. `handle_dock()` refuses mapped windows and clears the flag before docking; `handle_map()` and `handle_configure_from_vm()` return early for docked windows. | Tray icons (`sc_dock.py`; the test plays the tray): 4/4 on three updated builds, guard quiet. Window-manager restart with a managed, a popup, an unmapped and a minimized window (`sc_wmrestart.py`, `sc_wmrestart2.py`): guard quiet in all 14 runs on updated builds. Overall, on updated builds (the 148 runs on the six files and the 4 on the plain-v4.3.18 file) the guard's log line appears 127 times in the 92 runs whose scenario reparents a window itself or forces the schedule, each time provoked by the test, and **0 times in the other 60 runs**. | No |
| Can it map a window that the qube has unmapped? | It unmaps and maps only `if (vm_window->is_mapped)`. | `sc_guard2.py` G2: the flag is cleared, the window stays unmapped, and a later `MAP(1)` gives a popup with the full border. | No |
| Can it run in a loop? | It clears `vm_window->override_redirect` first. The `ReparentNotify` events caused by its own unmap and map (back to the root window, into a new frame) then find the flag clear. One firing needs one new grant. | Exactly one guard log line per provoked case in every `G-`, `G2-`, `SB-`, `SD-` and `SD2-` run. | No |
| Is the "MapRequest pending" flag right afterwards? | `override_redirect` is 0 before `map_vm_window()`, so this map sets the flag and the serial like any other map of a managed window, and the window manager's `MapNotify` clears it. | `sc_guard2.py` G1b–G1e, G3c, G4b and the two later popups of schedule D: a later `MSG_UNMAP` withdraws the window, a later `MAP(1)` gives a popup with the full border, and minimize + `MSG_UNMAP` reaches `WithdrawnState`. | Yes |
| When the event is current, does the window manager still manage the window? Its frame sees a real unmap first. | ICCCM 4.1.4: the unmap takes the window to `WithdrawnState`, and the redirected map brings it back to `NormalState`. | Schedule D on Qubes xfwm4 and stock xfwm4; `sc_guard2.py` G4 on xfwm4, i3 and awesome. | Yes. The cost is one visible unmap and map of that one window, which the window manager places again. |
| Is the qube told anything new? | `qubes-guid` has no `UnmapNotify` handler, and `process_xevent_mapnotify()` returns early for a window the qube has mapped. | `sc_guard2.py` G2b: 0 `MSG_MAP` messages reached the agent. | No |
| Is there a new way for `qubes-guid` to exit? | `BadWindow` for `X_UnmapWindow` is tolerated. The published guard already sent `XChangeWindowAttributes()`, whose `BadWindow` is fatal, and that request still comes before the new `XMapWindow()`. | Source only; not run. | No new exit |
| Does the unconditional log line matter? | One line per firing, as in the published file. Upstream already prints unconditional lines on qube messages (for example "cannot dock mapped window"). | 0 lines in the 60 runs above. | No |

**Two runs of this round did not finish cleanly, both for reasons in the test, and both are kept:**

- The first version of the restart scenario failed 3 of 8 checks on i3 (`WR-r43-v4320-stack-fix-i3-qubes`).
  It expected a minimized window to be unmapped, and i3 has no minimized state. It also counted the popup's
  border on the screen while two tiled windows of the same qube covered the popup. The corrected
  `sc_wmrestart2.py` first raises the popup with its own X connection (a lab action, stated in its output)
  and then passes 8/8 on i3 — on the updated build, the published build and the unpatched build alike. So
  this is how i3 stacks windows, not an effect of the patch.
- The unpatched control `U2-r43-upstream-pre` was cut off after 131 of 200 attempts. The harness waits at
  most 300 seconds for one scenario and then stops `qubes-guid`, which showed up as a `BrokenPipeError` in
  the test's agent. Until then 95 attempts had ended framed with override-redirect. The control was repeated
  with 80 attempts and finished (`U2b-r43-upstream-pre`: 53 of 80). No run on an updated or published build
  was cut off.

**Everything from Round 1 was run again on the updated files** (all six variants unless stated):

| Check | Updated files | Controls in the same session |
|---|---|---|
| 17 deterministic checks (`sc_icccm.py`) | **20 configurations, 340 checks, 0 failures**: six variants × Qubes xfwm4, Qubes i3 and awesome; stock xfwm4 on `r43-upstream` and `r43-v4320-stack` | unpatched `v4.3.20`: 11/17 (C4b, C4c, C5, C6, C9, C13 fail); unpatched `v4.3.20` + 5: 12/17 |
| `_NET_WORKAREA` (`sc_workarea.py`) | 12/12 on all six; desktop 2^20 + 1 still exits ("Absurd current desktop"), which is unchanged existing behaviour | unpatched `v4.3.20` exits at W3 (the P4-02 case) |
| Random sequences (`sc_fuzz.py`, 30 per run) | **19 runs, 570 sequences** on four window managers: 0 framed override-redirect windows at the end or while running, 0 without decoration, 0 refused closing popups, guard never fired. In 8 runs (240 sequences) the window manager runs freely; in the other 11 (330 sequences) the test also pauses and continues it at random points, which is lab assistance | unpatched `v4.3.20`, 30 sequences with the window manager paused at random points: 3 framed override-redirect windows at the end, 202 such samples while running |
| Minimized window unmapped by the qube (`sc_impact.py`) | 5 runs on four variants: withdrawn, back on the root window | unpatched `v4.3.20`: still in its frame with override-redirect, all four edges 0, title band 99.9% qube content |
| Forced schedule C (parent check) | 6 of 6: the grant is refused, the window stays framed, both later popups work | – |
| Forced schedule A (F2) | 6 of 6: unchanged from Round 1, see R2.7 | – |

### R2.7 The other Round-1 findings

| Finding | Status in the updated files |
|---|---|
| **F2** (note): one flag for possibly several outstanding `MapRequest`s | The optional change is folded: `handle_map()` now uses the serial of its attribute query as the threshold on the normal path too. In the model the flag no longer stays set at the end (reachable for the published series, not for the updated one). The limit itself is unchanged, as section 5 said it would be: in forced schedule A override-redirect is still granted while a `MapRequest` is queued (6 of 6 variants); xfwm4 then declines to frame the window, which ends as an ordinary popup with the full border (480/480, 480/480, 320/320, 320/320). The commit message and the code comment now say that the flag is a filter. **Accepted.** |
| **F3** (note): `BadWindow` from `XQueryTree()` | No code change; the message now says what happens. Checked with the lab-only shim: destroyed before `XGetWindowAttributes()` — `qubes-guid` stays connected (`r43-upstream`); destroyed before `XQueryTree()` — `qubes-guid` exits with last X error `X_ChangeWindowAttributes` (`r43-upstream` and `r43-v4320-stack`). That is what the new text says. Not a regression; only another dom0 client can destroy the window. **Accepted.** |
| **F4** (nit): two comments separated from their functions | **Fixed.** |
| **F5** (note): a minimize request directly followed by `UNMAP` can leave an iconified managed window | Unchanged, as expected; this update does not touch it. Details below. |
| **F6** (note, outside P4): `MSG_UNMAP` for a destroyed window on the stack variants | Unchanged; not part of P4. Not run again. |

**F5 in this round.** It showed up without lab help: 4 of the 600 attempts of `sc_gadget2.py` on updated
builds ended with the window iconified and managed (`WM_STATE` 3, nothing of the qube on screen) although
the last message was `MAP(1)`; the published file does the same (1 of 200). The case was then produced on
purpose (`sc_f5.py`: `[MAP(0), minimize, UNMAP]` in one write, qube messages only, free-running Qubes xfwm4,
10 trials each on `r43-v4320-stack`, `r43-upstream` and `main`):

- the window ended iconified and managed in 30 of 30 trials;
- a following `MAP(1)` gave an ordinary framed window in 30 of 30 (the popup request is refused);
- `UNMAP`, a wait, `CONFIGURE`, `MAP(1)` then gave a popup with the full border in 30 of 30;
- the published file gave the same three results on `r43-v4320-stack` (10 of 10 each);
- on the unpatched `v4.3.20` build the `MAP(1)` of the second step made the window override-redirect inside
  its frame in 10 of 10 trials. That is P4-01.

So F5 remains fail-closed and recoverable, as section 5 says. awesome withdraws the window in this sequence
(10 of 10 on `r43-v4320-stack`), so the case does not arise there.

**The intermediate state that remains.** `handle_map()` checks and then acts, and the window manager is
another process. For a moment a window can still be inside a frame with override-redirect set: after the
grant and before `qubes-guid` reads the `ReparentNotify`. Round 1 described this under F2, from the model.
It is the case the guard exists for. What this round adds:

- *Forced schedule D, real binaries:* the test samples the X server about every 5 ms after it lets
  `qubes-guid` continue. In 4 of the 25 runs on updated builds the first sample showed the window inside
  the xfwm4 frame, mapped, with override-redirect set; the next sample showed it unmapped with the flag
  clear. In the other 21 runs no sample caught it. All 25 runs ended with an ordinary framed window.
  For example `runs/SD2-r43-upstream-fix-3/run.log`:
  `states sampled: viewable ovr=1 framed x1 -> unmapped ovr=0 framed x150; framed+override-redirect+mapped samples 1/151`.
- *Source:* a qube cannot hold that state. The main loop handles one X event for every qube message
  (`xside.c:5255-5262` in the updated `r43-upstream` tree), so the `ReparentNotify` is read after at most as
  many further qube messages as X events are queued ahead of it. The guard then hands the window back to
  the window manager.
- *No lab help:* in 1,200 attempts and 240 random sequences on updated builds the guard never fired, so a
  grant never landed on a framed window there. The same holds for the 330 random sequences in which the
  test pauses the window manager at random points.
- *Not shown:* how long the state can last on a loaded dom0, and whether a qube can make use of that
  moment. Until the guard acts, a `MSG_CONFIGURE` of the qube would move the window inside its frame, which
  is the P4-01 effect; this review did not try to time one. A server grab around the parent check, the
  attribute change and the map (the third option of F2) would remove the moment. It was not built or tested
  and is not required for this verdict.

One more thing a reader of the logs will notice: on the two `-upstream` variants a popup that was a managed
window before appears 5 pixels left of and 29 pixels above the position the qube asked for (for example
`root+295+271` instead of `root+300+300` in schedule D). Plain upstream `moveresize_vm_window()` subtracts a
left-over `_NET_FRAME_EXTENTS` property, as section 8.3 describes; the lab's `h03` prerequisite stops that.
The published file behaves the same, and P4 does not touch those lines. Where this round counted the border
of such a popup (`sc_guard2.py`, `sc_f5.py`), it was complete.

### R2.8 The fix lane's `SUMMARY.md`: what this round confirmed

| Statement in `p4-fable-fix/SUMMARY.md` | This round |
|---|---|
| F1 is folded into all six files; for `r43-v4320-stack` the change is byte-identical to the Round-1 suggestion and gives tree `6dd869cc…` | **Confirmed** (`01-trees.log`) |
| F2 and F4 are folded; F3 is wording only | **Confirmed** (`04-static.log`, section R2.7) |
| Each file applies with strict `git am` on its stated base and gives the stated tree; `git diff --check` is clean; the trailer is kept; the `+`/`-` lines are identical in all six (198 lines, `32b83aa504f9ed1f`) | **Confirmed**, from fresh GitHub clones |
| Commit 2/2 is unchanged (patch-id `8bdf1f86…`) | **Confirmed** |
| Upstream heads | **Confirmed** at 07:16 and 09:57 UTC |
| Lab results: "47 runs", the published files still show F1, the updated files do not, `sc_icccm` 17/17, 0 sanitizer reports | The fix lane's run logs were **not recounted**. This round's own runs show the same (sections R2.5 and R2.6). |
| Unmodified `v4.3.20` and `v4.3.18` fail 6 of 17 deterministic checks | **Confirmed for `v4.3.20`** (the same six checks). `v4.3.18` was not run again in this round. |
| `plain-v4318-p4.patch` (a seventh file, not one of the six) | It applies with strict `git am` on plain `v4.3.18` and gives tree `1e9c152e…`; it has the same `+`/`-` lines; the production build has 0 warnings; 4 runs pass (17/17, `sc_guard2.py` 12/12, forced schedule B ends framed, `_NET_WORKAREA` 12/12). **Not reviewed beyond that.** |
| FC41 dom0 lab binaries in `bin/` | **Not rebuilt and not run by this review.** Two things were checked. The eight files match `bin/SHA256SUMS.txt`. An `objdump` look (`11-bin-objdump.log`) finds the revised guard in the three post-P4 binaries and no guard in `qubes-guid.plain-v4320`; the method was first tried on this round's own builds of the published file, the updated file and the unpatched base, where the answer is known, and gave the right answer for each. That shows which guard the binaries contain. It does not show that they were built from exactly the stated sources. |
| `verify-fable-p4-v2/logs/work/` disappeared at about 04:02 UTC | **It is gone.** This review did not delete it and does not know the cause. It held the Round-1 mirror clone, worktrees and build trees, so the Round-1 binaries no longer exist. The Round-1 run logs, harness, model and suggested diff are intact. The published trees were rebuilt in `logs/r2/work/` with the same tree ids. |

### R2.9 Limits of this round

- **No live Qubes OS test.** Everything is from Xvfb in a container with a simulated agent and an emulated
  grant device, as in section 10. Package freshness of the live lab is unverified by this review.
- **F1 and its fix were shown with lab help only.** "A qube cannot reach it" is not shown. "It ends framed
  when it is reached" is what the forced schedules and the lab-only checks show.
- **The intermediate state of R2.7 remains**, and its duration on a real system was not measured.
- **Rates come from single runs.** Read them as "reproducible", not as probabilities.
- **The model is an abstraction**, as in section 10.
- **Tray icons and a window-manager restart** were tested for the first time in this round, with scenarios
  written in this round. They ran on some variants, not on all six with every window manager.
- **The harness stops a scenario after 300 seconds.** One control run hit that limit (R2.6).
- **Not tested:** KWin, non-reparenting window managers, an active compositor, more than one monitor, HiDPI
  scaling.
- **One reviewer.** `gemini-4-carbon` has not reviewed the revised commit or this addendum.

### R2.10 Files of this round

All below `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/verify-fable-p4-v2/logs/r2/` (about
126 MB). The Round-1 directory `logs/work/` listed in section 11 no longer exists (section R2.8);
`logs/r2/work/` replaces it.

| Path | Content |
|---|---|
| `01-trees.sh`, `.log` | fresh clones, the six bases, strict `git am` of each published and each updated file, tree ids, patch-ids, comparison with the Round-1 suggestion |
| `delta-pub-to-fix-<variant>.diff` | the difference between the published and the updated tree of each variant |
| `02-export.sh`, `03-build-in-container.sh`, `03-build.log` | 30 builds, warning counts, compile-flag check |
| `04-static.sh`, `.log`; `04b-hygiene.sh`, `.log`; `04c-base-diff.sh`, `.log` | function bodies compared across trees and across bases; comment placement; text checks of the patch files |
| `05-matrix.sh`, `.log` | the main matrix |
| `07-followup.sh`, `09-followup2.sh`, `10-followup3.sh`, `12-followup4.sh`, `13-followup5.sh`, each with `.log`; `08-wait-then-followup.sh` | window-manager restart and tray icons; the corrected restart scenario; unassisted attempts with every other outcome described; schedule D repeated; the repeated unpatched control and F5 on purpose; a start helper |
| `06-summarize.py`, `.log` | recount of the numbers in this addendum from `runs/*/run.log` |
| `14-assemble-addendum.py`, `.log`; `addendum-src.md`, `addendum.md` | how this addendum was put together: the three verbatim traces are copied from the run logs by the script, and the counts quoted in the addendum are checked against the logs before the text is written (the `.log` gives the number of checks) |
| `review-round1-as-found.md` | this file as it was before the addendum was appended (602 lines), to check that sections 1–11 are unchanged |
| `15-final-checks.sh`, `.log` | read-only checks after appending: sections 1–11 unchanged, tracker and `p4-fable-fix/out/` checksums still valid, no container or process left |
| `11-bin-objdump.py`, `.log` | the `objdump` look at the fix lane's binaries |
| `harness/run1.sh`, `fq_env.sh` | runner for this round (the Round-1 scenarios in `logs/harness/` are mounted read-only) |
| `harness/sc_guard2.py`, `sc_forced2.py`, `sc_wmrestart.py`, `sc_wmrestart2.py`, `sc_dock.py`, `sc_gadget2.py`, `sc_f5.py`, `fq_shim2.c` | the scenarios and the shim added in this round |
| `runs/<label>/` | per run: `run.log`, `guid.log`, window-manager log, screenshots (187 runs) |
| `model/mk_model_r2.py`, `p4_model_r2.py`, `model-r2-b9-all.txt`, `model-r2-b12-selected.txt` | the model of the updated series and its output |
| `work/` | fresh mirror clones, worktrees (tags `base-`, `pub-`, `fix-<variant>`) and build trees |

To repeat one run, from `logs/r2/`:
`bash harness/run1.sh <label> <build-dir> <window manager> <scenario.py> "<arguments>"`, for example
`bash harness/run1.sh X2 r43-v4320-stack-fix-asan xfwm4-qubes sc_guard.py ""`. Expected result line on an
updated build:
`GUARD RESULT guard_log_lines=1 final_viewable_without_wm_frame_and_without_border=False final_managed=True final_popup=False`.
On a published build (`r43-v4320-stack-pub-asan`) the same command ends with
`final_viewable_without_wm_frame_and_without_border=True final_managed=False final_popup=False`.
