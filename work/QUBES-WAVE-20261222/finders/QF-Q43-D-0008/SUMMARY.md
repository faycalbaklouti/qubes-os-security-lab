# Summary — Chunk Q43-D-0008

- **Chunk:** `Q43-D-0008` (`r43`, class `R43D`, `qubes-gui-daemon/gui-daemon/xside.c:4462-5157`, 696 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger counts:**
  - Total functions: `13`
  - `clean`: `10` (`parse_trayicon_mode`, `parse_domid`, `parse_cmdline`, `load_default_config_values`, `parse_key_sequence`, `parse_vm_config`, `parse_config`, `set_alive_flag`, `get_boot_lock`, `cleanup`)
  - `lead`: `3` (`vchan_close`, `restart_guid`, `main`) — consolidated into `2` distinct leads in `FINDINGS.md`
  - `unreachable`: `0`
  - `not-built`: `0`

## Leads by confidence

### High
- None

### Medium
1. **LEAD Q43-D-0008-01** (`qubes-gui-daemon/gui-daemon/xside.c:4886`, `4921`, `5072`, `5124`; with `gui-common/txrx-vchan.c:125-133`): Guest-triggered vchan EOF frees `ghandles.vchan` inside `wait_for_vchan_or_argfd_once()` without clearing it before invoking `restart_guid()`. Any fatal X11 error during `cleanup()` -> `XCloseDisplay()` invokes `exit(1)` -> `atexit(vchan_close)` -> double-free / UAF in `libvchan_close(ghandles.vchan)`. If `execv("/usr/bin/qubes-guid", restart_argv)` fails, `restart_guid()` returns instead of exiting, returning to `read_data()` / `main()` with freed `ghandles.vchan` and closed `ghandles.display` (deterministic UAF + double-free). Also present verbatim in `r44`. New lead (only the `execv`-return tail was briefly noted as trusted-only in phase-1 notes).
2. **LEAD Q43-D-0008-02** (`qubes-gui-daemon/gui-daemon/xside.c:5067`, `4921-4925`, `5108-5124`): Setuid-root `qubes-guid` (`4750 root:qubes`) performs guest-facing `libvchan_client_init()` under `EUID == 0` before dropping privileges, and `restart_guid()` re-executes setuid-root `/usr/bin/qubes-guid` on every guest vchan EOF with no backoff or rate limit, letting an untrusted guest repeatedly re-enter the `EUID == 0` startup path and trigger unbounded dom0 Xorg reconnect + `/bin/sh` + `setxkbmap` + `qubesdb-write` fork churn. Also present verbatim in `r44`. Partially overlaps tracker advisory `27-LOW-LOCAL` (local `EUID == 0` startup window) and `18-MEDIUM` (`qubesdb-write` trigger), with the unthrottled guest-driven restart fork/CPU storm unaddressed upstream.

### Low
- None

## Non-security / already-tracked notes
- `parse_cmdline` (`xside.c:4649-4650`): default `screensaver_names[0] = "xscreensaver"` misses `xfce4-screensaver` (already tracked in open PR `QubesOS/qubes-gui-daemon#201` and advisory `43-LOW`).
- `parse_cmdline` (`xside.c:4518`): resets `g->log_level = 1` after `parse_config()` ran (`4945`), silently overriding `log_level` from `guid.conf` (functional bug only).
- `parse_vm_config` (`xside.c:4784, 4789`): non-string `trayicon_mode` or `window_background_color` passes `NULL` to `parse_trayicon_mode`/`parse_color` (trusted local config only).
- `set_alive_flag` (`xside.c:4875-4881`): missing `fd < 0` check and `O_TRUNC` on `/run/qubes/guid-running.<domid>` (minor local hygiene).
- `main` (`xside.c:4985-4998`): `int f` for `/var/run/qubes/shm.id.<display>` is not closed after `mmap()` (1 fd leak with `O_CLOEXEC`).
