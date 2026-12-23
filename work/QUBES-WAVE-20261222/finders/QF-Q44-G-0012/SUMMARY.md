# Audit Summary: Q44-G-0012

- **Chunk:** `Q44-G-0012` (`r44`, class `G`, `qubes-gui-daemon/gui-daemon/xside.c:4275-5173`, 899 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger verification:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0012 LEDGER.tsv` -> `OK Q44-G-0012 rows=20` (exit 0)

## Function Counts
- **Total functions:** 20
- **Clean:** 17
- **Lead:** 3
- **Unreachable:** 0
- **Not-built:** 0

## Leads Grouped by Confidence

### High Confidence (1)
- **LEAD Q44-G-0012-03** (`qubes-gui-daemon/gui-daemon/xside.c:4922`, `parse_cmdline`): Default `g->screensaver_names[0] = "xscreensaver"` omits Qubes 4.3/4.4's default `xfce4-screensaver`, allowing compromised qubes to display override-redirect popups above the locked dom0 screen. **Status:** already reported (`ADV:43-LOW`, open PR `QubesOS/qubes-gui-daemon#201`); still present in both `r44` and `r43`.

### Medium Confidence (1)
- **LEAD Q44-G-0012-01** (`qubes-gui-daemon/gui-daemon/xside.c:4294`, `handle_message`): Unbounded `MSG_CREATE` window creation (`windows_count_limit = 500` documented in `guid.conf:67` is never parsed or enforced) with O(N) `list_lookup` and unbounded `XCreateWindow` / `MSG_WINDOW_DUMP` `XShmAttachFd` `/dev/xen/gntdev` VMA creation in dom0's shared Xorg server, enabling cross-boundary persistent DoS against dom0/GuiVM and other qubes. **Status:** new; present in both `r44` and `r43`.

### Low Confidence (1)
- **LEAD Q44-G-0012-02** (`qubes-gui-daemon/gui-daemon/xside.c:4694`, `parse_cmdline_prop`): Deterministic 2x LP64 heap buffer overflow (`malloc(nelements * 4)` writing 8-byte `long` values for `-p NAME=c:...`) plus `assert(i == nelements)` abort on empty tokens, executed while `qubes-guid` is setuid-root (`EUID == 0`) prior to privilege drop (`xside.c:5363-5370`). Rated low for cross-boundary default Qubes impact because `-p` is local-only and `%qubes` has passwordless `sudo` in default dom0 (local privilege boundary only on hardened dom0 / `sys-gui*`). **Status:** already reported (`ADV:27-LOW-LOCAL`, `QubesOS/qubes-issues#11330`, open PR `QubesOS/qubes-gui-daemon#191`); still present in both `r44` and `r43`.

## Notable Non-Security / Local Hygiene Observations
- `parse_vm_config` (`xside.c:5073, 5078`): non-string `trayicon_mode` or `window_background_color` in local `guid.conf` passes `NULL` to `strcmp`/`parse_color`.
- `parse_cmdline` (`xside.c:4779`): unconditionally resets `g->log_level = 1`, overwriting `log_level` from `guid.conf`.
- `set_alive_flag` (`xside.c:5164-5171`): omits `fd < 0` check and `O_TRUNC`.
- `print_backtrace` (`xside.c:4419-4423`): omits NULL check on `backtrace_symbols()` when `log_level > 1`.
- `dummy_signal_handler` (`xside.c:4398-4402`): invokes non-async-signal-safe `snprintf` via `unset_alive_flag()` -> `guid_fs_flag()` on dom0 `SIGTERM`/`SIGUSR1`.
