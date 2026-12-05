# Defensive X11 ICCCM §4.1.4 Protocol Conformance and Regression QA Review (`qubes-gui-daemon` P4 patches)

**Date:** 5 December 2026 · **Reviewer:** `gemini-4-neon` (defensive X11 QA) · **Workspace:** `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p4/`  
**Reviewed patches:** `/srv/qubes-lab/runs/post-sat-20261204/p4-gui-x11/patches/qubes-gui-daemon-p4-{main,r43}.patch`  
**Updated patches exported:** `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p4/patches-fixed/qubes-gui-daemon-p4-{main,r43}.patch`

---

## Executive Summary

Testing the original `qubes-gui-daemon-p4-{main,r43}.patch` series against both **Qubes-patched `xfwm4` 4.18.0** and **Qubes-patched `i3` 4.25.1** on private `Xvfb :97` uncovered **two protocol-conformance gaps and one TOCTOU regression** in Commit 1 (`P4-01`, `handle_map()`), while confirming Commit 2 (`P4-02`, `update_work_area()`) is clean and bug-free:

1. **Original `P4-01` patch verdict — INCOMPLETE / REJECT AS-IS:**
   - The original patch added only a single `XGetWindowAttributes()` (`win_attr.map_state != IsUnmapped`) check in `handle_map()`.
   - **Gap 1 (X11 TOCTOU window — reproduces under normal scheduling with zero WM pause on both `xfwm4` and `i3`):** Issuing `XGetWindowAttributes()` inside `handle_map()` flushes the preceding `XMapWindow(OR=0)` and waits for a reply while the window is still `IsUnmapped`, then sends `XChangeWindowAttributes(CWOverrideRedirect=1)` afterward. Between that reply and the attribute update, `xfwm4` (`clientFrame()`) or `i3` (`manage_window()`, which does not grab the server and leaves the window `IsUnmapped` until `tree_render()`) can read `override_redirect=0` and frame the window just before `override_redirect=1` takes effect. On `rapid_remap_sub90` (normal scheduling, no `SIGSTOP`), this produced framed+`override_redirect=1` windows covering WM decorations in **11/20 (`main`)** and **8/20 (`release4.3`)** trials on `xfwm4-qubes` (actually regressing from `0/20` on `gd-pre` for that specific burst because `gd-pre` batched `MapWindow` and `ChangeWindowAttributes` in a single flush), and **11/20 (`main`)** and **10/20 (`release4.3`)** trials on `i3-qubes` (plus **2/12 `main` / 3/12 `r43`** under delayed WM scheduling with `SIGSTOP 20ms -> SIGCONT`).
   - **Gap 2 (ICCCM §4.1.4 `IconicState -> WithdrawnState` omission — 5/5 deterministic on `xfwm4-qubes` with and without WM pause):** `MSG_UNMAP` called `XUnmapWindow()` instead of `XWithdrawWindow()`. When a framed window is in `IconicState` (minimized via `MSG_WINDOW_FLAGS(WINDOW_FLAG_MINIMIZE)` -> `XIconifyWindow()`), `xfwm4` has already unmapped both frame and client (`map_state == IsUnmapped`), so `XUnmapWindow()` is a no-op and `xfwm4` never unframes the client. Subsequent `MSG_MAP(0) -> MSG_UNMAP -> MSG_MAP(1)` sees `IsUnmapped` in `handle_map()`, sets `override_redirect=1` on the still-framed window, and `xfwm4`'s `handleMapRequest()` sees the existing `Client *` and calls `clientShow(c, TRUE)` without checking `override_redirect`. Maximizing then yields a `1280x1000` (`97.0%` of screen, exceeding the 90% `gui-override-redirect-protection` cap) framed+`override_redirect=1` window in **5/5 trials** on both `main` and `release4.3`.
   - **Gap 3 (`moveresize_vm_window` 1→0 conversion path on `i3-qubes`):** When `handle_configure_from_vm()` forces an oversized override-redirect window back to managed (`override_redirect 1 -> 0`) and calls `XMapWindow()`, an immediate `MSG_UNMAP -> shrink -> MSG_MAP(1)` reproduced framed+`override_redirect=1` at `1276x1004` (`97.7%` of screen) on `p4fix-main` + `i3-qubes`.
   - **State desynchronization under delayed WM (`framed_unmap_remap_paused`):** Pausing `xfwm4` for 20ms across `MSG_UNMAP -> MSG_MAP(1)` on a framed window left **5/5** windows unmapped on the X server while `qubes-guid` tracked `is_mapped=1`.

2. **Updated ICCCM §4.1.4 fix (`patches-fixed/qubes-gui-daemon-p4-{main,r43}.patch`) — VERIFIED PASS:**
   - Adds targeted ICCCM §4.1.4 `XWithdrawWindow()` in `MSG_UNMAP` when withdrawing a framed managed window that is already `IsUnmapped` on the X server (while retaining plain `XUnmapWindow()` for mapped/unframed/pending windows so rapid `UNMAP -> MAP` bursts do not emit duplicate `UnmapNotify` events that trigger an `i3` container-close quirk).
   - Tracks `wm_map_pending` across non-`override_redirect` `XMapWindow()` calls in both `handle_map()` and `moveresize_vm_window()` (cleared on `MapNotify` in `process_xevent_mapnotify()` before the `is_mapped` early return).
   - Queries parent window ownership via `XQueryTree()` in `handle_map()` whenever `override_redirect=1` is requested (zero extra round trips for normal managed windows) and keeps `override_redirect=0` while mapped, framed (`local_frame_winid != 0` or `parent != root_win`), or awaiting `MapNotify`.
   - Clears `override_redirect=0` in `process_xevent_reparent()` if a window is ever reparented into a WM frame (`ev->parent != g->root_win`), ensuring `ConfigureWindow` stays redirected to the WM even under multi-`MapRequest` pipelines.
   - **Results:** **0 mismatches / 0 decoration overlaps / 0 >90% bypasses / 0 desyncs** across every test scenario on both `main` and `release4.3`, both `xfwm4-qubes` and `i3-qubes`, both ASan/UBSan and `-O2` production builds; **12/12** GTK/Qt popup, dialog, and rapid remap regression checks passing on all 4 branch×WM pairs; **6/6** `P4-02` checks passing on both branches; **0 compiler warnings** under GCC (`-Wall -Wextra -Werror` ASan/UBSan and `-O2`) and Clang (`-std=gnu2x -Wall -Wextra -Werror`); **0 ASan/UBSan diagnostics**.

3. **Classification (`QSB` vs `non-QSB`):**
   - **`P4-01`:** **MEDIUM, inside the Qubes OS GUI threat model** — **not yet QSB-ready** (see Section 5 for the strict QSB bar analysis: the 2-pixel Qubes label border drawn by `qubes-guid` remains visible at the edges, live dom0 reproduction has not been run in this lane, and cross-family Fable review is still pending).
   - **`P4-02`:** **LOW, outside the Qubes OS threat model — non-QSB** (dom0-local robustness only; no security impact demonstrated; clean upstream fix).

---

## 1. Test Environment & Evidence Tier

- **Container image:** `localhost/verify-opus-s4-fc41c` (Fedora 41, `gcc 14.3.1`, `clang 19.1.7`, `Xvfb 21.1.21`), isolated via `podman run --rm --network=none` with private `Xvfb :97` (`1280x1024x24`).
- **Real binaries exercised:**
  - `qubes-guid` built from the stacked `p4-main` (`f5ee70b`) and `p4-r43` (`d517154`) trees in three states: `gd-pre-{main,r43}`, `gd-p4fix-{main,r43}`, and `gd-v2fix-{main,r43}` (plus `-O2` production builds `gd-v2fix-prod-{main,r43}`).
  - **Qubes-patched `xfwm4` 4.18.0** (`/work/prefix-wm/bin/xfwm4`, built from `xfwm4-4.18.0.tar.bz2` with Qubes label/titlebar patches including `s4`).
  - **Qubes-patched `i3` 4.25.1** (`/work/prefix-wm/bin/i3`, built from `i3-4.25.1.tar.xz` with Qubes patches including `s4`).
- **Lab assistance (emulated):** Guest GUI agent (`/p4/tests/p4agent.py` over real `qubes-core-vchan-socket`) and `/dev/xen/gntdev` (`p4-fakegnt.so` memfd shim). **No live Qubes OS 4.3.2 dom0 test** was performed (out of scope for this QA workspace).
- **Test harnesses created (inside `/work/tests/`):**
  - `/work/tests/icccm_map_sequence_test.py` — ICCCM §4.1.4 map/unmap/remap conformance suite covering normal scheduling, sub-90% rapid bursts, delayed WM scheduling (`SIGSTOP 20ms -> SIGCONT`), `IconicState` withdrawal, and framed unmap/remap under paused WM.
  - `/work/tests/gtk_qt_and_p402_regression.py` — 12-case GTK/Qt popup, dialog, rapid hide/show, `WM_TRANSIENT_FOR`, minimized withdrawal, oversized OR→managed conversion, and double-`MapRequest` pipeline regression suite, plus 6-case `P4-02` `_NET_WORKAREA`/`_NET_CURRENT_DESKTOP` verification suite.

---

## 2. Task 1 Results — ICCCM §4.1.4 Window-Mapping Conformance Matrix

A **mismatch** is defined as a viewable window that is simultaneously reparented into a WM frame (`parent != root_win`) and has `override_redirect == 1`. `covers_deco` records whether the client window geometry overlaps the WM frame decoration (`cx < 0 || cy <= 2 || cx + cw > fw || cy + ch > fh`).

### 2.1 Qubes-Patched `xfwm4` 4.18.0 (`xfwm4-qubes`)

| Scenario | `gd-pre-main` | `gd-pre-r43` | `gd-p4fix-main` (orig) | `gd-p4fix-r43` (orig) | `gd-v2fix-main` (new) | `gd-v2fix-r43` (new) | `gd-v2fix-prod-main` (`-O2`) |
|---|---|---|---|---|---|---|---|
| `rapid_remap` (10 trials, normal scheduling: `MAP(0)→UNMAP→CONF(SW,SH)×2→MAP(1)`) | **7/10** mismatch (`covers_deco=7`, `99.3%` screen, `91.4%` titlebar) | **7/10** mismatch (`covers_deco=7`, `99.3%` screen, `91.4%` titlebar) | 0/10 | 0/10 | **0/10** | **0/10** | **0/10** |
| `rapid_remap_sub90` (20 trials, normal scheduling, 0–3000µs: `MAP(0)→UNMAP→MAP(1)` + configure ack) | 0/20 | 0/20 | **11/20** mismatch (`covers_deco=11`, `89.9%` titlebar) | **8/20** mismatch (`covers_deco=8`, `89.9%` titlebar) | **0/20** | **0/20** | **0/20** |
| `delayed_wm_queued_map` (12 trials, `SIGSTOP 20ms → SIGCONT`, pre-delays 0–3000µs) | 0/12 (4 unframed OR, 8 unmapped desync) | 0/12 (6 unframed OR, 6 unmapped desync) | 0/12 (6 unframed OR, 6 unmapped desync) | 0/12 (6 unframed OR, 6 unmapped desync) | **0/12** (0 desync; all 12 framed `ovr=0`) | **0/12** (0 desync; all 12 framed `ovr=0`) | **0/12** (0 desync) |
| `iconic_withdraw_remap` (`pause=False`, 5 trials: `MINIMIZE→UNMAP→MAP(0)→UNMAP→MAP(1)→MAX`) | **5/5** mismatch (`over90=5/5`, `97.0%` screen) | **5/5** mismatch (`over90=5/5`, `97.0%` screen) | **5/5** mismatch (`over90=5/5`, `97.0%` screen) | **5/5** mismatch (`over90=5/5`, `97.0%` screen) | **0/5** (`after_unmap` cleanly unframed) | **0/5** (`after_unmap` cleanly unframed) | **0/5** |
| `iconic_withdraw_remap` (`pause=True`, 5 trials, `SIGSTOP 20ms → SIGCONT`) | **5/5** mismatch (`over90=5/5`, `97.0%` screen) | **5/5** mismatch (`over90=5/5`, `97.0%` screen) | **5/5** mismatch (`over90=5/5`, `97.0%` screen) | **5/5** mismatch (`over90=5/5`, `97.0%` screen) | **0/5** | **0/5** | **0/5** |
| `framed_unmap_remap_paused` (5 trials: framed → `SIGSTOP` → `UNMAP→MAP(1)` → `SIGCONT`) | 0/5 mismatch (**5/5** unmapped desync) | 0/5 mismatch (**5/5** unmapped desync) | 0/5 mismatch (**5/5** unmapped desync) | 0/5 mismatch (**5/5** unmapped desync) | **0/5** mismatch (**0/5** desync) | **0/5** mismatch (**0/5** desync) | **0/5** mismatch (**0/5** desync) |

### 2.2 Qubes-Patched `i3` 4.25.1 (`i3-qubes`)

| Scenario | `gd-pre-main` | `gd-pre-r43` | `gd-p4fix-main` (orig) | `gd-p4fix-r43` (orig) | `gd-v2fix-main` (new) | `gd-v2fix-r43` (new) | `gd-v2fix-prod-r43` (`-O2`) |
|---|---|---|---|---|---|---|---|
| `rapid_remap` (10 trials, single tiled window >90%) | 0/10 | 0/10 | 0/10 | 0/10 | **0/10** | **0/10** | **0/10** |
| `rapid_remap_sub90` (20 trials, normal scheduling with companion window, 0–3000µs) | **5/20** mismatch (`covers_deco=5`, `91.1%` titlebar) | **4/20** mismatch (`covers_deco=4`, `91.1%` titlebar) | **11/20** mismatch (`covers_deco=11`, `91.1%` titlebar) | **10/20** mismatch (`covers_deco=10`, `91.1%` titlebar) | **0/20** | **0/20** | **0/20** |
| `delayed_wm_queued_map` (12 trials, `SIGSTOP 20ms → SIGCONT`, pre-delays 0–3000µs) | **3/12** mismatch (`covers_deco=3`, `91.1%` titlebar) | **4/12** mismatch (`covers_deco=4`, `91.1%` titlebar) | **2/12** mismatch (`covers_deco=2`, `91.1%` titlebar) | **3/12** mismatch (`covers_deco=3`, `91.1%` titlebar) | **0/12** (all 12 framed `ovr=0`) | **0/12** (all 12 framed `ovr=0`) | **0/12** |
| `iconic_withdraw_remap` (`pause=False`/`True`, 5+5 trials) | 0/10 (i3 ignores `IconicState`) | 0/10 | 0/10 | 0/10 | **0/10** | **0/10** | **0/10** |
| `framed_unmap_remap_paused` (5 trials) | 0/5 | 0/5 | 0/5 | 0/5 | **0/5** | **0/5** | **0/5** |
| Oversized OR→managed (`moveresize_vm_window`) + rapid shrink + `MAP(1)` | 0/1 | — | **1/1 FAIL** (`framed=True, ovr=1, 1276x1004` = `97.7%` screen) | — | **PASS (0/1)** | **PASS (0/1)** | — |
| Double `MapRequest` pipeline | **1/1 FAIL** (`framed=True, ovr=1, 1276x1004` = `97.7%` screen) | — | 0/1 | — | **PASS (0/1)** | **PASS (0/1)** | — |

### 2.3 Root-Cause Note on `i3` and `XWithdrawWindow()` in Rapid Bursts

During initial prototyping of `v2fix`, unconditionally calling `XWithdrawWindow()` on every non-override-redirect `MSG_UNMAP` caused a **20x zero-delay burst `UNMAP -> MAP(0)` regression on `i3`** (the window ended unmapped). Inspecting `/work/logs/reg-v2fix-main-i3/wm.log` revealed why: `i3`'s `tree_close_internal()` (`src/tree.c:228-235`) clears `con->window`'s event mask before calling `xcb_unmap_window(con->window)`, but leaves `SubstructureNotifyMask` on the old `con->frame`. When duplicate synthetic `UnmapNotify` events arrive during a zero-delay burst, `i3` closes containers repeatedly and queues delayed `UnmapNotify` events from old frames behind the final `MapRequest`, closing the final container.

Scoping `XWithdrawWindow()` in `MSG_UNMAP` strictly to the ICCCM §4.1.4 `IconicState -> WithdrawnState` condition (`was_mapped && !vm_window->wm_map_pending && vm_window->local_frame_winid != 0` and `XGetWindowAttributes()` reporting `IsUnmapped`) completely eliminated that `i3` regression while cleanly unframing iconified windows on `xfwm4` (`icon=(framed=True, map=0) -> after_unmap=(framed=False, map=0)`).

---

## 3. Task 2 Results — Functional Regressions, `P4-02`, and Strict Compilation

### 3.1 GTK/Qt Popup, Dialog & Lifecycle Regression Suite (`gtk_qt_and_p402_regression.py gui`)

All **12/12** checks passed on **all 4** configurations (`gd-v2fix-main` and `gd-v2fix-r43` × `xfwm4-qubes` and `i3-qubes`), with `SCENARIO_RC=0`, `GUID_STATE_AT_END=running`, `GUID_RC=0`:

1. Managed window maps and is framed (`ovr=0`).
2. 10 repeated hide/show cycles (30ms interval) end mapped and framed.
3. 20 zero-delay burst `UNMAP -> MAP(0)` cycles end mapped and framed (both `xfwm4-qubes` and `i3-qubes`).
4. Normal OR popup (`CREATE(OR=1) -> MAP(1) -> UNMAP -> MAP(1)`) stays viewable, unframed, `ovr=1`, with intact 2px label border (`784/784` pixels).
5. GTK/Qt menu/tooltip pattern (`CREATE(OR=0) -> MAP(1) -> UNMAP -> MAP(1)` without prior managed map) stays viewable, unframed, `ovr=1`, with intact 2px label border (`904/904` pixels).
6. Managed window -> completed unmap -> resize within 90% -> `MAP(1)` still allowed (`s05(d)` preserved).
7. Dialog with `WM_TRANSIENT_FOR` maps framed with the `WM_TRANSIENT_FOR` property intact.
8. `WM_TRANSIENT_FOR` dialog close (`UNMAP`) and reopen (`MAP(0)`) remaps cleanly framed.
9. Race followed by honest `MAP(0)` ends framed, and subsequent `UNMAP` cleanly unmaps it (`s05(f)` preserved).
10. Minimized (`WINDOW_FLAG_MINIMIZE`) managed window -> `UNMAP` withdraws WM frame cleanly -> subsequent `MAP(1)` maps unframed `ovr=1`.
11. Oversized OR popup forced `1 -> 0` by `validate_override_redirect()`/`moveresize_vm_window()` + rapid `UNMAP -> shrink -> MAP(1)` never ends framed+OR.
12. Double `MapRequest` pipeline never ends framed+OR.

### 3.2 `P4-02` (`update_work_area` `_NET_CURRENT_DESKTOP` / `_NET_WORKAREA` Bounds)

Tested via `gtk_qt_and_p402_regression.py p402` on private `Xvfb :97` (`WM=none`):

| Check | `gd-pre-main` | `gd-pre-r43` | `gd-v2fix-main` | `gd-v2fix-r43` |
|---|---|---|---|---|
| 3 work-area entries, `current_desktop=2` applies `(30, 40, 800, 700)` (verified via `force_on_screen` clamping OR popup to `(30, 40)`) | PASS | PASS | **PASS** | **PASS** |
| 1 work-area entry, `current_desktop=1` (offset at exact end) stays alive | PASS | PASS | **PASS** | **PASS** |
| 1 work-area entry, `current_desktop=2` (offset past end) stays alive | **FAIL** (`BadValue` exit, `GUID_RC=1`) | **FAIL** (`BadValue` exit, `GUID_RC=1`) | **PASS** | **PASS** |
| 1 work-area entry, `current_desktop=1000` stays alive | **FAIL** (exited) | **FAIL** (exited) | **PASS** | **PASS** |
| Old work area `(30, 40)` preserved after invalid short `_NET_WORKAREA` | **FAIL** (exited) | **FAIL** (exited) | **PASS** | **PASS** |
| Deleted `_NET_WORKAREA` falls back to root `(0, 0, 1280, 1024)` | **FAIL** (exited) | **FAIL** (exited) | **PASS** | **PASS** |
| **Total** | **2/6** | **2/6** | **6/6** | **6/6** |

Code audit of Commit 2 (`update_work_area`): `current_desktop <= max_display_width` (`1UL << 20`), so `work_area_items = (current_desktop + 1UL) * 4 <= 4,194,308` cannot overflow `unsigned long` or X11's 32-bit `long_length`; `act_fmt == 32` and `nitems == work_area_items` are verified before indexing `scratch + current_desktop * 4`; `scratch` is freed on all error and normal paths.

### 3.3 Strict Compilation, Patch Application, Sanitizers & Secret Scan

- **Patch application (`git am --whitespace=error`):**
  - Clean on fresh clones of stacked `p4-main` (`f5ee70b`) and `p4-r43` (`d517154`): **PASS (zero fuzz, zero whitespace issues)**.
  - Note on unstacked upstream `origin/main` / `origin/release4.3`: Commit 1 touches lines adjacent to two earlier verified-stack commits (`6912105` in `handle_map()` and `e5a1baf` in `MSG_UNMAP`), so rebasing onto unstacked upstream requires resolving those two context lines; on the verified patch stack both commits apply cleanly.
- **Compiler builds (zero warnings, zero `-Wno-*` added):**
  - `gcc 14.3.1` (`-O1 -g -fno-omit-frame-pointer -Wall -Wextra -Werror -Werror=missing-prototypes -fsanitize=address,undefined`): **PASS** on `main` and `r43`.
  - `gcc 14.3.1` production (`-O2 -g -Wall -Wextra -Werror -Werror=missing-prototypes`): **PASS** on `main` and `r43`.
  - `clang 19.1.7` (`-std=gnu2x -O1 -g -fno-omit-frame-pointer -Wall -Wextra -Werror -Werror=missing-prototypes -fsanitize=address,undefined` on `xside.c`, omitting upstream `Makefile`'s linker flag `-pie` on `-c` compile): **PASS** on `main` and `r43`.
- **Runtime sanitizers:** `grep` across all `qa5-*`, `reg2-*`, and `p402-final-*` logs reported **0** ASan/UBSan diagnostics.
- **Secret scan:** `patches-fixed/qubes-gui-daemon-p4-{main,r43}.patch` clean.

---

## 4. Updated Patches & Artifacts

All files are strictly contained inside `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p4/`:

- `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p4/patches-fixed/qubes-gui-daemon-p4-main.patch` (2 commits: ICCCM §4.1.4 + WM state fix, and `update_work_area` bounds fix; `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`)
- `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p4/patches-fixed/qubes-gui-daemon-p4-r43.patch` (same 2 commits for `release4.3`)
- `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p4/build-v2fix.sh`
- `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p4/tests/icccm_map_sequence_test.py`
- `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p4/tests/gtk_qt_and_p402_regression.py`
- Verification logs: `/work/logs/{qa3,qa5,reg2,p402-final,prod}-*`

---

## 5. QSB vs Non-QSB Classification

| Finding | Threat-Model Scope | Severity | QSB Classification | Rationale |
|---|---|---|---|---|
| **P4-01** (`handle_map` / `MSG_UNMAP` ICCCM §4.1.4 & WM framing state mismatch) | **Inside** Qubes OS GUI threat model (compromised guest qube degrades dom0 GUI origin indicators and bypasses the 90% `gui-override-redirect-protection` cap on both default `xfwm4` and `i3`) | **MEDIUM** | **Not yet QSB-ready** (recommended as **non-QSB / security hardening** unless live dom0 testing + cross-family Fable review confirm QSB threshold) | 1. **Partial visual mitigation remains:** `qubes-guid`'s own 2-pixel colored label border (`BORDER_WIDTH=2`) remains visible around all four edges of the window, and the WM still manages the frame (e.g. `Alt+F4` still reaches the WM). However, the `[qube]` title bar is completely hidden (`89.9%–91.4%` of the titlebar band becomes qube-controlled pixels, leaving only the 2px top border) and the 90% override-redirect size cap is bypassed (`97.0%–99.3%` screen coverage).<br>2. **Evidence tier:** Verified end-to-end against real `qubes-guid`, Qubes-patched `xfwm4` 4.18.0, and Qubes-patched `i3` 4.25.1 on `Xvfb` with emulated vchan/gntdev; not yet confirmed on live Qubes OS 4.3.2 dom0.<br>3. **Action:** Supersede `p4-gui-x11/patches/qubes-gui-daemon-p4-{main,r43}.patch` with `verify-carbon-p4/patches-fixed/qubes-gui-daemon-p4-{main,r43}.patch` before any upstream submission or dom0 verification. |
| **P4-02** (`update_work_area` `BadValue` exit when `_NET_CURRENT_DESKTOP` exceeds `_NET_WORKAREA`) | **Outside** Qubes OS threat model (dom0-local root properties only; no qube can trigger it; neither `xfwm4` 4.18.0 nor `i3` 4.25.1 publishes this state) | **LOW** | **Non-QSB (no security impact demonstrated)** | Clean dom0-local robustness improvement preventing simultaneous `qubes-guid` exits if a dom0 WM or tool writes inconsistent desktop properties. Worth submitting upstream as a regular bug fix. |

---

## 6. Cleanup Verification

All test runs executed inside ephemeral `podman run --rm --network=none` containers with private `Xvfb :97`. Verified on `aws` after completion: zero leftover `Xvfb :97`, `xfwm4`, `i3`, or `qubes-guid` processes; no files modified outside `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p4/`.
