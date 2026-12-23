# Summary — Chunk Q43-D-0007

- **Chunk:** `Q43-D-0007` (`r43`, class `R43D`, `qubes-gui-daemon/gui-daemon/xside.c:3578-4461`, 884 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Counts
- **Total functions:** 25
- **clean:** 22
- **lead:** 3
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence

### High confidence (2)
1. **`Q43-D-0007-01`** — `qubes-gui-daemon/gui-daemon/xside.c:3633` (`handle_map`): Override-redirect window already below an active screensaver causes `restack_windows()` to stop early and return `-1`, making `handle_map()` call `XRaiseWindow()` and raise the untrusted qube popup above the lock screen (`guest -> GuiVM`). Also present in `r44`; matches open PR `QubesOS/qubes-gui-daemon#201` (`qubes-issues#10465`).
2. **`Q43-D-0007-03`** — `qubes-gui-daemon/gui-daemon/xside.c:4433` (`parse_cmdline_prop`): Allocates `malloc(nelements * 4)` instead of `nelements * sizeof(long)` for `long *value_c` when parsing `-p NAME=c:...` in setuid-root `qubes-guid` before privilege drop, causing a 64-bit heap buffer overflow (local `root:qubes` CLI only, outside `guest -> dom0` threat model). Also present in `r44`; matches ADV-27 / `qubes-issues#11330` / open PR `QubesOS/qubes-gui-daemon#191`.

### Medium confidence (1)
3. **`Q43-D-0007-02`** — `qubes-gui-daemon/gui-daemon/xside.c:3750` (`qubes_xcb_send_xen_fd`): No per-VM cap on active SHM segments (`Xorg` VMAs) or cumulative mapped Xen grant/foreign pages across windows via `MSG_WINDOW_DUMP` (and `MSG_MFNDUMP`), allowing an untrusted qube to alias 1 guest page up to 64x and grow mappings unboundedly in the shared dom0/GuiVM `Xorg` and Xen `gntdev`/maptrack table (`guest -> GuiVM/dom0` DoS). Also present in `r44`; tracked as held in `proofs/QubesOS__qubes-gui-daemon__window-dump-grant-cap/` (no upstream PR yet).

### Low confidence (0)
- None.

## Notes on Clean Functions & Non-Security Hygiene
- All 22 remaining functions (`handle_unmap`, `handle_dock`, `inter_appviewer_lock`, `release_mapped_mfns`, `too_big_window_error`, `bad_length`, `handle_mfndump`, `handle_window_dump_body_grant_refs`, `handle_window_dump_body`, `handle_window_dump`, `msg_too_short_error`, `handle_message`, `guid_fs_flag`, `unset_alive_flag`, `dummy_signal_handler`, `sighup_signal_handler`, `print_backtrace`, `send_xconf`, `get_protocol_version`, `wait_for_connection_in_parent`, `usage`, `parse_cmdline_config_path`) were verified clean against the Qubes OS cross-boundary threat model.
- Minor non-security/local warts noted in `CHECKLIST.md`: `dummy_signal_handler` calls `snprintf` via `unset_alive_flag`/`guid_fs_flag` (dom0 signals only), `print_backtrace` lacks a NULL check on `backtrace_symbols()` (debug exit path under `log_level > 1` only), `inter_appviewer_lock` has no `EINTR` retry loop on `flock`, and `handle_dock` omits `g->invisible` check (non-default `-I` flag; `process_xevent_xembed` still skips `XMapWindow` when invisible).
- Outside-chunk incidental observation noted during `XChangeProperty` variant check: `mkwindow()` (`xside.c:398-400`) passes `pid_t` (4-byte) `&g->pid` with `format = 32` to `XChangeProperty` on 64-bit Linux (reads 4 adjacent bytes of `Ghandles` struct).
