# Bug-Class Audit Checklist: Q44-G-0072 (`qubes-app-linux-input-proxy/qubes-rpc/*`)

Scope: 6 files (319 lines, 15 functions) in `r44/qubes-app-linux-input-proxy/qubes-rpc/`:
`input-proxy-arg:1-42`, `qubes-input-sender:1-20`, `qubes-input-trigger:1-251`, `qubes.InputKeyboard:1-2`, `qubes.InputMouse:1-2`, `qubes.InputTablet:1-2`.

## a. C memory & integer safety
- Checked: all 6 files are Bash/POSIX sh or Python; no C code in this chunk (downstream C binaries `input-proxy-receiver.c` and `input-proxy-sender.c` belong to chunks `Q44-G-0073` and `Q44-G-0074`).
- Finding: none in chunk.

## b. Shared memory & double-fetch / TOCTOU
- Checked:
  - `input-proxy-arg:8-39`: reads `/sys/class/input/${dev##*/}/device/uevent` three times (`PRODUCT=`, `PHYS=`, `UNIQ=`); kernel sysfs attributes, not guest shared memory; device disconnect between reads only leaves `port`/`uniq` empty.
  - `qubes-input-trigger:29-69` (`wait_for_gui_session`): `os.path.exists` then `open(GUI_STATUS_FILE_PATH)` on intra-VM `/run/qubes/gui-agent.status` as unprivileged VM session user; no cross-boundary trust crossing.
  - `qubes-input-trigger:167-173` (`handle_event`): `os.path.exists` -> `os.stat` -> `udevadm info` on root-owned `/dev/input/<dev>`; hot-unplug race only causes local non-zero exit.
- Finding: no cross-boundary TOCTOU or double-fetch defect.

## c. Path, filename & filesystem safety
- Checked:
  - `input-proxy-arg:6,41-42`: `${dev##*/}` strips directory components; `$output` is `%t/qubes-input-proxy-env/%i` under root-owned `/run` (`0755`).
  - `qubes-input-trigger:106-112` (`get_service_name`): reads `/sys/{devpath}/device/capabilities/abs` where `devpath` comes from `udevadm` or `udevd` env; missing/None paths caught.
  - `qubes-input-trigger:164-170` (`handle_event`): `os.path.join("/dev/input", input_dev)` could ignore `/dev/input` if `input_dev` were absolute, but privileged callers (`90-qubes-input-proxy.rules` `%k` matching `event*` and `handle_all_events` `os.listdir("/dev/input")`) pass kernel basenames only, and `qubes-input-trigger.sudoers` restricts non-root `%qubes` `sudo` to `event[0-9].service`.
- Finding: no cross-boundary path traversal or symlink-following defect.

## d. Protocol framing & escaping
- Checked:
  - `input-proxy-arg:15-42`: extracts device-supplied `PHYS=` and `UNIQ=` (USB `iSerialNumber` / HID uniq) from sysfs `uevent`, stripping only `"`, trailing `/...` (from the last `/` only), and replacing `:` with `_`. Does not set `LC_ALL=C` or filter to `[A-Za-z0-9_.-]`; spaces, `+`, earlier `/`, `\`, `'`, and non-ASCII/control bytes pass into systemd `EnvironmentFile` `QREXEC_ARG`. Note: `grep ^UNIQ=` prevents injecting arbitrary systemd variable names (only repeated `UNIQ=` lines could match).
  - `qubes-input-sender:15`: in the `dom0` branch (opt-in `sys-gui-gpu` / `input-dom0-proxy`), passes unvalidated `$SERVICE_RPC` into `"DEFAULT:QUBESRPC $SERVICE_RPC dom0"`. Target `libqrexec/exec.c:107-125` (`exec_qubes_rpc2`) splits on spaces, so spaces from device `UNIQ` cause either rejection (`i == 4`, DoS) or `QREXEC_REMOTE_DOMAIN` / `QREXEC_REQUESTED_TARGET*` spoofing (`i == 5`) inside `sys-gui-gpu`. Under default `sys-usb -> dom0` (line 9, `qrexec-client-vm`), `qrexec-daemon`'s `sanitize_name()` sanitizes `$SERVICE_RPC` independently.
- Finding: leads `Q44-G-0072-01` and `Q44-G-0072-02` (low confidence; opt-in `dom0 -> sys-gui-gpu` precondition; duplicate of tracker `ADV:32-MEDIUM`).

## e. Command & option injection (Shell/C/Python)
- Checked:
  - `input-proxy-arg:9,15,28,41,42`: all expansions quoted; `sysfs_path` starts with `/sys/class/input/` and `output` starts with `/run/`.
  - `qubes-input-sender:9`: `qrexec-client-vm "$TARGET_DOMAIN" "$SERVICE_RPC" /usr/bin/input-proxy-sender "$EVENT_FILE"` omits `--` before `$TARGET_DOMAIN`, but `TARGET_DOMAIN` is root-owned (`/etc/qubes/input-proxy-target` or `dom0`).
  - `qubes-input-sender:15`: `qrexec-client -d "$TARGET_DOMAIN" -l "/usr/bin/input-proxy-sender $EVENT_FILE" ...` interpolates `$EVENT_FILE` unquoted into a local command string executed via shell (`libqrexec/exec.c` `do_fork_exec`). Callers supply `/dev/input/%i` (`eventN`), so not attacker-reachable in normal execution, but unsafe sink (recorded under `Q44-G-0072-02`).
  - `qubes-input-trigger:138-139,158-159,171-173`: uses list-form `subprocess.call` / `subprocess.check_output` (no shell), `--name=` option-safe prefix, and strict `action` check. Stray `"service"` arg in `systemctl is-active --quiet service <unit>` (line 139) verified harmless because `systemctl is-active` returns 0 whenever any listed unit is active.
  - `qubes.InputKeyboard:2`, `qubes.InputMouse:2`, `qubes.InputTablet:2`: hardcoded absolute `/usr/bin/input-proxy-receiver` invocations with literal flags; no `$1`, `$@`, or environment expansion.
- Finding: `qubes-input-sender:15` unquoted `-l` command string (`Q44-G-0072-02`, hardening/non-default).

## f. Policy, authorization & state machine
- Checked:
  - `qubes.InputKeyboard:2` (`--keyboard --mouse`), `qubes.InputMouse:2` (`--mouse`), `qubes.InputTablet:2` (`--mouse --tablet`): flags match policy intent; mouse and tablet exclude `--keyboard`, and default policies (`qubes.Input*.policy`) deny all.
  - `qubes-input-trigger:113-130` (`get_service_name`): requires `'ID_INPUT_KEY' not in udevreturn` before assigning tablet or mouse-only service; keyboard+mouse uses `qubes-input-sender-keyboard-mouse@.service` (`OnFailure` fallback to `--mouse` only).
  - `qubes-input-trigger:197-201` (`handle_event`): skips `/devices/virtual/` in dom0 on `add` (prevents forwarding `input-proxy-receiver` uinput devices); line 200 uses exact equality `TAGS == ':qubes-virtual-input-device:'` (local fragility if another udev tag is added, still gated by dom0 policy).
  - `qubes-input-trigger.sudoers` (caller context): restricts `%qubes` `NOPASSWD` strictly to `event[0-9].service` (prevents privilege escalation; `event10+` failure is known functional bug `ADV:43-LOW`).
- Finding: no policy bypass or privilege escalation.

## g. Network & firewall
- Checked: no network interfaces, sockets, routing, or firewall rules in chunk `Q44-G-0072`.
- Finding: not applicable.

## h. Error paths & resource exhaustion
- Checked:
  - `qubes-input-trigger:170-177,220`: non-chardev `S_ISCHR == 0` falls through with `udevreturn = None` (`AttributeError`), and `dict(item.split("=", 1) ...)` assumes every `udevadm` line contains `=` and valid UTF-8; `handle_event:167-169` calls `sys.exit(1)` inside `handle_all_events` on device disappearance; `main:238-239` omits `sys.exit(1)` when `--action` is missing (caught in `handle_event:218`). All are local reliability bugs, not cross-boundary DoS from an untrusted qube.
  - `qubes.Input*:2`: omits `exec`, keeping a minimal `/bin/sh` parent per allowed device session (bounded by policy).
- Finding: no cross-boundary persistent DoS.

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `ADV:32-MEDIUM` (`patches/verified/frontiers/qubes-app-linux-input-proxy-main.patch`, commits `9db808e7` and `b6ee9250`): previously documented and patched the exact `input-proxy-arg` allowlist gap and `qubes-input-sender:15` `SERVICE_RPC` validation / `$EVENT_FILE` quoting; neither commit is merged in `r43` or `r44`.
  - `ADV:43-LOW` (`S4-07`): covered `qubes-input-trigger.sudoers` `event10+` restriction (outside chunk files) and `src/common.c`.
  - `ADV:03-MEDIUM`, `ADV:90-MEDIUM`, `ADV:91-MEDIUM`, `AUDIT:input-diversion-2026-12-18`: cover other repos (`qubes-anaconda-addon`, `qubes-gui-daemon`, `qubes-core-qrexec`).
  - No historical QSB targets the 6 scripts in `Q44-G-0072`.
