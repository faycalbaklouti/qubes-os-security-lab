# Whole-Chunk Bug-Class Sweep: Q44-G-0012

Chunk: `Q44-G-0012` | Tree: `r44` | File: `qubes-gui-daemon/gui-daemon/xside.c:4275-5173` (20 functions, 899 lines).

## a. C memory & integer safety
- **Checked `handle_message` (`xside.c:4277-4380`)**:
  - `MSG_WINDOW_DUMP` (`xside.c:4368-4372`): checks `untrusted_len < MSG_WINDOW_DUMP_HDR_LEN` unconditionally before subtracting `untrusted_len - MSG_WINDOW_DUMP_HDR_LEN` (no unsigned underflow); downstream `handle_window_dump_body_grant_refs` (`xside.c:4176-4183`) rejects sizes `> MAX_GRANT_REFS_COUNT * SIZEOF_GRANT_REF` or misaligned sizes.
  - `MSG_MFNDUMP` (`xside.c:4338-4343`): checks `untrusted_len < sizeof(struct shm_cmd)` for protocol `>= 1.6`; for `< 1.6`, `handle_mfndump` (`xside.c:4092-4162`) still reads a fixed `sizeof(struct shm_cmd)`, validates `num_mfn <= MAX_MFN_COUNT`, `width <= MAX_WINDOW_WIDTH`, `height <= MAX_WINDOW_HEIGHT`, `off < 4096`, calls `CHECK_LEN` (warns and overwrites `untrusted_len`), and reads `mfns_len` bytes, preventing buffer underflow/overflow.
  - Fixed-body messages (`MSG_CREATE`, `MSG_DESTROY`, `MSG_MAP`, `MSG_UNMAP`, `MSG_CONFIGURE`, `MSG_SHMIMAGE`, `MSG_WMNAME`, `MSG_WMCLASS`, `MSG_DOCK`, `MSG_WINDOW_HINTS`, `MSG_WINDOW_FLAGS`, `MSG_CURSOR`): all verified via `CHECK_LEN` (`xside.c:4080-4086`) matching the exact `struct msg_*` read in each handler; `read_struct` uses `read_data` (`gui-common/txrx-vchan.c:92-104`) which loops until `written == size` (no partial-read truncation).
  - `untrusted_hdr.window` (`uint32_t`) widens cleanly to `long` key in `list_lookup` (`common/list.c:36-45`) on LP64.
- **Checked `send_xconf` (`xside.c:4431-4448`)**:
  - `struct msg_xconf` (`qubes-gui-common/include/qubes-gui-protocol.h:273-278`) consists of four `uint32_t` fields (`w`, `h`, `depth`, `mem`) with zero struct padding, and all four fields are assigned before `write_struct(g->vchan, xconf)` (no uninitialized dom0 stack memory leak).
  - `xconf.w * xconf.h * 4` operates on trusted dom0 root window dimensions (`attr.width`, `attr.height`).
- **Checked `guid_fs_flag` (`xside.c:4383-4389`), `get_protocol_version` (`xside.c:4452-4489`), `set_alive_flag` (`xside.c:5161-5173`), `usage` (`xside.c:4572-4618`)**:
  - All `snprintf`/`fprintf` format strings are compile-time string literals; buffer bounds (`256`, `1024`, `10`) are respected (`get_protocol_version` aborts on `>= sizeof message`; `pid_buf[10]` fits Linux `PID_MAX_LIMIT` 4194304 + `\n\0` = 9 bytes).
- **Checked `parse_cmdline_config_path` (`xside.c:4620-4643`)**:
  - Copies `-C` into `g->config_path[64]` via `strncpy`, writes NUL at `[63]`, and compares with `strcmp` to reject truncation (`xside.c:4627-4632`).
- **Checked `parse_cmdline_prop` (`xside.c:4645-4722`)**:
  - **FOUND (LEAD Q44-G-0012-02, known duplicate)**: `value_c = malloc(nelements * 4)` (`xside.c:4694`) allocates 4 bytes per element for `long *value_c` (`sizeof(long) == 8` on x86-64 LP64), causing a deterministic 2x heap buffer overflow when writing `value_c[i] = strtoul(...)` (`xside.c:4702`), executed while `qubes-guid` still holds `EUID == 0` (setuid-root). In addition, `nelements` counts commas + 1 (`4689-4692`) while `strtok(value, ",")` skips consecutive/leading/trailing commas, causing `assert(i == nelements)` (`4710`) to abort; `strdup(value)` (`4670`) and `malloc(sizeof(Atom))` (`4676`) lack NULL checks.
- **Checked `parse_domid` (`xside.c:4752-4770`) and `parse_cmdline` (`xside.c:4772-4930`)**:
  - `parse_domid` uses `strtol` base 10 and rejects `*endp != '\0'`, `s < 0`, `s == 0` (also catching empty strings), and `s >= 0x7FF0`.
  - `parse_cmdline` `-N` (`4805-4812`) checks `qubes_pure_is_valid_qube_name(s) == QUBE_NAME_OK` and `s.length < sizeof(g->vmname)` before `memcpy(g->vmname, s.pointer, s.length + 1)`.
  - `-p` (`4861`) and `--screensaver-name` (`4874`) omit NULL checks on `strdup(optarg)` (minor local OOM hygiene).
  - `-X` / `--max-clipboard-size` (`4876-4885`) and `--max-clipboard-image-size` (`4886-4897`) enforce `[256, 256000]` and `[0, 67108864]` via `sscanf("%u")` (minor local CLI quirk: `%u` ignores trailing junk and wraps negative values modulo 2^32).
- **Checked `parse_vm_config` (`xside.c:5008-5115`), `parse_config` (`xside.c:5117-5156`), `print_backtrace` (`xside.c:4410-4429`)**:
  - `parse_vm_config`: `config_setting_get_string(setting)` for `trayicon_mode` (`5073`) and `window_background_color` (`5078`) is passed without NULL checks (unlike `override_redirect` at `5088`), so a non-string value in local `guid.conf` causes a NULL dereference (`strcmp` / `parse_color`). Dom0/GuiVM local config only; not guest-reachable.
  - `parse_config`: omits `config_destroy(&config)` so `g->window_background_color_pre_parse` remains valid (no UAF; small one-time startup leak).
  - `print_backtrace`: omits NULL check on `backtrace_symbols()` (`4419-4423`) when `log_level > 1` (dom0-only OOM during exit).

## b. Shared memory & double-fetch
- **Checked `handle_message` (`xside.c:4277-4380`) and `get_protocol_version` (`xside.c:4452-4489`)**:
  - Both copy untrusted vchan fields into stack locals (`untrusted_hdr`, `untrusted_len`, `untrusted_type`, `untrusted_version`) once via `read_struct`; no TOCTOU/double-fetch on vchan ring memory.
- **Checked `handle_message` interaction with `MSG_MFNDUMP` (`4338-4343`) and `MSG_WINDOW_DUMP` (`4368-4372`)**:
  - Combined with unbounded `MSG_CREATE` (`4294-4321`), an untrusted qube can attach an unbounded number of persistent `/dev/xen/gntdev` SHM segments inside dom0's shared Xorg server (`qubes_xcb_send_xen_fd`, `xside.c:3980-4050` -> `shmoverride/shmoverride.c`), exhausting Xorg `vm.max_map_count` VMAs or dom0 Xen grant maptrack capacity (**LEAD Q44-G-0012-01**).

## c. Path, filename & filesystem safety
- **Checked `guid_fs_flag` (`xside.c:4383-4389`), `unset_alive_flag` (`xside.c:4392-4395`), `set_alive_flag` (`xside.c:5161-5173`)**:
  - Paths are fixed `/run/qubes/guid-{running,booting}.<domid>` using validated `uint16_t` `domid`; no `..` traversal or untrusted path component.
  - `set_alive_flag` uses `O_WRONLY | O_CREAT | O_NOFOLLOW` mode `0600` after `setgid`/`setuid` privilege drop (`xside.c:5363-5371`). Minor dom0-only hygiene: missing `fd < 0` check before `write`/`close` and missing `O_TRUNC`.
- **Checked `parse_cmdline_config_path` (`xside.c:4620-4643`) and `parse_config` (`xside.c:5117-5156`)**:
  - Local caller-supplied `-C` path is read by `libconfig` (`config_set_include_dir(..., "/etc/qubes")`) while `EUID == 0` prior to privilege drop (`5363-5370`); unreachable from untrusted qubes (already noted as dom0-local setuid surface in `ADV:27-LOW-LOCAL`).

## d. Protocol framing & escaping
- **Checked `handle_message` (`xside.c:4277-4380`)**:
  - `CHECK_LEN` validates exact body lengths for all 12 fixed-size message types; `MSG_CLIPBOARD_DATA`, `MSG_CLIPBOARD_DATA_IMAGE`, `MSG_MFNDUMP`, and `MSG_WINDOW_DUMP` validate variable lengths before reading; unknown types exit via `errx(1)` (`4377`).
  - Even if a guest negotiates protocol `< 1.6` so `bad_length` (`4064-4078`) warns instead of exiting, `CHECK_LEN` overwrites `untrusted_len = _expected` and every dispatched handler reads its fixed struct via `read_struct`, so vchan framing stays synchronized.
- **Checked `get_protocol_version` (`xside.c:4452-4489`)**:
  - Mismatch dialog text interpolates only `g->vmname` (strictly `[A-Za-z][A-Za-z0-9_.-]{0,30}` per `qubes_pure_is_valid_qube_name` at `xside.c:4807`) and `%u` digits — no shell quoting break, no newline/line-splitting injection, and no Pango markup (`<`, `>`, `&`) injection into `zenity --error --text`.

## e. Command & option injection (Shell/C/Python)
- **Checked `get_protocol_version` (`xside.c:4468-4488`)**:
  - Uses `system(message)` after dropping privileges (`xside.c:5363-5370`), with hardcoded `KDIALOG_PATH`/`ZENITY_PATH`, `%u`, and `qubes_pure_is_valid_qube_name`-validated `g->vmname`. Verified not exploitable for command or option injection (defense-in-depth: replacing `system()` with `fork`/`execve` would eliminate `/bin/sh`).
- **Checked `parse_cmdline` (`xside.c:4772-4930`)**:
  - `optstring` starts with `+` (strict POSIX option order); rejects non-option arguments (`argc != optind`, `4925`) and explicit `--` (`4928`).
  - Verified via `qubes-core-admin/qubes/ext/core_features.py` that untrusted qubes cannot set `gui-*` CLI/config features consumed by `qubes-guid`.

## f. Policy, authorization & state machine
- **Checked `parse_cmdline` (`xside.c:4922-4923`)**:
  - **FOUND (LEAD Q44-G-0012-03, known duplicate)**: When `--screensaver-name` is omitted (default Qubes 4.3/4.4 Xfce), `g->screensaver_names[0]` defaults solely to `"xscreensaver"`, omitting `"xfce4-screensaver"` (`i3lock`, `kscreenlocker_greet`). `should_keep_on_top()` (`xside.c:3746-3775`) then fails to match the active lock screen, allowing compromised qube override-redirect popups to display above the locked screen.
- **Checked `get_protocol_version` (`xside.c:4452-4489`)**:
  - An untrusted guest can select any minor version `1.0..1.9`. Audited every `g->protocol_version` check across `qubes-gui-daemon` (`xside.c:1353, 1479, 1874, 1907, 3352, 4041, 4072, 4339, 4437`): downgrading never relaxes memory-safety or clipboard limits (it makes clipboard limits stricter and only disables acks or fatal `bad_length` exit while still reading fixed structs).
- **Checked `load_default_config_values` (`xside.c:4932-4950`) and `parse_cmdline` (`xside.c:4779`)**:
  - Defaults are fail-closed (`allow_utf8_titles=0`, `allow_fullscreen=0`, `override_redirect_protection=1`).
  - Functional quirk: `parse_cmdline` unconditionally resets `g->log_level = 1` (`4779`), overriding any `log_level` previously parsed by `parse_config` (`5058`, `5234`); not a security issue.
- **Checked `parse_cmdline` `-K` (`xside.c:4843, 4911`)**:
  - `kill(ghandles.kill_on_connect, SIGUSR1)` runs at `xside.c:5389` *after* `setgid`/`setuid` privilege drop (`5363-5370`) and is cleared when `-f` is set; cannot signal privileged processes.

## g. Network & firewall
- Not applicable to this chunk (`qubes-gui-daemon/gui-daemon/xside.c:4275-5173` handles Xen vchan GUI protocol and local X11/CLI/config only; no network interfaces, sockets, conntrack, DNS, or firewall rules).

## h. Error paths & resource exhaustion
- **Checked `handle_message` (`xside.c:4277-4380`) and `parse_vm_config` (`xside.c:5008-5115`)**:
  - **FOUND (LEAD Q44-G-0012-01, new)**: `handle_message` accepts unlimited `MSG_CREATE` requests (`4294-4321`) with no cap on active windows (`gui-daemon/guid.conf:67` documents `windows_count_limit = 500`, which is neither parsed in `parse_vm_config` nor enforced anywhere in `xside.c`). Each created window allocates state in `qubes-guid` (with O(N) `list_lookup` -> O(N^2) CPU), creates an X11 window + properties (including `_NET_WM_ICON`) in dom0's shared Xorg server, triggers dom0 `icon-receiver` / `xfwm4` tracking, and can hold a persistent `XShmAttachFd` `/dev/xen/gntdev` VMA in Xorg via `MSG_WINDOW_DUMP` (`4368-4372`), enabling cross-boundary persistent DoS against dom0/GuiVM and all other qubes.
- **Checked `wait_for_connection_in_parent` (`xside.c:4492-4536`)**:
  - Bounded by `startup_timeout` (default 45s); exits on `poll` error (including `EINTR`, minor local quirk).
- **Checked `dummy_signal_handler` (`xside.c:4398-4402`)**:
  - Calls `unset_alive_flag` -> `guid_fs_flag` (`snprintf`, not async-signal-safe) on dom0 `SIGTERM`/`SIGUSR1`; unreachable from untrusted guests.
- **Checked `handle_message` partial-body blocking**:
  - A guest sending only a 12-byte `msg_hdr` stalls only its own per-VM `qubes-guid` inside `read_data`; verified `inter_appviewer_lock` is never held across any vchan read (`xside.c:1397, 1536, 3992`).

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` (QSB-010, QSB-011, QSB-013, QSB-026, QSB-034, QSB-072, QSB-073, QSB-127, QSB-128, QSB-132; advisories ADV:02, ADV:04, ADV:06, ADV:08, ADV:23, ADV:27, ADV:43, ADV:47, ADV:90, ADV:91; open/merged PRs `#190`–`#201`) and `/srv/lanes/qubeswave/ref/tracker/` (`audit/phase1/gui-daemon.md`, `advisories/`).
- **LEAD Q44-G-0012-01** (`handle_message` unbounded `MSG_CREATE` / unimplemented `windows_count_limit`): **new** (not present in `history.tsv` or `ref/tracker/`).
- **LEAD Q44-G-0012-02** (`parse_cmdline_prop` LP64 `malloc(nelements * 4)` overflow + empty-token assert): **already reported** (`ADV:27-LOW-LOCAL`, `QubesOS/qubes-issues#11330`, open PR `QubesOS/qubes-gui-daemon#191`; unpatched in `r44` and `r43`).
- **LEAD Q44-G-0012-03** (`parse_cmdline` default `screensaver_names` missing `xfce4-screensaver`): **already reported** (`ADV:43-LOW`, open PR `QubesOS/qubes-gui-daemon#201`; unpatched in `r44` and `r43`).
- No regressions of prior QSB fixes (QSB-072/073/127/128/132) were found in this chunk.
