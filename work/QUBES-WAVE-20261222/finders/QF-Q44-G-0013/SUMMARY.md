# Audit Summary: Chunk `Q44-G-0013`

- **Chunk**: `Q44-G-0013` (`r44`, class `G`, 273 lines, `qubes-gui-daemon/gui-daemon/xside.c:5174-5446`)
- **Comparison tree (`r43`)**: `qubes-gui-daemon/gui-daemon/xside.c:4886-5157` (identical to `r44` from `vchan_close` to EOF)
- **Model**: `ai-gateway/gemini/gemini-4-neon` (`PI_REASONING_LEVEL=xhigh`)

## Function Verdict Counts
- Total functions: `5`
- `clean`: `1` (`get_boot_lock`)
- `lead`: `4` (`vchan_close`, `cleanup`, `restart_guid`, `main`)
- `unreachable`: `0`
- `not-built`: `0`

## Leads Grouped by Confidence (`3` total)

### High (`1`)
- **LEAD Q44-G-0013-01** (`qubes-gui-daemon/gui-daemon/xside.c:5175`, spanning `vchan_close`, `cleanup`, `restart_guid`, `main`): Guest-triggerable Use-After-Free and multi-object Double-Free of `ghandles.vchan` via `wait_for_vchan_or_argfd_once()` (`gui-common/txrx-vchan.c:127`) freeing `ghandles.vchan` without clearing the pointer, then calling `restart_guid()` -> `cleanup()` -> `XCloseDisplay()` -> `XSync()` -> `x11_error_handler()` -> `exit(1)` -> `atexit(vchan_close)` -> `libvchan_close(ghandles.vchan)` (triggerable by a guest sending `MSG_CREATE(width=0, height=0)` + vchan EOF; secondary UAF on closed `ghandles.display` and freed `ghandles.vchan` if `execv()` fails in `restart_guid()`). Also present in `r43`; new.

### Medium (`1`)
- **LEAD Q44-G-0013-02** (`qubes-gui-daemon/gui-daemon/xside.c:5420`, `main`): Guest vchan no-op message flood (`MSG_SHMIMAGE` on unmapped window / `MSG_UNMAP` on docked window) holds `busy == 1` inside `do { ... } while (busy);`, starving `ghandles.reload_requested` (`SIGHUP` screen-layout reload) and `wait_for_vchan_or_argfd_once()`, leaving `root_width`/`root_height` stale after monitor expansion so `force_on_screen()` skips work-area/panel/edge clamping for `override_redirect` windows placed on the newly added monitor. Also present in `r43`; new.

### Low (`1`)
- **LEAD Q44-G-0013-03** (`qubes-gui-daemon/gui-daemon/xside.c:5210`, `restart_guid` / `main`): Unthrottled guest-triggered `restart_guid()` re-exec loop drives repeated setuid-root `qubes-guid` startup, dom0 `system()` spawns (`sh`/`setxkbmap`/`qubesdb-write`), Xorg/XenStore/QubesDB churn, and unrotated `/var/log/qubes/guid.<vmname>.log` growth. Also present in `r43`; hardening / low-severity DoS (overlap with `ADV:18` trigger mechanism).
