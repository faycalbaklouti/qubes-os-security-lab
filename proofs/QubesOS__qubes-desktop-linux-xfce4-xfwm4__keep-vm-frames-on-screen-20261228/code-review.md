# Independent Cross-Family Code & Shape Review (Round 2, Removal-Only) - W5-1-01 (`QubesOS/qubes-desktop-linux-xfce4-xfwm4`)

- **Reviewer model:** Gemini 4 Neon (independent cross-family review; Round-2 code written by Claude Sonnet 5.6/5.5)
- **Repository:** `/tmp/deep-races-20261227/fix-w5-1-01-xfwm4/repo`
- **Branch / Commit:** `fix/constrain-qubes-configure-request` (`52a144925f5eba4b9e138eb143c7ca555919c585`, 1 commit on `origin/main` `4ff19c6e6061e5f4fcdc754cedd1512a5eaff76f`)
- **Reviewed Tree (`git rev-parse HEAD^{tree}`):** `7c638e32ee6116c4e954dc1a864d06a82c0b65bc`
- **Verified Binary:** `/tmp/deep-races-20261227/fix-w5-1-01-xfwm4/xfwm4-patched-fc41` (SHA256 `13ca8a93ed6e03ed52f6a77a87ca59fbacddfb47eaa8eef5f3f93479eecfbfa8`, bit-identical to `./usr/bin/xfwm4` extracted from `rpmbuild/RPMS/x86_64/xfwm4-4.18.0-4.fc41.x86_64.rpm`)
- **Verdict:** **`SHIP`** (shape verdict: `ship` on tree `7c638e32ee6116c4e954dc1a864d06a82c0b65bc`)

---

## Executive Summary

All three Round-1 blocking bypasses (plus Finding 4) are cleanly and completely closed in commit `52a144925f5eba4b9e138eb143c7ca555919c585` (`HEAD^{tree}` `7c638e32ee6116c4e954dc1a864d06a82c0b65bc`). Moving the workarea fit into the state owner `clientConfigure()` via the bounded `clientFitWorkarea()` helper and adding `CFG_KEEP_VISIBLE` on VM paths in `clientMoveResizeWindow()` and `clientGetWMNormalHints()` removes the Round-1 `mask`-gating bug, monitor-center divergence, `PMinSize`/`PBaseSize` override, and unchecked `myScreenMaxSpaceForGeometry()` gap.

Independent live verification against the rebuilt RPM binary `xfwm4-patched-fc41` passed 45/45 built-in checks (0 failures), 45/45 built-in checks under ASan/UBSan (0 failures, 0 sanitizer reports), 40/40 independent adversarial probe checks across single/mixed/mixed-rev/multi-panel layouts (including 540 dense boundary points, 31/31 single-layout checks under ASan/UBSan with 0 sanitizer reports, and live XTest interactive title-bar drags on both single and mixed monitors), and 24/24 checks on a 3-monitor 3-hop cascade layout (`1024x600 + 1280x720 + 1920x1080`). All packaging, `--fuzz=0` (`4.18.0` and `4.20.0`), `debian-quilt`, `git status`, and `style-check` checks pass with `0 failures, 0 warnings`.

---

## Round-1 Finding Closure (Empirically Verified Live on `xfwm4-patched-fc41`)

### 1. Move-only and same-size `ConfigureRequest` bypass -> CLOSED
- **Code check:** `clientFitWorkarea()` runs unconditionally inside `clientConfigure()`'s constrain block (not gated on `mask & CWWidth` / `CWHeight`), and `clientConfigure()`'s existing reconciliation (`c->width != pwidth`, `c->height != pheight`) adds `CWWidth`/`CWHeight` to `mask`.
- **Observed live on `xfwm4-patched-fc41`:**
  - `mixed` (`1920x1080+0+0` + `1280x720+1920+0`):
    - Step 1 fill Monitor 0: `frame=(0,0) 1920x1080 [r=1920,b=1080] client=(5,29) 1910x1046`
    - Step 2 same-size `XMoveResizeWindow(1925, 29, 1910, 1046)`: `frame=(1920,0) 1280x720 [r=3200,b=720] client=(1925,29) 1270x686`
    - Step 2 move-only `XMoveWindow(1925, 29)`: `frame=(1920,0) 1280x720 [r=3200,b=720] client=(1925,29) 1270x686`
    - Straddle move-only `XMoveWindow(1200, 29)` (center shifts from Monitor 1 back to Monitor 0): `frame=(640,29) 1280x720 [r=1920,b=749]` (inside Monitor 0)
  - `single` (`1280x800` with 31 px top panel):
    - Initial map `1300x500`: `frame=(0,31) 1310x534 [r=1310,b=565] client=(5,60) 1300x500`
    - Same-size `XMoveResizeWindow(-10, 60, 1300, 500)`: `frame=(0,60) 1280x534 [r=1280,b=594] client=(5,89) 1270x500`
    - Move-only `XMoveWindow(-10, 60)`: `frame=(0,60) 1280x534 [r=1280,b=594]`
    - Y-only `XMoveWindow(0, 51)`: `frame=(0,51) 1280x534 [r=1280,b=585]`

### 2. Single-`ConfigureRequest` monitor-boundary straddle -> CLOSED
- **Code check:** `clientFitWorkarea()` uses the exact same frame-center lookup as `clientConstrainPos()` (`frameExtentX(c) + frameExtentWidth(c) / 2`, `frameExtentY(c) + frameExtentHeight(c) / 2`) and loops up to `myScreenGetNumMonitors(screen_info)` times. Because shrinking is monotonic (`MIN`) and a monitor's workarea depends only on that monitor, each monitor can shrink the window at most once, guaranteeing convergence onto a size that fits the exact monitor `clientConstrainPos()` selects.
- **Observed live on `xfwm4-patched-fc41`:**
  - `mixed-rev` (`1280x720+0+0` + `1920x1080+1280+0`):
    - Exact R1 reproducer `XMoveResizeWindow(200, 50, 2400, 1040)`: `frame=(0,0) 1280x720 [r=1280,b=720] client=(5,29) 1270x686`
    - Independent dense boundary sweep (`x` in `[-100..1400]` step 50 x 4 widths x 3 heights): `0/372` failures
  - `multi-panel` (`1920x1080+0+0` with 31 px top panel + `1920x1080+1920+0` without panel):
    - Exact R1 reproducer (`frameX=955`, `XMoveResizeWindow(955, 0, 2000, 1046)`): `frame=(0,31) 1920x1049 [r=1920,b=1080] client=(5,60) 1910x1015`
    - Raw `XMoveResizeWindow(950, 0, 2000, 1046)`: `frame=(0,31) 1920x1049 [r=1920,b=1080]`
    - Raw `XMoveResizeWindow(960, 0, 2000, 1046)`: `frame=(1920,0) 1920x1080 [r=3840,b=1080]` (lands cleanly on panel-free Monitor 1)
    - Independent fine boundary sweep (`x` in `{940..1920}` x 3 y values x 4 widths): `0/168` failures
  - 3-monitor 3-hop cascade (`1024x600+0+0` + `1280x720+1024+0` + `1920x1080+2304+0`):
    - Single request `XMoveResizeWindow(300, 0, 4100, 1040)` cascades Monitor 2 -> Monitor 1 -> Monitor 0 and converges to `frame=(0,0) 1024x600`; `24/24` pass.

### 3. `WM_NORMAL_HINTS` `PMinSize` / `PBaseSize` override -> CLOSED
- **Code check:** `clientFitWorkarea()` runs in `clientConfigure()` after `clientCheckWidth()`/`clientCheckHeight()`, so `PMinSize`/`PBaseSize` cannot undo the fit on `ConfigureRequest`. In `clientGetWMNormalHints(c, TRUE)`, non-dom0 windows set `flags |= CFG_KEEP_VISIBLE` (without adding `CFG_REQUEST`, preserving `PResizeInc` rounding behavior), and `clientConfigure()` enters the constrain block when `(flags & CFG_CONSTRAINED) && (flags & (CFG_REQUEST | CFG_KEEP_VISIBLE))`.
- **Observed live on `xfwm4-patched-fc41` (`single` 1280x800 + 31 px top panel):**
  - Pre-map `PMinSize 3000x2000` -> initial title visible `frame=(0,31) 3010x2034`; then `ConfigureRequest(-10, -1, 1300, 820)` -> `frame=(0,31) 1280x769 [r=1280,b=800]`.
  - Pre-map `PBaseSize 3000x2000` + `ConfigureRequest(-10, -1, 1300, 820)` -> `frame=(0,31) 1280x769 [r=1280,b=800]`.
  - Post-map `PMinSize 3000x2000` property change alone -> `frame=(0,31) 1280x769`; follow-up `XMoveWindow(-50, -50)` -> `frame=(0,31) 1280x769`.
  - Post-map `PBaseSize 3000x2000` property change alone -> `frame=(0,31) 1280x769`.
  - Post-map `PMinSize 3000x2000` while maximized -> unmaximizes and fits to `frame=(0,31) 1280x769`.
  - Post-map `PMinSize 800x600` (fits workarea) -> honored (`client=800x600`, `frame=(435,166) 810x634`).
  - Post-map `PMaxSize 600x400` while maximized -> unmaximizes to `client=600x400`, `frame=(0,31) 610x434`.

### 4. Unchecked `myScreenMaxSpaceForGeometry()` return value and negative dimension guard -> CLOSED
- **Code check:** `clientFitWorkarea()` checks `if (!myScreenMaxSpaceForGeometry (screen_info, &rect, &full)) return;` before calling `geometryMaxSpace()`, and floors client dimensions at `1` (`MAX (1, full.width - frameExtentLeft (c) - frameExtentRight (c))` and equivalent for height).

---

## Controls & Extended Adversarial Verification Matrix

All checks below ran live against `/tmp/deep-races-20261227/fix-w5-1-01-xfwm4/xfwm4-patched-fc41` (and single-layout checks also ran under `build/fc41-asan-r2/src/xfwm4` with 0 ASan/UBSan diagnostics):

| Check | Result | Live Observation (`xfwm4-patched-fc41`) |
|---|---|---|
| Black-label `vault` (`_QUBES_LABEL_COLOR=0x000000` + `_QUBES_LABEL=8`) | **PASS** | `frame=(0,31) 1280x769 client=(5,60) 1270x735` |
| Black-label `vault` (`_QUBES_LABEL=8` alone) | **PASS** | `frame=(0,31) 1280x769 client=(5,60) 1270x735` |
| Black-label `vault` (`_QUBES_LABEL_COLOR=0x000000` alone) | **PASS** | `frame=(0,31) 1280x769 client=(5,60) 1270x735` |
| Bogus `_QUBES_LABEL=99` (fail-safe to red) | **PASS** | `frame=(0,31) 1280x769 client=(5,60) 1270x735` |
| `dom0` control (`ConfigureRequest(-10,-1,1300,820)` & `PMinSize 3000x2000`) | **PASS** | `frame=(-15,-30) 1310x854` and `frame=(-15,-30) 3010x2034` (untouched) |
| Fullscreen control (`ConfigureRequest(-10,-1,3000,2000)`) | **PASS** | `frame=(0,0) 1280x800 client=(0,0) 1280x800` (untouched) |
| Interactive user drag control (live XTest title-bar drag, `single`) | **PASS** | `400x300` VM window dragged partly off right/bottom edges: `frame=(995,668) 410x334 [r=1405,b=1002] client=400x300` (not shrunk, not snapped back) |
| Interactive user drag control (live XTest title-bar drag, `mixed`) | **PASS** | `1910x1046` VM window dragged from Monitor 0 (`1920x1080`) onto Monitor 1 (`1280x720`): `frame=(2000,0) 1920x1080 client=1910x1046` (not shrunk) |
| Shaded VM window + `ConfigureRequest(3000x2000)` + unshade | **PASS** | Shaded `frame=(0,31) 1280x34`; after unshade `frame=(0,31) 1280x769` |
| Partially maximized (`MAXIMIZED_HORZ` only / `MAXIMIZED_VERT` only) + `ConfigureRequest(3000x2000)` | **PASS** | Both unmaximize and fit `frame=(0,31) 1280x769` |
| `_NET_MOVERESIZE_WINDOW` `ClientMessage` (`-15,-30,1300,820`) | **PASS** | `frame=(0,31) 1280x769` |
| `ConfigureRequest` sent directly on `c->frame` (`events.c:1306`) | **PASS** | `frame=(0,31) 1280x769` |
| `SouthEastGravity` + `XResizeWindow(3000,2000)` | **PASS** | `frame=(0,31) 1280x769` |
| `USPosition\|PPosition` initial map (`1300x500` and `PMinSize 3000x2000` at `-10,-1`) | **PASS** | Title bar visible on workarea (`fy=31`, `fx=0`, `ft=29`) |
| Dual top (31 px) + bottom (40 px) panels simultaneously | **PASS** | `frame=(0,31) 1280x729 [r=1280,b=760]` (both oversized and `y=10, h=750`) |
| Negative coords `(-10000,-10000)` under ASan/UBSan | **PASS** | `frame=(0,31) 1280x769`, 0 sanitizer reports |

Code audit confirms `CFG_CONSTRAINED` has only three callers across the entire codebase (`clientMoveResizeWindow`, `clientGetWMNormalHints`, `clientScreenResize`); interactive moves/resizes in `moveresize.c` never set `CFG_CONSTRAINED` or `CFG_KEEP_VISIBLE`, matching the live XTest drag results.

---

## Shape Review (C5.5 - Five Required Questions)

1. **Smallest change that fixes the symptom, and whether the diff does only that:**
   Yes. `0010-Keep-VM-window-frames-on-screen.patch` touches only `src/client.c` (+57/-2 across 4 hunks: 44 code lines, 8 comment lines, 5 blank), plus 1 line in `xfwm4.spec.in` (`Patch9:`) and 1 line in `series-debian.conf`. Every added block closes a concrete reproduced bypass (convergence loop for Finding 2, `clientGetWMNormalHints` hunk for Finding 3's post-map property path, `myScreenMaxSpaceForGeometry()` check and floor for Finding 4). Initial-map placement is rightly left untouched and accurately documented in the commit message.
2. **Owner of the state and duplicated logic:**
   `clientConfigure()` owns applying geometry, size-hint clamping, `clientConstrainPos()`, and `mask` reconciliation. Putting `clientFitWorkarea()` inside `clientConfigure()` right before `clientConstrainPos()` eliminates the Round-1 duplication of `mask` inspection and coordinate selection, and guarantees `clientFitWorkarea()` and `clientConstrainPos()` agree on the target monitor.
3. **Existing helpers, constants, and fixtures reused:**
   Reuses `QUBES_LABEL_DOM0`, `CONSTRAINED_WINDOW`, `CLIENT_FLAG_FULLSCREEN`, `CFG_CONSTRAINED`, `CFG_REQUEST`, `CFG_KEEP_VISIBLE`, `frameExtent*`, `myScreenGetNumMonitors`, `myScreenFindMonitorAtPoint`, `myScreenMaxSpaceForGeometry`, `geometryMaxSpace`, `clientConfigure()`'s existing `mask` reconciliation, and the repo's `Patch9:` / `series-debian.conf` conventions (leaving the pre-existing stale `0009-XXX-Reduce-error-trap-leak.patch` line untouched per the repo guide).
4. **Hunks, branches, or code to remove / simplify:**
   None. No dead code, no redundant checks (`clientMoveResizeWindow()` appropriately omits repeating `CONSTRAINED_WINDOW(c)` because `clientConfigure()` already guards on it), and `clientGetWMNormalHints()` avoids setting `CFG_REQUEST` so `PResizeInc` rounding stays unchanged.
5. **Changes beyond the bug:**
   None. `placement.c`, `moveresize.c`, headers, `version`, `rel`, and `debian/changelog` are untouched.

---

## Independent Mechanical Verification Log

- `git status --short --branch`: `## fix/constrain-qubes-configure-request...origin/main [ahead 1]` (clean).
- `git rev-parse HEAD`: `52a144925f5eba4b9e138eb143c7ca555919c585` (1 commit ahead of `origin/main` `4ff19c6e6061e5f4fcdc754cedd1512a5eaff76f`).
- `git rev-parse HEAD^{tree}`: `7c638e32ee6116c4e954dc1a864d06a82c0b65bc`.
- Author & committer: `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no `Co-authored-by` trailer.
- `0010-Keep-VM-window-frames-on-screen.patch` SHA256: `48caba836969212e5724c83577727f3dc757c439e84903619220d6efebabd040`.
- `xfwm4-patched-fc41` SHA256: `13ca8a93ed6e03ed52f6a77a87ca59fbacddfb47eaa8eef5f3f93479eecfbfa8`; matches `./usr/bin/xfwm4` extracted via `rpm2cpio` from `rpmbuild/RPMS/x86_64/xfwm4-4.18.0-4.fc41.x86_64.rpm` (`f30e564f15b7d42f2535d242f93bf1ceb8f2b9cec95d4296e35daba451e789e8`).
- `xfwm4-4.18.0.tar.bz2` SHA512 matches `repo/xfwm4-4.18.0.tar.bz2.sha512`; `0001..0010` apply with `patch -p1 --fuzz=0` (`0010`: `rc=0`, 0 offset), and the resulting `src/client.c` is byte-identical (`diff -u` `rc=0`) to `build/fc41-asan-r2/src/client.c`.
- `xfwm4-4.20.0.tar.bz2` SHA512 matches `origin/xfce-4.20`'s `.sha512`; all 9 patches from `origin/xfce-4.20` plus `0010` apply with `patch -p1 --fuzz=0` (`0010`: `rc=0`, offsets -3, -3, -3, -42), with all 4 hunks verified in the exact target blocks in `4.20.0/src/client.c`.
- `./debian-quilt series-debian.conf <tmpdir>`: `rc=0`, copies `0001..0010` and generates `series` with `0001..0010` in order.
- `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind commit-msg --repo QubesOS/qubes-desktop-linux-xfce4-xfwm4` (git commit message): `rc=0`, `0 failures, 0 warnings` (subject 31 chars).
- `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind commit-msg --repo QubesOS/qubes-desktop-linux-xfce4-xfwm4` (`0010` patch header): `rc=0`, `0 failures, 0 warnings` (subject 31 chars).
- `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind shape --git /tmp/deep-races-20261227/fix-w5-1-01-xfwm4/repo --base origin/main --repo QubesOS/qubes-desktop-linux-xfce4-xfwm4`: `rc=0`, `0 failures, 0 warnings` (`tree: 7c638e32ee6116c4e954dc1a864d06a82c0b65bc`).
- Built-in test suite (`/work/tests/run-tests.sh`):
  - `xfwm4-patched-fc41`: `rc=0`, `45/45` PASS (`single` 27/27, `multi` 4/4, `mixed` 8/8, `mixed-rev` 3/3, `multi-panel` 3/3).
  - `build/fc41-asan-r2/src/xfwm4`: `rc=0`, `45/45` PASS, 0 ASan/UBSan reports.
- Independent adversarial probe (`/tmp/neon_r2_probe` + 3-monitor cascade):
  - `xfwm4-patched-fc41`: `40/40` PASS (`single` 31/31, `mixed` 5/5, `mixed-rev` 2/2 incl. 372-point sweep, `multi-panel` 2/2 incl. 168-point sweep) + 3-monitor cascade `24/24` PASS.
  - `build/fc41-asan-r2/src/xfwm4`: `single` `31/31` PASS, 0 ASan/UBSan reports.

---

## Final Verdict

**`SHIP`** (exact tree `7c638e32ee6116c4e954dc1a864d06a82c0b65bc`, commit `52a144925f5eba4b9e138eb143c7ca555919c585`).
