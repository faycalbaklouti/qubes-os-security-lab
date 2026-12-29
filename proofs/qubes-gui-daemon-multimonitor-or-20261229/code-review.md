# Cross-Family Code, Security & Shape Review — W17-3-01 R2 (`qubes-gui-daemon`)

- **Review lane:** `REV-W17-3-01-R2-CARBON-20261229`
- **Reviewer model:** `ai-gateway/gemini/gemini-4-carbon` (Gemini family, reviewing Anthropic `claude-sonnet-5-6` R2 implementation)
- **Repository:** `/tmp/deep-races-20261227/fix-w17-3-01/repo` (read-only verified)
- **Base commit (`main`):** `04fa479dd3b6aa5e76117cc73a5cbdb287743fc6`
- **Reviewed commit (`HEAD`):** `78929fefa8ddb923c74346bf6e7cb4532f9e775b`
- **Reviewed `HEAD^{tree}`:** `7b9a416c3fd18989155afdc014b73402f60aec25`
- **Related upstream issue:** `QubesOS/qubes-issues#4705` (PR-only venue on `QubesOS/qubes-gui-daemon`, provisional `[sec:low]`)
- **Code & shape verdict:** **`SHIP`** / **`ship`** on exact tree `7b9a416c3fd18989155afdc014b73402f60aec25` (still gated on live bare-metal dom0 screenshot proof and PGP commit signing before opening the upstream PR)

## Bottom Line

Tree `7b9a416c3fd18989155afdc014b73402f60aec25` resolves the R1 preflight architecture and performance findings cleanly without introducing memory leaks, integer overflows, X protocol round trips on window create/configure, or single-monitor regressions. No C, header, or Makefile changes are needed.

## 1. RandR Lifecycle, Memory Ownership, and Zero-Round-Trip Audit

1. **One-time version check in `mkghandles()` (`gui-daemon/xside.c:723-725`):**
   `XRRQueryVersion(g->display, &randr_major, &randr_minor)` runs once during startup and caches `g->randr_monitors = ... && (randr_major > 1 || (randr_major == 1 && randr_minor >= 5))`. Disassembly of Fedora 41 `libXrandr.so.2` (`1.5.4-4.fc41`) and a live run against `Xorg :98 -extension RANDR` confirmed that when `RANDR` is absent on the X server, `XRRQueryVersion()` calls `XMissingExtension()` and returns `0` without sending an invalid opcode or triggering `x11_error_handler`.
2. **Monitor cache lifecycle in `update_work_area()` (`gui-daemon/xside.c:583-588`):**
   `update_work_area()` frees the prior cache with `XRRFreeMonitors(g->monitors)`, queries `XRRGetMonitors(g->display, g->root_win, True, &g->nmonitors)` only when `g->randr_monitors` is true, and enforces `if (g->monitors == NULL) g->nmonitors = 0;`. Disassembly of `libXrandr.so.2` confirmed `XRRFreeMonitors` (`0x8ec0`) is a direct jump to `free@plt` (safe when `g->monitors == NULL` on startup and freeing the single contiguous `XRRMonitorInfo` + `outputs` block), while `XRRGetMonitors` (`0x88f4`) presets `*nmonitors = -1` before `_XReply`, making the `NULL -> nmonitors = 0` reset essential on error or when `g->randr_monitors` is false. All three layout-refresh paths in `qubes-guid` (`mkghandles()` at startup, `process_xevent_propertynotify()` on root `PropertyNewValue`, and `reload()` on `SIGHUP` from `watch-screen-layout-changes`) call `update_work_area()`.
3. **Zero memory leaks under ASan + LSan (`detect_leaks=1`):**
   `harness/run_in_container.sh` had `ASAN_OPTIONS=detect_leaks=0`, so an independent ASan+LSan+UBSan harness was built and run with `ASAN_OPTIONS=detect_leaks=1:halt_on_error=1:quarantine_size_mb=1` and an explicit `__lsan_do_recoverable_leak_check()` call across 1,252 `update_work_area()` / `reload()` refreshes cycling through 2 monitors, 1 monitor, 0 monitors, and `g->randr_monitors = false`. LeakSanitizer reported **0 leaked bytes** (`exit 0`), and the uninstrumented build held steady at `1945 -> 1945` resident pages (`0 KiB` RSS delta).
4. **Zero X server requests per configure/create:**
   `get_monitor_work_area()` reads only `g->monitors`, `g->nmonitors`, and `g->work_{x,y,width,height}`. Every `validate_override_redirect()` and `force_on_screen()` call across all 26 Xorg layout scenarios, hotplug checks, and 87 adversarial checks asserted `XNextRequest(g->display)` unchanged before and after (`0` X requests queued or sent, hence `0` X server round trips).

## 2. Independent Build, Test, and Adversarial Verification

All builds and tests ran in an isolated scratch export (`/tmp/deep-races-20261227/rev-w17-3-01-r2-scratch`, removed after verification) so `/tmp/deep-races-20261227/fix-w17-3-01/repo` stayed untouched.

| Check | Result |
| --- | --- |
| `make -C gui-daemon all BACKEND_VMM=xen` + `make -C screen-layout-handler all` (`-Wall -Wextra -Werror`) | PASS (`0` warnings) |
| ASan + UBSan build (`-fsanitize=address,undefined -fno-sanitize-recover=all`) | PASS (`0` warnings in changed code; only pre-existing `xside.c:4694` `strncpy` under ASan inlining) |
| Packaging metadata check (`spec.in`, `debian/control`, `PKGBUILD.in`, `git apply --check --whitespace=error`) | PASS (`libXrandr` already declared in all 3 packaging files; patch applies cleanly to `04fa479dd3b6`) |
| Python unit tests (`qubesguidaemon/tests/test_mic.py`) + `black -l80 --check` | PASS (`9/9` tests OK in `0.003s`; `4` Python files unchanged by `black`) |
| 26 multi-monitor + hotplug Xorg dummy scenarios (plain + ASan/UBSan) | PASS (`dual-asym` 9 + hotplug, `dual-stacked` 5, `triple` 7, `single` 5; `0` failing, `0` sanitizer errors) |
| Adversarial RandR + geometry + LSan suite (plain + ASan/LSan/UBSan) | PASS (`79/79` checks on `Xorg +extension RANDR`, `8/8` checks on `Xorg -extension RANDR`) |

Adversarial cases verified under ASan + LSan + UBSan:
- **RandR < 1.5 and missing RANDR extension:** Version predicate verified for `(1,0)`, `(1,4)` (`false`) and `(1,5)`, `(1,6)`, `(2,0)` (`true`). Flipping `g->randr_monitors = false` after caching 2 monitors freed `g->monitors`, set `g->nmonitors = 0`, issued only the 2 `XGetWindowProperty` requests in `update_work_area()`, and fell back to `_NET_WORKAREA`. Live `Xorg -extension RANDR` (`:98`) likewise fell back cleanly with `g->randr_monitors == false`.
- **0 monitors returned and degenerate monitors:** Turning all dummy outputs off live (`xrandr --output DUMMY0 --off --output DUMMY1 --off --output DUMMY2 --off`) produced `g->monitors == NULL` and `g->nmonitors == 0` and fell back cleanly to `_NET_WORKAREA`. Synthetic monitors wholly inside the 31 px top panel (`y2 - y1 == 0`) or outside `_NET_WORKAREA` were skipped by `x2 - x1 <= 2 * override_redirect_padding || y2 - y1 <= 2 * override_redirect_padding` and fell back to `_NET_WORKAREA`.
- **Overlapping monitors:** Tested exact clone (`1920x1080+0+0` on two outputs), 50% horizontal overlap (`1920x1080+0+0` + `1920x1080+960+0`, fb `2880x1080`), and asymmetric subset mirror (`2560x1440+0+0` + `1920x1080+0+0`). In 50% overlap, popups in left, shared, and right regions stayed unmoved (`moved=0`), a `1600x700` spanning window clamped onto the higher-overlap monitor (`x=320`), and a `2600x950` spanning window (which fit under 90% of the `2880x1049` bounding box) lost `override_redirect` against the `1920x1049` monitor cap.
- **Negative/extreme coordinates and cross-monitor `MSG_CONFIGURE` move:** Tested `-299` (1 px on-screen, clamped to `x=0`), `-300` (`x + w == 0`, off-screen exception preserved), `(2700, -500)` above the offset laptop monitor (0 overlap with all monitors; center-distance selected `DUMMY1` and clamped `y=180`), and protocol extremes `[-MAX_WINDOW_WIDTH, +MAX_WINDOW_WIDTH]` (`[-16384, +16384] x [-6144, +6144]`) with zero UBSan signed-integer-overflow errors. Also verified that an `override_redirect` window created at `1920x1080` on the `2560x1440` primary (`57.5% <= 90%`, `OR=1`) immediately loses `override_redirect` (`100% > 90%`, `OR=0`) when moved via `MSG_CONFIGURE` onto the `1920x1080` laptop monitor.

## 3. `style-check` & 5-Question Removal-Only Shape Review

### `style-check` output on exact tree `7b9a416c3fd18989155afdc014b73402f60aec25`

```text
$ style-check --kind shape --repo QubesOS/qubes-gui-daemon --git /tmp/deep-races-20261227/fix-w17-3-01/repo --base 04fa479dd3b6aa5e76117cc73a5cbdb287743fc6
INFO tree: 7b9a416c3fd18989155afdc014b73402f60aec25 (record this hash with the shape review; push only this tree)
WARN size: 85 changed non-test code lines (above 30 needs a written reason, C3.1)
INFO test-ratio: 0 test code lines for 58 non-test lines
INFO review-gap: no review to wait for (pass --last-review or --pr for a revision)
result: 0 failures, 1 warnings

$ style-check --kind commit-msg --repo QubesOS/qubes-gui-daemon commit-head.msg
INFO subject: 52 characters; QubesOS/qubes-gui-daemon subjects: median 39, p90 59
result: 0 failures, 0 warnings
```

### Five-question removal-only shape review (`qubes-code-quality` C5.5)

1. **Who owns this state in the repository?**
   `Ghandles` (`struct _global_handles` in `gui-daemon/xside.h`) already owns display-wide root and `_NET_WORKAREA` bounds (`root_width`, `root_height`, `work_x`, `work_y`, `work_width`, `work_height`), refreshed in `update_work_area()` on startup (`mkghandles()`), root `PropertyNotify`, and `SIGHUP` (`reload()`). Placing `randr_monitors`, `monitors`, and `nmonitors` in `Ghandles` with version detection in `mkghandles()` and refresh/free in `update_work_area()` puts the state in its existing owner.
2. **Does any block appear more than once in the repository or in the diff?**
   No (`dupdetect` `k4` and `k1` report zero duplicates). `force_on_screen()` and `validate_override_redirect()` share `get_monitor_work_area()`, and `get_monitor_work_area()` combines positive overlap area and negative squared center-distance into one `int64_t score` so the candidate update block appears once.
3. **Which existing helpers or fixtures already do part of this?**
   `min()` and `max()` in `xside.c`, `override_redirect_padding`, `update_work_area()`, `reload()` (triggered by `screen-layout-handler/watch-screen-layout-changes.c`), and existing `libXrandr` packaging declarations are all reused directly.
4. **What can be deleted from this diff without losing the fix (can any lines be trimmed from the 85-line diff without losing clarity)?**
   Nothing should be deleted. Of the 85 changed `.c`/`.h` lines (`58` non-comment/non-blank added lines):
   - `xside.h` (`+4`), `mkghandles()` (`+3`; `libXrandr` writes through both major/minor pointers unconditionally), `update_work_area()` (`+6`; resetting `g->nmonitors = 0` on `NULL` guards against `XRRGetMonitors`'s `-1` error value and `randr_monitors == false`), `force_on_screen()` (`+8/-5`), and `validate_override_redirect()` (`+5/-2`) have no removable lines.
   - In `get_monitor_work_area()` (`+52`, including 9 comment/blank lines), intersecting each monitor with `g->work_*` and skipping `<= 2 * override_redirect_padding` is required to preserve desktop panel struts and filter out-of-bounds monitors; both overlap scoring and squared-center-distance scoring are required (dropping center-distance would leave dead-space popups such as `(2700, 20)` with zero monitor overlap unmoved in invisible dead space); and computing `distance_x` / `distance_y` unconditionally before the ternary `score` is 3 lines shorter than an `if/else` branch.
   - Stripping comments or compacting struct assignments into compound literals would trim at most 8–10 lines (leaving ~75 lines, still above the 30-line C3.1 `WARN` threshold) while making geometry security arithmetic harder to read. The 85-line size `WARN` is justified under C3.1.
5. **Does any hunk change behaviour beyond the bug?**
   No. Single-monitor geometry, RandR < 1.5 / 0-monitor fallback to `_NET_WORKAREA`, non-`override_redirect` windows, and the off-screen window exception in `force_on_screen()` are unchanged.

**Shape verdict:** **`ship`** on exact tree `7b9a416c3fd18989155afdc014b73402f60aec25`.

## 4. Remaining Operational Gates Before Opening Upstream PR

- **Live Qubes OS 4.3.2 dom0 end-to-end proof (`perf3bm`):** Still required per `VER-OPUS-PREFLIGHT-W17-20261229.json` (real Xorg `:0` with mixed-size RandR monitors, real qube creating test `override_redirect` windows over vchan, full-screen before/after screenshots, `qubes-guid` logs, and popup/hotplug regression checks).
- **PGP signing & issue reference:** Sign the commit before pushing (`git commit --amend -S` preserves exact `HEAD^{tree}` `7b9a416c3fd18989155afdc014b73402f60aec25`), reference `Related to QubesOS/qubes-issues#4705` in the PR body (and optionally as a commit trailer, which also preserves `HEAD^{tree}`), and note the remaining multi-window `#4705` scope.
