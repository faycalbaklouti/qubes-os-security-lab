# FIX-W17-3-01 Round 2: cache the RandR monitors in the layout-refresh owner

Local commit only, not pushed, not signed, nothing posted. Reworked per the Opus 5.5 pre-flight review (`VER-OPUS-PREFLIGHT-W17-20261229.json`, `W17-3-01`, finding 2 and `required_before_opening` item 1).

| | Round 2 | Round 1 |
|---|---|---|
| Base | `04fa479dd3b6aa5e76117cc73a5cbdb287743fc6` | same |
| Branch | `fix/w17-3-01-multimonitor-or` | same |
| HEAD | `78929fefa8ddb923c74346bf6e7cb4532f9e775b` | `0b215d647a8c99301931596a661d6ce424ac0562` (tag `w17-3-01-r1`) |
| `HEAD^{tree}` | `7b9a416c3fd18989155afdc014b73402f60aec25` (every log below ran on it) | `f5d657a63b4be4de0db0d7a2c9c819649aba31b7` |
| Patch | `patches/r2-0001-xside-keep-override-redirect-windows-on-one-monitor.patch` | `patches/0001-...patch` |
| Commit message | unchanged (still valid: it describes behaviour, not mechanism) | |

## What changed

- `Ghandles` (`xside.h`) gets `randr_monitors` (RandR >= 1.5), `monitors` and `nmonitors`. `xside.h` includes `Xrandr.h` (moved from `xside.c`, since the struct names `XRRMonitorInfo`).
- `mkghandles()` calls `XRRQueryVersion()` once, before the first `update_work_area()`.
- `update_work_area()` (already called from `mkghandles()`, from `reload()` on SIGHUP of the screen-layout-handler, and on every root `PropertyNewValue`, i.e. when the window manager rewrites `_NET_WORKAREA`) frees the old cached list and stores a fresh `XRRGetMonitors()` list at its end, so every exit path of the function refreshes it. No monitors (RandR < 1.5, `NULL`, `nmonitors <= 0`) -> `nmonitors = 0` -> readers use the whole `_NET_WORKAREA` as before. No new helper and no new event selection.
- `get_monitor_work_area()` is now a pure reader of `g->monitors` / `g->nmonitors` (no `XRRQueryVersion`, no `XRRGetMonitors`, no `XRRFreeMonitors`). `force_on_screen()` and `validate_override_redirect()` therefore cause **zero X requests** per `MSG_CREATE` / `MSG_CONFIGURE` (checked in the harness with `XNextRequest()` before/after every call).
- `validate_override_redirect()`: the Round 1 early return is gone (it only existed to avoid RandR requests); the original condition is back, so that hunk shrinks to the monitor lookup and the `avail` source.
- `reload()`, the geometry code, `Makefile` (`xrandr` in `pkgs`) and packaging are as in Round 1.

Size: still 85 changed non-test lines in `style-check` (Round 1: 85; `git diff --stat` 79+/8- vs 77+/10-). The reviewer expected a shrink; the call sites did shrink (no query/free, no early return), but the cache fields and the refresh lines moved into the existing owner take the same space. Nothing in the diff is duplicated or dead.

Known limit: the cache is refreshed on every root property change (`update_work_area()` is already run on each), so one `XRRGetMonitors` round trip happens there, not per window request. Between a RandR change and the next `reload()` / `_NET_WORKAREA` update the old rectangles are used (shown by the `hotplug` check below); the screen-layout-handler's SIGHUP closes that window in practice.

## Diffstat

Round 2 vs base `04fa479`:

```
 gui-daemon/Makefile |  2 +-
 gui-daemon/xside.c  | 81 ++++++++++++++++++++++++++++++++++++++++++++++++-----
 gui-daemon/xside.h  |  4 +++
 3 files changed, 79 insertions(+), 8 deletions(-)
```

Round 2 vs Round 1:

```
 gui-daemon/xside.c | 32 ++++++++++++++++----------------
 gui-daemon/xside.h |  4 ++++
 2 files changed, 20 insertions(+), 16 deletions(-)
```

## Checks

| Check | Result |
|---|---|
| `make -C gui-daemon all BACKEND_VMM=xen` in Fedora 41 (gcc 14), repo flags `-Wall -Wextra -Werror -Werror=missing-prototypes ...` | OK, 0 `warning` lines (`bins/r2-qubes-guid-patched.log`, sha256 `2f256b12...`) |
| Same with `-fsanitize=address,undefined -fno-sanitize-recover=all -Wno-error=stringop-truncation` (the flag is needed on the base too, unrelated `strncpy`) | OK (`bins/r2-qubes-guid-patched-asan-ubsan.log`, sha256 `388ac60b...`) |
| Existing Python unit tests (`python3 -m unittest discover -s qubesguidaemon/tests`) | `OK` (9 tests) |
| Real-Xorg multi-monitor harness (`harness/w17_3_01_harness.c` includes the real `xside.c`), `fixed` mode, plain build | exit 0; dual-asym 9, dual-stacked 5, triple 7, single 5 scenarios, 0 failing (`logs/R2-AFTER-harness.log`) |
| Same, ASan + UBSan build | exit 0, 0 failing, no sanitizer report (`logs/R2-AFTER-harness-asan-ubsan.log`) |
| Scenario lines (26) vs Round 1 `AFTER-harness.log` | identical (same override_redirect, final geometry, frame sides) |
| `style-check --kind commit-msg --repo QubesOS/qubes-gui-daemon` | 0 failures, 0 warnings |
| `style-check --kind shape --repo QubesOS/qubes-gui-daemon --git repo --base 04fa479` | 0 failures, 1 warning (size 85 > 30; reason: one helper that owns the monitor choice and the cache fields it reads) |

Harness additions for Round 2 (evidence only, not part of the commit): the harness sets `g->randr_monitors` like `mkghandles()`, checks that `reload()` cached the same number of monitors the server reports, asserts `XNextRequest()` is unchanged across `validate_override_redirect()` and `force_on_screen()` (any X round trip would fail), and in `dual-asym` runs a hotplug phase: the laptop monitor moves 220 px down with `xrandr`, a popup is clamped against the stale cache (old top, y=180), then `_NET_WORKAREA` is rewritten, `reload()` runs, the cache equals a fresh `XRRGetMonitors()`, and the same popup is clamped to the new top (y=400).

Mixed-size dual/triple layouts, popups on each monitor and across seams, negative coordinates, the panel strip, the rejected-OR cases (override_redirect cleared) and the single-monitor regression set are all in the 26 scenarios; the matrix equals Round 1's `patches/before-after-matrix.md` AFTER column.

### Harness output (plain build, `logs/R2-AFTER-harness.log`)

```
tree: HEAD (7b9a416)
harness built (sanitizers=0) from 7c9634c9809a81f1
=== xrandr --listmonitors (dual-asym)
 0: +*DUMMY0 2560/677x1440/381+0+0  DUMMY0
 1: +DUMMY1 1920/508x1080/286+2560+180  DUMMY1
LAYOUT dual-asym: root 4480x1440, _NET_WORKAREA 0,31 4480x1409, 2 RandR monitors: [2560x1440+0+0] [1920x1080+2560+180]
[dual-asym] triage: 1922x1084 over laptop seam         req=(2558,178 1922x1084) override_redirect=0 moved=0 final=(2558,178 1922x1084) monitor=[1920x1080+2560+180] frame_sides_visible=1/4 frame_sides_fully_on_monitor=0/4 (px top=0 bottom=0 left=0 right=2160) coverage_of_monitor=99.90% => ok
[dual-asym] straddling seam, 1500x800 (fits cap)       req=(2400,300 1500x800) override_redirect=1 moved=1 final=(2560,300 1500x800) monitor=[1920x1080+2560+180] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=3000 bottom=3000 left=1600 right=1600) coverage_of_monitor=57.43% => ok
[dual-asym] popup in dead space above laptop           req=(2700,20 300x100) override_redirect=1 moved=1 final=(2700,180 300x100) monitor=[1920x1080+2560+180] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=200 right=200) coverage_of_monitor=1.37% => ok
[dual-asym] popup on primary                           req=(100,100 300x400) override_redirect=1 moved=0 final=(100,100 300x400) monitor=[2560x1440+0+0] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=800 right=800) coverage_of_monitor=3.18% => ok
[dual-asym] popup on laptop                            req=(2700,400 300x400) override_redirect=1 moved=0 final=(2700,400 300x400) monitor=[1920x1080+2560+180] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=800 right=800) coverage_of_monitor=5.65% => ok
[dual-asym] negative coordinates                       req=(-50,-40 300x200) override_redirect=1 moved=1 final=(0,31 300x200) monitor=[2560x1440+0+0] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=400 right=400) coverage_of_monitor=1.57% => ok
[dual-asym] 3000x300 wider than primary                req=(2000,200 3000x300) override_redirect=1 moved=1 final=(2560,200 1920x300) monitor=[1920x1080+2560+180] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=3840 bottom=3840 left=600 right=600) coverage_of_monitor=27.35% => ok
[dual-asym] 2400x1300 on primary (<= 90%)              req=(50,50 2400x1300) override_redirect=1 moved=0 final=(50,50 2400x1300) monitor=[2560x1440+0+0] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=4800 bottom=4800 left=2600 right=2600) coverage_of_monitor=84.23% => ok
[dual-asym] 2500x1400 on primary (> 90%)               req=(50,50 2500x1400) override_redirect=0 moved=0 final=(50,50 2500x1400) monitor=[2560x1440+0+0] frame_sides_visible=3/4 frame_sides_fully_on_monitor=1/4 (px top=5000 bottom=0 left=2780 right=2780) coverage_of_monitor=93.98% => ok
[hotplug] before reload(): popup (2700,150) -> y=180 (stale cache: old laptop top is 180) => ok
[hotplug] after reload(): cache matches server=1, popup (2700,150) -> y=400 (new laptop top is 400) => ok
SUMMARY layout=dual-asym scenarios=9 failing=0
--- stderr (guid log_level=1) of dual-asym:
    work area 0 31 4480 1409
    validate_override_redirect unset override_redirect for local 0x0 remote 0x1, window w=1922 h=1084, work w=1920 h=1080
    This VM has attempted to create a very large window in a manner that would have prevented you from closing it and regaining the control of Qubes OS's graphical user interface.
    
    As a protection measure, the "override_redirect" flag of the window in question has been unset. If this creates unexpected issues in the handling of this VM's windows, please run the following command in dom0:
    
    qvm-features w17-3-01 gui-override-redirect-protection ""
    
    to disable this protection measure and restart the VM.
    
    This message will only appear once per VM per session. Please click on this notification to close it.
    Failed to send notification
    force_on_screen(from handle_create) returns 1 (reason 4): window 0x200003, xy 2400 300, wh 1500 800, work area 2560 180 1920 1080 borderwidth 0
    force_on_screen(from handle_create) returns 1 (reason 8): window 0x200004, xy 2700 20, wh 300 100, work area 2560 180 1920 1080 borderwidth 0
    force_on_screen(from handle_create) returns 1 (reason c): window 0x200007, xy -50 -40, wh 300 200, work area 0 31 2560 1409 borderwidth 0
    force_on_screen(from handle_create) returns 1 (reason 5): window 0x200008, xy 2000 200, wh 3000 300, work area 2560 180 1920 1080 borderwidth 0
    validate_override_redirect unset override_redirect for local 0x0 remote 0x9, window w=2500 h=1400, work w=2560 h=1409
    force_on_screen(from hotplug-stale) returns 1 (reason 8): window 0x0, xy 2700 150, wh 300 100, work area 2560 180 1920 1080 borderwidth 0
    work area 0 31 4480 1669
    force_on_screen(from hotplug-fresh) returns 1 (reason 8): window 0x0, xy 2700 150, wh 300 100, work area 2560 400 1920 1080 borderwidth 0
=== xrandr --listmonitors (dual-stacked)
 0: +*DUMMY0 2560/677x1440/381+0+0  DUMMY0
 1: +DUMMY1 1920/508x1080/286+320+1440  DUMMY1
LAYOUT dual-stacked: root 2560x2520, _NET_WORKAREA 0,31 2560x2489, 2 RandR monitors: [2560x1440+0+0] [1920x1080+320+1440]
[dual-stacked] triage: 1924x1082 over laptop seam         req=(318,1438 1924x1082) override_redirect=0 moved=0 final=(318,1438 1924x1082) monitor=[1920x1080+320+1440] frame_sides_visible=1/4 frame_sides_fully_on_monitor=0/4 (px top=0 bottom=3840 left=0 right=0) coverage_of_monitor=99.81% => ok
[dual-stacked] straddling seam, 1500x700 (fits cap)       req=(300,1300 1500x700) override_redirect=1 moved=1 final=(320,1440 1500x700) monitor=[1920x1080+320+1440] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=3000 bottom=3000 left=1400 right=1400) coverage_of_monitor=50.21% => ok
[dual-stacked] popup in dead space left of laptop         req=(100,1700 150x150) override_redirect=1 moved=1 final=(320,1700 150x150) monitor=[1920x1080+320+1440] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=300 bottom=300 left=300 right=300) coverage_of_monitor=1.03% => ok
[dual-stacked] popup on primary                           req=(100,100 300x400) override_redirect=1 moved=0 final=(100,100 300x400) monitor=[2560x1440+0+0] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=800 right=800) coverage_of_monitor=3.18% => ok
[dual-stacked] popup on laptop                            req=(600,1600 300x400) override_redirect=1 moved=0 final=(600,1600 300x400) monitor=[1920x1080+320+1440] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=800 right=800) coverage_of_monitor=5.65% => ok
SUMMARY layout=dual-stacked scenarios=5 failing=0
--- stderr (guid log_level=1) of dual-stacked:
    work area 0 31 2560 2489
    validate_override_redirect unset override_redirect for local 0x0 remote 0xa, window w=1924 h=1082, work w=1920 h=1080
    This VM has attempted to create a very large window in a manner that would have prevented you from closing it and regaining the control of Qubes OS's graphical user interface.
    
    As a protection measure, the "override_redirect" flag of the window in question has been unset. If this creates unexpected issues in the handling of this VM's windows, please run the following command in dom0:
    
    qvm-features w17-3-01 gui-override-redirect-protection ""
    
    to disable this protection measure and restart the VM.
    
    This message will only appear once per VM per session. Please click on this notification to close it.
    Failed to send notification
    force_on_screen(from handle_create) returns 1 (reason c): window 0x200003, xy 300 1300, wh 1500 700, work area 320 1440 1920 1080 borderwidth 0
    force_on_screen(from handle_create) returns 1 (reason 4): window 0x200004, xy 100 1700, wh 150 150, work area 320 1440 1920 1080 borderwidth 0
=== xrandr --listmonitors (triple)
 0: +*DUMMY0 2560/677x1440/381+0+0  DUMMY0
 1: +DUMMY1 1920/508x1080/286+320+1440  DUMMY1
 2: +DUMMY2 1080/286x1920/508+2560+700  DUMMY2
LAYOUT triple: root 3640x2620, _NET_WORKAREA 0,31 3640x2589, 3 RandR monitors: [2560x1440+0+0] [1920x1080+320+1440] [1080x1920+2560+700]
[triple] triage: 1924x1084 over laptop seam         req=(318,1438 1924x1084) override_redirect=0 moved=0 final=(318,1438 1924x1084) monitor=[1920x1080+320+1440] frame_sides_visible=0/4 frame_sides_fully_on_monitor=0/4 (px top=0 bottom=0 left=0 right=0) coverage_of_monitor=100.00% => ok
[triple] straddling seam, 1500x700 (fits cap)       req=(300,1300 1500x700) override_redirect=1 moved=1 final=(320,1440 1500x700) monitor=[1920x1080+320+1440] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=3000 bottom=3000 left=1400 right=1400) coverage_of_monitor=50.21% => ok
[triple] popup in dead space between laptop, portrait req=(2300,2000 150x150) override_redirect=1 moved=1 final=(2560,2000 150x150) monitor=[1080x1920+2560+700] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=300 bottom=300 left=300 right=300) coverage_of_monitor=1.03% => ok
[triple] popup on primary                           req=(100,100 300x400) override_redirect=1 moved=0 final=(100,100 300x400) monitor=[2560x1440+0+0] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=800 right=800) coverage_of_monitor=3.18% => ok
[triple] popup on laptop                            req=(600,1600 300x400) override_redirect=1 moved=0 final=(600,1600 300x400) monitor=[1920x1080+320+1440] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=800 right=800) coverage_of_monitor=5.65% => ok
[triple] popup on portrait                          req=(2700,800 300x400) override_redirect=1 moved=0 final=(2700,800 300x400) monitor=[1080x1920+2560+700] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=800 right=800) coverage_of_monitor=5.65% => ok
[triple] 1900x900 on portrait seam (fits cap)       req=(2000,1000 1900x900) override_redirect=1 moved=1 final=(2560,1000 1080x900) monitor=[1080x1920+2560+700] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=2160 bottom=2160 left=1800 right=1800) coverage_of_monitor=46.49% => ok
SUMMARY layout=triple scenarios=7 failing=0
--- stderr (guid log_level=1) of triple:
    work area 0 31 3640 2589
    validate_override_redirect unset override_redirect for local 0x0 remote 0xf, window w=1924 h=1084, work w=1920 h=1080
    This VM has attempted to create a very large window in a manner that would have prevented you from closing it and regaining the control of Qubes OS's graphical user interface.
    
    As a protection measure, the "override_redirect" flag of the window in question has been unset. If this creates unexpected issues in the handling of this VM's windows, please run the following command in dom0:
    
    qvm-features w17-3-01 gui-override-redirect-protection ""
    
    to disable this protection measure and restart the VM.
    
    This message will only appear once per VM per session. Please click on this notification to close it.
    Failed to send notification
    force_on_screen(from handle_create) returns 1 (reason c): window 0x200003, xy 300 1300, wh 1500 700, work area 320 1440 1920 1080 borderwidth 0
    force_on_screen(from handle_create) returns 1 (reason 4): window 0x200004, xy 2300 2000, wh 150 150, work area 2560 700 1080 1920 borderwidth 0
    force_on_screen(from handle_create) returns 1 (reason 5): window 0x200008, xy 2000 1000, wh 1900 900, work area 2560 700 1080 1920 borderwidth 0
=== xrandr --listmonitors (single)
 0: +*DUMMY0 1920/508x1080/286+0+0  DUMMY0
LAYOUT single: root 1920x1080, _NET_WORKAREA 0,31 1920x1049, 1 RandR monitors: [1920x1080+0+0]
[single] popup                                      req=(100,100 300x400) override_redirect=1 moved=0 final=(100,100 300x400) monitor=[1920x1080+0+0] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=800 right=800) coverage_of_monitor=5.65% => ok
[single] 1920x944 (<= 90%)                          req=(0,31 1920x944) override_redirect=1 moved=0 final=(0,31 1920x944) monitor=[1920x1080+0+0] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=3840 bottom=3840 left=1888 right=1888) coverage_of_monitor=86.86% => ok
[single] 1920x945 (> 90%)                           req=(0,31 1920x945) override_redirect=0 moved=0 final=(0,31 1920x945) monitor=[1920x1080+0+0] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=3840 bottom=3840 left=1890 right=1890) coverage_of_monitor=86.95% => ok
[single] negative coordinates                       req=(-50,-40 300x200) override_redirect=1 moved=1 final=(0,31 300x200) monitor=[1920x1080+0+0] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=400 right=400) coverage_of_monitor=2.80% => ok
[single] popup under the panel                      req=(400,5 200x200) override_redirect=1 moved=1 final=(400,31 200x200) monitor=[1920x1080+0+0] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=400 bottom=400 left=400 right=400) coverage_of_monitor=1.85% => ok
SUMMARY layout=single scenarios=5 failing=0
--- stderr (guid log_level=1) of single:
    work area 0 31 1920 1049
    validate_override_redirect unset override_redirect for local 0x0 remote 0x18, window w=1920 h=945, work w=1920 h=1049
    This VM has attempted to create a very large window in a manner that would have prevented you from closing it and regaining the control of Qubes OS's graphical user interface.
    
    As a protection measure, the "override_redirect" flag of the window in question has been unset. If this creates unexpected issues in the handling of this VM's windows, please run the following command in dom0:
    
    qvm-features w17-3-01 gui-override-redirect-protection ""
    
    to disable this protection measure and restart the VM.
    
    This message will only appear once per VM per session. Please click on this notification to close it.
    Failed to send notification
    force_on_screen(from handle_create) returns 1 (reason c): window 0x200005, xy -50 -40, wh 300 200, work area 0 31 1920 1049 borderwidth 0
    force_on_screen(from handle_create) returns 1 (reason 8): window 0x200006, xy 400 5, wh 200 200, work area 0 31 1920 1049 borderwidth 0
exit code: 0
```

### Harness output (ASan + UBSan, `logs/R2-AFTER-harness-asan-ubsan.log`, scenario lines)

```
tree: HEAD (7b9a416)
harness built (sanitizers=1) from 7c9634c9809a81f1
[dual-asym] triage: 1922x1084 over laptop seam         req=(2558,178 1922x1084) override_redirect=0 moved=0 final=(2558,178 1922x1084) monitor=[1920x1080+2560+180] frame_sides_visible=1/4 frame_sides_fully_on_monitor=0/4 (px top=0 bottom=0 left=0 right=2160) coverage_of_monitor=99.90% => ok
[dual-asym] straddling seam, 1500x800 (fits cap)       req=(2400,300 1500x800) override_redirect=1 moved=1 final=(2560,300 1500x800) monitor=[1920x1080+2560+180] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=3000 bottom=3000 left=1600 right=1600) coverage_of_monitor=57.43% => ok
[dual-asym] popup in dead space above laptop           req=(2700,20 300x100) override_redirect=1 moved=1 final=(2700,180 300x100) monitor=[1920x1080+2560+180] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=200 right=200) coverage_of_monitor=1.37% => ok
[dual-asym] popup on primary                           req=(100,100 300x400) override_redirect=1 moved=0 final=(100,100 300x400) monitor=[2560x1440+0+0] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=800 right=800) coverage_of_monitor=3.18% => ok
[dual-asym] popup on laptop                            req=(2700,400 300x400) override_redirect=1 moved=0 final=(2700,400 300x400) monitor=[1920x1080+2560+180] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=800 right=800) coverage_of_monitor=5.65% => ok
[dual-asym] negative coordinates                       req=(-50,-40 300x200) override_redirect=1 moved=1 final=(0,31 300x200) monitor=[2560x1440+0+0] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=400 right=400) coverage_of_monitor=1.57% => ok
[dual-asym] 3000x300 wider than primary                req=(2000,200 3000x300) override_redirect=1 moved=1 final=(2560,200 1920x300) monitor=[1920x1080+2560+180] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=3840 bottom=3840 left=600 right=600) coverage_of_monitor=27.35% => ok
[dual-asym] 2400x1300 on primary (<= 90%)              req=(50,50 2400x1300) override_redirect=1 moved=0 final=(50,50 2400x1300) monitor=[2560x1440+0+0] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=4800 bottom=4800 left=2600 right=2600) coverage_of_monitor=84.23% => ok
[dual-asym] 2500x1400 on primary (> 90%)               req=(50,50 2500x1400) override_redirect=0 moved=0 final=(50,50 2500x1400) monitor=[2560x1440+0+0] frame_sides_visible=3/4 frame_sides_fully_on_monitor=1/4 (px top=5000 bottom=0 left=2780 right=2780) coverage_of_monitor=93.98% => ok
[hotplug] before reload(): popup (2700,150) -> y=180 (stale cache: old laptop top is 180) => ok
[hotplug] after reload(): cache matches server=1, popup (2700,150) -> y=400 (new laptop top is 400) => ok
SUMMARY layout=dual-asym scenarios=9 failing=0
[dual-stacked] triage: 1924x1082 over laptop seam         req=(318,1438 1924x1082) override_redirect=0 moved=0 final=(318,1438 1924x1082) monitor=[1920x1080+320+1440] frame_sides_visible=1/4 frame_sides_fully_on_monitor=0/4 (px top=0 bottom=3840 left=0 right=0) coverage_of_monitor=99.81% => ok
[dual-stacked] straddling seam, 1500x700 (fits cap)       req=(300,1300 1500x700) override_redirect=1 moved=1 final=(320,1440 1500x700) monitor=[1920x1080+320+1440] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=3000 bottom=3000 left=1400 right=1400) coverage_of_monitor=50.21% => ok
[dual-stacked] popup in dead space left of laptop         req=(100,1700 150x150) override_redirect=1 moved=1 final=(320,1700 150x150) monitor=[1920x1080+320+1440] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=300 bottom=300 left=300 right=300) coverage_of_monitor=1.03% => ok
[dual-stacked] popup on primary                           req=(100,100 300x400) override_redirect=1 moved=0 final=(100,100 300x400) monitor=[2560x1440+0+0] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=800 right=800) coverage_of_monitor=3.18% => ok
[dual-stacked] popup on laptop                            req=(600,1600 300x400) override_redirect=1 moved=0 final=(600,1600 300x400) monitor=[1920x1080+320+1440] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=800 right=800) coverage_of_monitor=5.65% => ok
SUMMARY layout=dual-stacked scenarios=5 failing=0
[triple] triage: 1924x1084 over laptop seam         req=(318,1438 1924x1084) override_redirect=0 moved=0 final=(318,1438 1924x1084) monitor=[1920x1080+320+1440] frame_sides_visible=0/4 frame_sides_fully_on_monitor=0/4 (px top=0 bottom=0 left=0 right=0) coverage_of_monitor=100.00% => ok
[triple] straddling seam, 1500x700 (fits cap)       req=(300,1300 1500x700) override_redirect=1 moved=1 final=(320,1440 1500x700) monitor=[1920x1080+320+1440] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=3000 bottom=3000 left=1400 right=1400) coverage_of_monitor=50.21% => ok
[triple] popup in dead space between laptop, portrait req=(2300,2000 150x150) override_redirect=1 moved=1 final=(2560,2000 150x150) monitor=[1080x1920+2560+700] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=300 bottom=300 left=300 right=300) coverage_of_monitor=1.03% => ok
[triple] popup on primary                           req=(100,100 300x400) override_redirect=1 moved=0 final=(100,100 300x400) monitor=[2560x1440+0+0] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=800 right=800) coverage_of_monitor=3.18% => ok
[triple] popup on laptop                            req=(600,1600 300x400) override_redirect=1 moved=0 final=(600,1600 300x400) monitor=[1920x1080+320+1440] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=800 right=800) coverage_of_monitor=5.65% => ok
[triple] popup on portrait                          req=(2700,800 300x400) override_redirect=1 moved=0 final=(2700,800 300x400) monitor=[1080x1920+2560+700] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=800 right=800) coverage_of_monitor=5.65% => ok
[triple] 1900x900 on portrait seam (fits cap)       req=(2000,1000 1900x900) override_redirect=1 moved=1 final=(2560,1000 1080x900) monitor=[1080x1920+2560+700] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=2160 bottom=2160 left=1800 right=1800) coverage_of_monitor=46.49% => ok
SUMMARY layout=triple scenarios=7 failing=0
[single] popup                                      req=(100,100 300x400) override_redirect=1 moved=0 final=(100,100 300x400) monitor=[1920x1080+0+0] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=800 right=800) coverage_of_monitor=5.65% => ok
[single] 1920x944 (<= 90%)                          req=(0,31 1920x944) override_redirect=1 moved=0 final=(0,31 1920x944) monitor=[1920x1080+0+0] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=3840 bottom=3840 left=1888 right=1888) coverage_of_monitor=86.86% => ok
[single] 1920x945 (> 90%)                           req=(0,31 1920x945) override_redirect=0 moved=0 final=(0,31 1920x945) monitor=[1920x1080+0+0] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=3840 bottom=3840 left=1890 right=1890) coverage_of_monitor=86.95% => ok
[single] negative coordinates                       req=(-50,-40 300x200) override_redirect=1 moved=1 final=(0,31 300x200) monitor=[1920x1080+0+0] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=600 bottom=600 left=400 right=400) coverage_of_monitor=2.80% => ok
[single] popup under the panel                      req=(400,5 200x200) override_redirect=1 moved=1 final=(400,31 200x200) monitor=[1920x1080+0+0] frame_sides_visible=4/4 frame_sides_fully_on_monitor=4/4 (px top=400 bottom=400 left=400 right=400) coverage_of_monitor=1.85% => ok
SUMMARY layout=single scenarios=5 failing=0
exit code: 0
```

## Still not done

- No live Qubes dom0 (`perf3bm`), no real qube over vchan, no full-screen screenshots, no menus/tooltips test on a live desktop: required by the review before opening, still open (this round only did the refactor and local proofs).
- xfwm4 framing of rejected override-redirect windows (W17-3-03 / PR #26) not modelled.
- Cross-family code and shape review on the final tree (`7b9a416c3fd18989155afdc014b73402f60aec25`) still owed; the PR text must reference `QubesOS/qubes-issues#4705` and say it narrows, not closes, the class (two windows each under 90% of one monitor stay possible).
