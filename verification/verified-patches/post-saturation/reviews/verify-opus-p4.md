# verify-opus-p4 — QA of the two P4 `qubes-gui-daemon` patches (ICCCM map/unmap timing, work-area bounds)

**Reviewer:** `anthropic/claude-opus-5-5` (implementation/verification QA). This is **not** the required hostile Fable + Gemini review.
**Date:** 5 December 2026 · **Host:** `aws` alias = `<redacted-lab-ip>`, instance `<redacted-aws-id>`, `m8i.4xlarge` (not the `<redacted-lab-ip>` host named in `AGENTS.md`).
**Work directory:** `/srv/qubes-lab/runs/post-sat-20261204/verify-opus-p4/` (nothing written anywhere else; P4 lane files were only read).

## Results first

| # | Question | Answer | Evidence tier |
|---|---|---|---|
| 1 | Does P4 commit 1 (`XGetWindowAttributes()` check in `handle_map()`) stop a qube from getting an override-redirect window inside a window-manager frame? | **No. It blocks the original P4-01 sequence but opens an easier one.** Sending `MSG_MAP(override_redirect=0)`, `MSG_UNMAP`, `MSG_MAP(override_redirect=1)` back to back, with no lab help, ends with a framed, mapped, override-redirect window in **26/30** (`main`) and **28/30** (`release4.3`) attempts with xfwm4, **28/30** with awesome 4.3 and **22/30** with i3 4.25.1. The unpatched stack only gives **1/30**, **0/30**, **0/30** (main, xfwm4/awesome/i3) and **0/30** (xfwm4, `release4.3`) for that sequence. | Real `qubes-guid` (ASan/UBSan) + real Xvfb 21.1.21 + real WMs; fake agent over socket vchan. Unassisted race. |
| 2 | Why? | The new check adds a round trip. The X server sends the `MapRequest` from `MSG_MAP(0)` to the WM at the same moment it answers the check with `IsUnmapped`. While `qubes-guid` waits for that answer, the WM frames and maps the window; the following `XChangeWindowAttributes(override_redirect=1)` then hits a managed window. Without the round trip, the old code sent the attribute change in the same batch, so the WM usually saw `override_redirect=1` first and left the window alone. | Forced-order test with an `LD_PRELOAD` shim (lab assistance): **10/10** bad end states with xfwm4, awesome and i3. |
| 3 | Does pausing the WM across the whole `MAP(0) → UNMAP → MAP(1)` sequence break the fix? | **No.** The window becomes a normal top-level popup; xfwm4 ignores the stale `MapRequest` because the window is override-redirect by then (0/5). | Assisted (SIGSTOP/SIGCONT). |
| 4 | Is there a second gap after a *completed* map? | **Yes, but only while the WM is stalled.** Window framed and mapped, then `MSG_UNMAP` + `MSG_MAP(1)` while xfwm4 is stopped: the window sits override-redirect inside the still-mapped frame (**10/10** transient); xfwm4 then withdraws it when it resumes. Unassisted: **0/30**. | Assisted (SIGSTOP); unassisted control. |
| 5 | Is `XWithdrawWindow()`, an `XQueryTree()` parent check or state tracking needed? | **State tracking plus a frame check is needed and sufficient in every test; no extra round trip and no `XWithdrawWindow()`.** The revised patch remembers the request serial of each `XMapWindow()` of a non-override-redirect window until a `MapNotify` generated after it arrives, and while that is pending or the window is still in a WM frame (`local_frame_winid`, kept current from `ReparentNotify`) it never changes attributes. | v2 results: **0** bad states in all 13 attack runs (forced, unassisted, paused, original P4-01 sequence; xfwm4, awesome, i3; `main` and `release4.3`). |
| 6 | Commit 2 (`_NET_WORKAREA` read from offset 0) | **Correct, keep unchanged.** `_NET_CURRENT_DESKTOP` is already capped at 2^20 before use, so `(current_desktop + 1) * 4` cannot overflow even with 32-bit `long`; the equality check against `nitems` keeps the index inside the returned buffer. Pre-fix: `qubes-guid` exits (current desktop 2, one entry) on both branches; post-fix: alive and keeps old values; multi-desktop result unchanged. | Real binaries + Xvfb, both branches. |
| 7 | Builds and `git am` | Both P4 files and both v2 files apply with `git am --whitespace=error` on the freshly rebuilt verified stack (`main` and `release4.3`, upstream HEADs unchanged: `9d1dc96`, `1fec627`). P4 files also apply on plain upstream; v2 files need the `-upstream` variants there (context differs, same +/- lines). All variants build with the upstream `-Wall -Wextra -Werror` flags plus Fedora `%{optflags}` and as ASan/UBSan builds; v2 commit 1 also builds alone (bisectable). | Build logs. |
| 8 | Threat-model folder | **P4-01: `02-outside-threat-model-worth-fixing`, not a QSB.** **P4-02: `02`, no security impact demonstrated.** Reasons in section 5. | Assessment. |

**Bottom line:** do **not** publish or upstream `qubes-gui-daemon-p4-{main,r43}.patch` as the fix for P4-01. Use `patches/qubes-gui-daemon-p4-{main,r43}-v2.patch` (verified stack) or `-v2-upstream.patch` (plain upstream). Commit 2 is identical in both versions.

**Update (see the addendum at the end):** v2 is superseded by `patches/final-qubes-gui-daemon-p4-{main,r43}.patch`. The final patch combines v2 with the sibling QA run's guards and adds ICCCM withdrawal of minimized windows.

## 1. ICCCM §4.1.4 analysis of `handle_map()` / `MSG_UNMAP`

Facts that the tests below rely on (X11 protocol, ICCCM §4.1.4):

- `XMapWindow()` on a window with `override_redirect = False` whose parent has `SubstructureRedirect` selected by another client (the WM) only queues a `MapRequest` for the WM. The window stays `IsUnmapped` until the WM handles it.
- `XUnmapWindow()` on an unmapped window does nothing and produces no `UnmapNotify`, so the WM still frames and maps the window when it gets to the queued `MapRequest`. (`XWithdrawWindow()` would add a synthetic `UnmapNotify` to the root, but the WM handles it **after** the queued `MapRequest`, so the window is still framed and mapped for a while.)
- Therefore, after `MSG_MAP(0)` + `MSG_UNMAP`, `map_state == IsUnmapped` does **not** mean "the WM will not touch this window": a `MapRequest` may still be pending, and the WM can handle it at any time, including between `handle_map()`'s check and its `XChangeWindowAttributes()`.
- xfwm4 (`clientFrame()`), i3 (`manage_window()`) and awesome skip windows whose `override_redirect` is already set when they handle the `MapRequest`. So the outcome depends on which reaches the server first: the WM's framing or `qubes-guid`'s attribute change.

The P4 commit-1 comment says "Our own `XUnmapWindow()` is ordered before this query, so a window that is still mapped here was mapped by someone else". That is true, but the reverse is not: a window that is *unmapped* at the query may still be framed and mapped by the WM a moment later.

## 2. Timing tests (task 1)

Setup: image `localhost/verify-opus-s4-fc41c` (Fedora 41: `xorg-x11-server-Xvfb-21.1.21-1.fc41`, `xfwm4-4.18.0-4.fc41`, `awesome-4.3-15.fc41`, `libX11-1.8.11-1.fc41`; i3 `4.25.1-1.fc41` installed into a throw-away container for the i3 runs). Each run uses its own container with a private `Xvfb :98`. Real `qubes-guid` built from the rebuilt stacks with `BACKEND_VMM=socket`, ASan/UBSan; the qube side is the P4 lane's fake agent (`p4agent.py`, read-only) and `gntdev` is emulated (`p4-fakegnt.so`). WMs are stock Fedora builds, not the Qubes-patched ones. **No live Qubes dom0 was used.**

Binaries: `stack` = verified stack without P4; `p4` = verified stack + P4 patch as delivered; `v2` = verified stack + revised patch (this review).

Scenario script: `tests/vop4_race.py` (`tests/vop4_race.py`). Bad state ("D1") = client window reparented into a WM frame, mapped, `override_redirect = 1` (the P4-01 end state). After each sequence the agent acknowledges `qubes-guid`'s pending configure and moves the window to (0,0); "covers decoration" means it then sits at (0,0) of the frame, over the title bar.

| Test | Sequence | Lab help | `stack` | `p4` | `v2` |
|---|---|---|---|---|---|
| T1 | WM stopped across `MAP(0) → UNMAP → MAP(1)`, resumed after | SIGSTOP/SIGCONT | – | **0/5** (`main`) | **0/5** |
| T2 | as T1, but the WM is resumed exactly between `handle_map()`'s check and its attribute change, and the shim waits until the WM has framed the window | `LD_PRELOAD` shim `tests/vop4-toctou.c` (`tests/vop4-toctou.c`) | n/a (no check to hook) | **10/10** xfwm4 `main`, **10/10** awesome, **10/10** i3 (all cover the title bar) | **0/10** xfwm4 `main`, **0/10** xfwm4 `r43`, **0/10** i3 |
| T3 | `MAP(0) → UNMAP → MAP(1)` back to back | **none** | xfwm4: **1/30** `main`, **0/30** `r43`; awesome: **0/30** `main`, **1/30** `r43`; i3: **0/30** | xfwm4: **26/30** `main`, **28/30** `r43`; awesome **28/30**; i3 **22/30** (every hit also covers the title bar) | xfwm4 **0/30** `main`, **0/30** `r43`; awesome **0/30**; i3 **0/30** |
| T4 | window framed+mapped first; WM stopped across `UNMAP → MAP(1)` | SIGSTOP/SIGCONT | – | **10/10** transient D1 while stopped, 0/10 after resume (xfwm4 withdraws it, window ends unmapped) | **0/10** (no transient either) |
| T5 | as T4 without stopping the WM | none | – | **0/30** | **0/30** |
| S03 | the P4 lane's original P4-01 reproducer (copied, display changed to `:98`) | none | xfwm4: **26/30** `main`, **26/30** `r43`; i3: **0/30** | **0/30** both; i3 **0/30** | **0/30** both; i3 **0/30** |

No ASan/UBSan report in any `qubes-guid` log of these runs. One early T4 attempt crashed my *scenario script* (an `Xlib` `BadWindow` while walking a frame the WM was destroying); the resulting vchan EOF made `qubes-guid` hit the already-known `restart_guid()`/`execv` path (P4 report section 4). The script was fixed and the run repeated; the crash is a harness artefact and is not counted.

Logs: `logs/t1-*`, `logs/t2-*`, `logs/t3-*`, `logs/t4-*`, `logs/t5-*`, `logs/v2-*`, `logs/awesome-*`, `logs/i3-*`, `logs/base-s03-*`; summaries in `logs/23-v2-batch.log`, `logs/24-baselines-regressions.log`, `logs/26-i3-batch.log`.

What T2/T3 show and do not show: they reach the same end state as P4-01 (framed, mapped, override-redirect, movable over the title bar) with a 200x120 window. I did not repeat the P4 lane's full-screen growth step for these sequences; the P4 lane showed that growth from the same end state with xfwm4.

## 3. Revised patch (v2)

Files (all in `patches/`):

| File | Applies with `git am --whitespace=error` on | Content |
|---|---|---|
| `qubes-gui-daemon-p4-main-v2.patch` | rebuilt verified `main` stack (`4fb26b3`) | 1/2 revised commit 1, 2/2 P4 commit 2 unchanged |
| `qubes-gui-daemon-p4-r43-v2.patch` | rebuilt verified `release4.3` stack (`564788c`) | same |
| `qubes-gui-daemon-p4-main-v2-upstream.patch` | plain `origin/main` (`9d1dc96`) | same +/- lines, different context |
| `qubes-gui-daemon-p4-r43-v2-upstream.patch` | plain `origin/release4.3` (`1fec627`) | same +/- lines, different context |

Revised commit 1, `gui-daemon: do not change override_redirect of a window the WM may frame` (author and `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>` trailer kept, made with `GIT_MASTER=1`; branches `vop4-v2-main` / `vop4-v2-r43` in this directory's clone):

- New helper `map_vm_window()`: before `XMapWindow()` of a window without override-redirect, store `map_request_pending = true` and `map_request_serial = NextRequest(display)`. Used in `handle_map()` and in `moveresize_vm_window()`'s unmap+map path.
- `process_xevent_mapnotify()`: clear the flag only for a `MapNotify` whose serial is at or after that request (an older `MapNotify` still in the queue cannot clear it).
- `handle_map()`: if a `MapRequest` may be pending **or** the window is still in a WM frame (`local_frame_winid != None`), set `is_mapped = 1`, map it again as a managed window and change nothing else. The P4 `XGetWindowAttributes()` check stays for windows mapped behind our back without a frame (non-reparenting WM).
- No `XWithdrawWindow()` and no `XQueryTree()`: a window can only enter a frame through a `MapRequest`, which the flag covers; `local_frame_winid` comes from `ReparentNotify`, which `qubes-guid` reads before the matching `MapNotify`. A stale value only errs on the safe side (refuses the change).
- Failure mode: if a WM never maps a window after a `MapRequest`, that window simply never becomes override-redirect (it stays a decorated window). That is the safe direction.

`diff --check` is clean; the two v2 files differ from each other only in hunk positions and blob ids.

### Functional regression checks (real WMs)

| Check | xfwm4 `stack` | xfwm4 `p4` | xfwm4 `v2` | i3 `stack` | i3 `p4` | i3 `v2` |
|---|---|---|---|---|---|---|
| P4 lane `s05_regression.py` (6 checks) | 6/6 | 6/6 | **6/6** (`main` and `r43`) | 5/6 | 5/6 | 5/6 |
| `s07_or_after_unmap.py` (managed window becomes a popup after a completed unmap; 0 or 20 rapid cycles first; waits 0.4/1/2 s) | 6/6 | 6/6 | **6/6** | 0/6 | 0/6 | 0/6 |
| P4 lane `s01_baseline_or_border.py` (popup border pixels) | – | – | **1264/1264** (`main` and `r43`) | – | – | – |

The i3 failures are identical on all three binaries, so they are not caused by either patch: i3 tiles the managed window to the full workspace, `qubes-guid` records that size, and the existing 90% override-redirect protection then correctly refuses `override_redirect=1` for it. (Logs: `logs/27-functional-i3-xfwm4.log`.)

## 4. Commit 2 and build checks (task 2)

- **Logic:** `_NET_CURRENT_DESKTOP` is rejected above `max_display_width` (2^20) before use, so `work_area_items = (current_desktop + 1) * 4` is at most 4,194,308 (no overflow even with 32-bit `long`; it also fits the 32-bit `long_length` field). The property is read from offset 0, so the server can no longer answer `BadValue`. `nitems == work_area_items` with format 32 and type `CARDINAL` guarantees that `scratch + current_desktop * 4` and the next 3 items lie inside the returned buffer. All existing "keep the old values" and range checks are preserved. Cost: one reply of up to `(current_desktop + 1) * 16` bytes instead of 16.
- **Pre → post** (`s06_workarea_badvalue.py`, real binaries, no WM): current desktop 2 with one work-area entry: **`stack` exits** on `main` and `release4.3` → **`v2` stays alive** on both and logs `Invalid _NET_WORKAREA ... nitems 4 (expected 12)`; current desktop 1: alive before and after (`expected 8`); three entries, current desktop 2: `work area 30 40 800 700` before and after.
- **Builds:** `stack`, `p4` and `v2` on both branches, each as production build (upstream `Makefile`: `-g -O2 -Wall -Wextra -Werror ... -Werror=missing-prototypes`, plus Fedora 41 `%{optflags}`) and as ASan/UBSan build: all succeed, no warnings, no `-Wno-*` added (`logs/01-build.log`, `logs/22-build-v2.log`). v2 commit 1 alone also builds on both branches (`logs/25-build-v2-commit1-only.log`). (`logs/22-build-v2.log` ends with a failed rebuild of the P4 `gntdev` test shim because the P4 directory was not mounted for that run; the shim from `logs/01-build.log` was used and `qubes-guid` itself built fine.)
- **`git am --whitespace=error`:** all verified patches re-stacked cleanly on fresh upstream clones (same seven patches per branch as the P4 lane); both P4 files apply on the stack and on plain upstream; each P4 file also applies to the other branch's stack; both v2 files apply on the stack; both `-v2-upstream` files apply on plain upstream (`logs/00-stack-and-am.log`, `logs/20-make-v2-series.log`, `logs/21-make-v2-upstream.log`). Secret scan of all four v2 files: clean.

## 5. Threat-model placement (task 3)

**P4-01 (and the timing variant found here): `advisories/02-outside-threat-model-worth-fixing/`, not a QSB.**

- The attacker is a compromised qube, which is inside the Qubes threat model, and the trigger needs no user action. That alone does not meet the QSB bar.
- What was shown: the qube can hide the **title bar of its own window** and (P4 lane) grow it past the 90% override-redirect size limit. The 2-pixel border in the qube's own colour stays visible, and the window is still managed by the WM (Alt+F4 etc. work).
- Any qube can already, by design, show override-redirect popups with no title bar and only that coloured border, up to 90% of the work area. The extra gain is the last 10% and a missing title bar on a window the WM still manages. `qubes-guid`'s own warning text describes the 90% rule as protection against a window the user cannot close, not as a spoofing boundary.
- Not shown: spoofing another qube (the border colour stays the attacker's), hiding the dom0 panel on a real Qubes desktop, any effect with the Qubes-patched xfwm4, or anything on a live Qubes OS 4.3.2 dom0. Package freshness of dom0/templates was not checked (dom0 not used).
- Fix it anyway: it is a real inconsistency between `qubes-guid` and the WM, and the P4 v1 patch made it easier to trigger, on more window managers.

**P4-02: `02-outside-threat-model-worth-fixing/`, "no security impact demonstrated".** Only a dom0 X client (or another WM, or a stale property) can create the state; no qube can.

## 6. How to reproduce (on `aws`)

```bash
V=/srv/qubes-lab/runs/post-sat-20261204/verify-opus-p4
bash $V/work/vop4-stack.sh                        # rebuild stack, strict git am of P4 patches
podman run --rm --network=none -v $V:$V -v /srv/qubes-lab/runs/post-sat-20261204/p4-gui-x11:/srv/qubes-lab/runs/post-sat-20261204/p4-gui-x11:ro \
  -w $V localhost/verify-opus-s4-fc41c bash $V/work/vop4-build.sh stack-main p4-main v2-main stack-r43 p4-r43 v2-r43
# P4 v1 regression, no lab help: expect final_D1 around 26/30 for p4, 0/30 for v2
bash $V/work/vop4-run.sh t3-repro-p4 p4-main-asan xfwm4 unassisted 30
bash $V/work/vop4-run.sh t3-repro-v2 v2-main-asan xfwm4 unassisted 30
# forced order (lab-assisted): expect 10/10 for p4, 0/10 for v2
bash $V/work/vop4-run.sh t2-repro-p4 p4-main-asan xfwm4 forced-toctou 10 toctou
bash $V/work/vop4-run.sh t2-repro-v2 v2-main-asan xfwm4 forced-toctou 10 toctou
# i3 runs need network once for "dnf install i3" inside a throw-away container: work/vop4-i3.sh
```

(`vop4-build.sh` needs the branches `vop4-v2-main`/`vop4-v2-r43`; recreate them with `work/vop4-mkv2.sh` after `vop4-stack.sh`.)

## 7. Limits and open items

1. The hostile `anthropic/claude-fable-5-2` + direct `google/gemini-4-carbon` review of P4-01/P4-02 **and of the v2 patch** is still outstanding; this Opus QA does not replace it.
2. No live Qubes OS 4.3.2 dom0 test; WMs are stock Fedora 41 builds (no Qubes colour/label patches); KWin and non-reparenting WMs were not tested. With a non-reparenting WM, v2 relies on the WM ignoring a stale `MapRequest` for a window that became override-redirect; no frame exists there to be covered.
3. Every rate above is from 30 (or 10/5) attempts in one lab setup; treat them as "reproducible", not as exact probabilities.

## 8. Cleanup

Every test ran in a `podman run --rm` container with its own `Xvfb :98` (memory ≤ 4–6 GiB, ≤ 4 CPUs). After the last run: no `verify-opus-s4-fc41c` container running, no `Xvfb :98` on the host. Nothing was written to `/srv/qubes-lab/tracker`, `/srv/qubes-lab/repos`, other run directories or dom0. Local `/tmp/opencode` on `local-dispvm` only held small upload files, each removed after copying.

---

## Addendum (5 December 2026): cross-check with `verify-carbon-p4` and final consensus patch

**Question:** compare the sibling QA run's fixed patches (`verify-carbon-p4/patches-fixed/qubes-gui-daemon-p4-{main,r43}.patch`, tested there with Qubes-patched `xfwm4`/`i3`) with this review's v2, then test and save one final patch that combines the strongest parts of both.

**Result:** the final patch is `patches/final-qubes-gui-daemon-p4-{main,r43}.patch` (verified stack). For plain upstream use `patches/final-qubes-gui-daemon-p4-{main,r43}-upstream.patch`. It produced **0 bad states in every test**. The tests cover stock xfwm4, awesome, the sibling's Qubes-patched xfwm4 and i3, the forced-order shim, a paused WM, the stale-`MapNotify` sequence and the minimized-window (`IconicState`) sequence, on `main` and `release4.3`. All functional regression checks pass, and every variant builds with `-Wall -Wextra -Werror` and as ASan/UBSan builds. The sibling patch also had 0 bad states in all of these tests. The final patch adds the request-serial guard on top of it.

### A1. What each patch does

| Mechanism | Sibling patch (`verify-carbon-p4`) | This review's v2 | Final |
|---|---|---|---|
| Remember "our `MapRequest` may still be pending" | boolean `wm_map_pending`, set before each non-override-redirect `XMapWindow()`, **cleared by any `MapNotify`** for the window | flag **plus request serial**; cleared only by a `MapNotify` whose serial is at or after that `XMapWindow()` | v2 (serial) |
| When the flag is set or the window is in a frame | still changes attributes, but forces `override_redirect=0` and also updates `WM_TRANSIENT_FOR` | changes nothing, maps it again as a managed window | v2 |
| Parent check with `XQueryTree()` before granting `override_redirect=1` | yes | no (only the cached `local_frame_winid`) | **yes (from sibling)** |
| `MSG_UNMAP` of a framed window that is already unmapped (minimized, ICCCM `IconicState`) | `XWithdrawWindow()` (synthetic `UnmapNotify` to the root) only in that case | plain `XUnmapWindow()` (does nothing for that window; it stays framed and iconified in the WM) | **sibling's scoped `XWithdrawWindow()`**, gated by the serial-guarded flag |
| Window with `override_redirect` reparented into a frame (should never happen) | clears `override_redirect` in `process_xevent_reparent()` | nothing | **yes (from sibling)** |
| `moveresize_vm_window()` unmap+map path | sets `wm_map_pending` | sets flag + serial | v2 |
| P4 `map_state != IsUnmapped` check | kept (first, before the flag checks) | kept (after the flag/frame checks) | v2 order |

### A2. Stale `MapNotify` and the boolean flag

A `MapNotify` from an earlier map can still be in `qubes-guid`'s event queue when it sends a later `XMapWindow()`. `qubes-guid`'s main loop reads one X event, then one vchan message, so the qube's message flow decides how late an event is read. A boolean flag cleared by "any `MapNotify`" is then cleared too early. The request serial tells the two events apart (`ev->serial` is the last request of our connection that the server had processed when it made the event).

Test `tests/s08_stale_mapnotify.py` (lab-assisted: WM and `qubes-guid` paused with SIGSTOP to fix the order; stock xfwm4) used **logging-only instrumented builds** (branches `vop4-carbon-instr-main`, `vop4-v2-instr-main`; never exported):

| Build | Flag-clear decisions logged | End state |
|---|---|---|
| sibling patch + logging | **8 clears by a `MapNotify` older than the last `XMapWindow()`**, 2 by a newer one | 0/5 framed override-redirect windows |
| v2 + logging | 9 older `MapNotify` events **ignored, flag kept**; 6 newer ones cleared it | 0/5 |
| final (no logging) | – | 0/5 (xfwm4 `main` and `r43`; Qubes xfwm4 and i3 below) |

So the early clear happens, but **in this sequence it had no visible effect**. The sibling patch's frame check and `XQueryTree()` parent check still refused `override_redirect=1`. With the boolean flag, safety depends on those two checks alone. The remaining gap would be a WM framing the window between `XQueryTree()` and `XChangeWindowAttributes()`, the same kind of gap that P4 v1 had; no test produced it. The serial guard removes that dependency, so the final patch keeps it.

### A3. Why the final patch combines both

- **From v2:** serial-guarded pending flag. While a `MapRequest` may be pending or the window is framed, the final patch changes no attribute at all, so `WM_TRANSIENT_FOR` is not touched either.
- **From the sibling patch:**
  - **Scoped `XWithdrawWindow()`.** This is an ICCCM §4.1.4 conformance fix that v2 lacked. v2 was safe in the minimized-window test (0/5 bad states), but the WM kept the window framed and iconified after the qube had unmapped it, so the WM and `qubes-guid` disagreed (`withdrawn_after_unmap=0/5`).
  - **`XQueryTree()` parent check.** One extra round trip, only when the qube asks for `override_redirect=1`.
  - **Reparent guard.**

Every check with which v2 or the sibling patch refuses `override_redirect=1` is also in the final patch. The final pending flag is set at the same points as the sibling's boolean, and it is cleared in only a subset of the cases where the boolean is cleared.

### A4. Test results

Same setup as section 2. The extra WMs are the sibling run's **Qubes-patched** `xfwm4` 4.18.0 and `i3` 4.25.1 builds, used read-only from `verify-carbon-p4/prefix-wm` (mounted at `/work/prefix-wm:ro`). Stock Fedora i3 was not re-run for the final patch; the Qubes-patched i3 replaces it. New scenarios:

- `tests/s08_stale_mapnotify.py` (`tests/s08_stale_mapnotify.py`): stale `MapNotify` (section A2).
- `tests/s09_iconic.py` (`tests/s09_iconic.py`): minimize → `UNMAP` → `MAP(0)` → `UNMAP` → `MAP(1)` → fullscreen request (maximize) → move to (0,0); `pause=1` stops the WM for 20 ms around the last three messages. It also records whether the window left its frame after `UNMAP` (`withdrawn_after_unmap`).
- `tests/s10_reparent_guard.py` (`tests/s10_reparent_guard.py`): lab-only unit check of the reparent guard.

Bad states (framed, mapped, `override_redirect=1`), as count/attempts. `–` = not run.

| Test | WM | `stack` (no P4) | `p4` (v1) | v2 | sibling | **final `main`** | **final `r43`** |
|---|---|---|---|---|---|---|---|
| T1 WM paused across sequence | stock xfwm4 | – | 0/5 | 0/5 | – | **0/5** | **0/5** |
| T2 forced order (shim) | stock xfwm4 | – | 10/10 | 0/10 | 0/10 (`main`, `r43`) | **0/10** | **0/10** |
| T2 | Qubes xfwm4 | – | **10/10** | – | 0/10 | **0/10** | **0/10** |
| T2 | Qubes i3 | – | **10/10** | – | 0/10 | **0/10** | **0/10** |
| T2 | awesome | – | 10/10 | – | – | **0/10** | – |
| T3 back to back, no lab help | stock xfwm4 | 1/30 | 26/30 | 0/30 | 0/30 (`main`, `r43`) | **0/30** | **0/30** |
| T3 | Qubes xfwm4 | 0/30 | **24/30** | 0/30 | 0/30 | **0/30** | **0/30** |
| T3 | Qubes i3 | 0/30 | **27/30** | 0/30 | 0/30 | **0/30** | **0/30** |
| T3 | awesome | 0/30 | 28/30 | 0/30 | 0/30 | **0/30** | – |
| T4 framed, WM paused across `UNMAP → MAP(1)` | stock xfwm4 | – | 10/10 transient | 0/10 | 0/10 (`main`, `r43`) | **0/10** | **0/10** |
| T4 | Qubes xfwm4 / Qubes i3 | – | – | – | – | **0/10 / 0/10** | **0/10 / 0/10** |
| T5 as T4, no pause | stock xfwm4 | – | 0/30 | 0/30 | – | **0/30** | **0/30** |
| S03 original P4-01 reproducer | stock xfwm4 | 26/30 | 0/30 | 0/30 | – | **0/30** | **0/30** |
| S03 | Qubes xfwm4 | **24/30** | 0/30 | 0/30 | 0/30 | **0/30** | **0/30** |
| S03 | Qubes i3 | 0/30 | 0/30 | 0/30 | 0/30 | **0/30** | **0/30** |
| S08 stale `MapNotify` (lab-assisted) | stock xfwm4 | – | – | 0/5 (instrumented) | 0/5 (instrumented) | **0/5** | **0/5** |
| S08 | Qubes xfwm4 / Qubes i3 | – | – | – | – | **0/5 / 0/5** | – |
| S09 minimized window, no pause | stock xfwm4 | **5/5** | – | 0/5 | 0/5 (`main`, `r43`) | **0/5** | **0/5** |
| S09 with 20 ms WM pause | stock xfwm4 | **5/5** | – | 0/5 | 0/5 (`main`, `r43`) | **0/5** | **0/5** |
| S09, no pause | Qubes xfwm4 | **5/5** | **5/5** | 0/5 | 0/5 | **0/5** | **0/5** |
| S09 with pause | Qubes xfwm4 | – | – | – | – | **0/5** | **0/5** |
| S09, no pause / with pause | Qubes i3 | 0/5 (no pause) | 0/5 (no pause) | 0/5 (no pause) | 0/5 (no pause) | **0/5 / 0/5** | **0/5 / 0/5** |
| S09, no pause | awesome | – | – | – | – | **0/5** | – |

The S09 bad states on `stack` and `p4` are maximized to 1280x1000, about 98% of the 1280x1024 screen. That is above the 90% override-redirect limit.

ICCCM withdrawal check in S09 (window out of its frame after `MSG_UNMAP` of a minimized window):

| WM | `stack` | `p4` | v2 | sibling | final |
|---|---|---|---|---|---|
| stock xfwm4 | 0/5 | – | **0/5** (stays framed and iconified) | 5/5 | **5/5** (`main`, `r43`, both pause modes) |
| Qubes xfwm4 | 0/5 | 0/5 | **0/5** | 5/5 | **5/5** (`main`, `r43`, both pause modes) |
| Qubes i3 | 5/5 (i3 does not keep minimized windows framed) | 5/5 | 5/5 | 5/5 | **5/5** |
| awesome | – | – | – | – | **5/5** (`main`, no pause) |

Functional regression checks with the final patch:

| Check | stock xfwm4 | Qubes xfwm4 | Qubes i3 | awesome |
|---|---|---|---|---|
| P4 lane S05 (6 checks) | **6/6** `main`, `r43` | **6/6** `main`, `r43` | 5/6 (same failure on `stack`, `p4`, v2 and the sibling patch: i3 tiling + existing 90% rule) | – |
| S07 popup after completed unmap | **6/6** `main`, `r43` | **6/6** `main`, `r43` | 0/6 (same on the sibling patch; stock i3 also gave 0/6 on `stack`, `p4` and v2) | **6/6** |
| S01 popup border pixels | **1264/1264** `main`, `r43` | – | – | – |
| S06 `_NET_WORKAREA` (desktop 1, desktop 2, three entries) | **alive ×3** `main`, `r43` (desktop 2 kills `stack`) | – | – | – |
| S10 reparent guard (lab-only, no WM) | **PASS** `main`, `r43`: `override_redirect` 1 → 0 after a dom0 client reparents the window, log line `Cleared override_redirect ...`; v2 (no guard): stays 1 | | | |

The reparent guard never fired in any attack run of the final patch (0 log lines), because the other checks already refused every case.

No ASan/UBSan report in any `qubes-guid` log. The S08 instrumented builds are for the lab only: they add one `fprintf` and are never exported.

Logs: `logs/final/` (stock xfwm4, awesome, comparisons; summary `logs/34-final-matrix.log`), `logs/qwm/` (Qubes-patched WMs; summary `logs/35-qubes-wm-matrix.log`), `logs/s08-*-instr/`.

### A5. Build and `git am` checks for the final patch

- `git am --whitespace=error`: `final-qubes-gui-daemon-p4-main.patch` on the rebuilt verified `main` stack and `final-qubes-gui-daemon-p4-r43.patch` on the `release4.3` stack: OK (`logs/31-make-final-series.log`). The `-upstream` files apply on plain `origin/main` and `origin/release4.3`: OK (`logs/32-make-final-upstream.log`). They differ from the stack files only in one context line: the verified-stack patch `h03` adds an `XDeleteProperty(_NET_FRAME_EXTENTS)` line in `MSG_UNMAP`. The +/- lines are identical. The sibling's files also apply on the stack.
- Builds: final `main`/`r43` (stack), final commit 1 alone (`main`/`r43`) and final plain-upstream (`main`/`r43`), each as production build (upstream `-Wall -Wextra -Werror ... -Werror=missing-prototypes` + Fedora `%{optflags}`) and as ASan/UBSan build: all OK, no warnings, no `-Wno-*` added (`logs/33-build-final.log`).
- `git diff --check` clean. Both commits keep the author and the `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>` trailer; made with `GIT_MASTER=1`. The `main` and `r43` files differ only in hunk positions and object ids. Secret scan of all `final-*` files: clean.

### A6. Files

| File | Use |
|---|---|
| `patches/final-qubes-gui-daemon-p4-main.patch` | **final**, on the verified `main` stack |
| `patches/final-qubes-gui-daemon-p4-r43.patch` | **final**, on the verified `release4.3` stack |
| `patches/final-qubes-gui-daemon-p4-main-upstream.patch`, `...-r43-upstream.patch` | same change for plain upstream |
| `patches/qubes-gui-daemon-p4-{main,r43}-v2*.patch` | superseded by `final-*` (no ICCCM withdrawal of minimized windows) |

Commit 2 (`_NET_WORKAREA`) is unchanged in every version.

### A7. Limits and placement (unchanged)

- Still no live Qubes OS 4.3.2 dom0 test. The "Qubes-patched" WMs are the sibling run's builds on Xvfb, not a Qubes desktop. The hostile Fable + Gemini review of the final patch is still outstanding.
- Threat-model placement does not change: P4-01 and its timing variants belong in `02-outside-threat-model-worth-fixing` (not a QSB); P4-02 belongs in `02`, no security impact demonstrated.
- New in this addendum: the minimized-window sequence (S09) produces the same framed override-redirect end state on the unfixed stack (5/5, stock and Qubes xfwm4). The P4 v1 patch does not fix it (5/5 with Qubes xfwm4). The sibling's fix and the final patch do (0/5).
