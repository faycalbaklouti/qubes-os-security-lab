## LEAD Q44-G-0072-01 | qubes-app-linux-input-proxy/qubes-rpc/input-proxy-arg:15 | Unsanitized device PHYS and UNIQ written into systemd EnvironmentFile QREXEC_ARG

- **Trust boundary & call chain:** Untrusted physical USB/HID/Bluetooth device -> `dom0` (or `sys-usb`) -> `sys-gui-gpu` (GuiVM).
  Call chain: `90-qubes-input-proxy.rules:17` -> `qubes-input-trigger:handle_event` (`:162-222`) -> `qubes-input-sender-{keyboard,keyboard-mouse,mouse,tablet}@.service:ExecStartPre` -> `qubes-app-linux-input-proxy/qubes-rpc/input-proxy-arg:15-42` -> `%t/qubes-input-proxy-env/%i` (`EnvironmentFile`) -> `ExecStart` -> `qubes-input-sender:15` -> `qrexec-client` -> target `libqrexec/exec.c:exec_qubes_rpc2` (`:107-125`).
- **Attacker control & vulnerable code:** An untrusted USB/HID device controls its `iSerialNumber` string descriptor (exposed as `UNIQ=` in `/sys/class/input/<dev>/device/uevent`, and `PHYS=` for non-USB/HID drivers). `input-proxy-arg` only strips `"`, removes from the last `/` onward, and replaces `:` with `_`, without `LC_ALL=C` or an allowlist:
  ```bash
  port="$(grep ^PHYS= "$sysfs_path")"
  if [ -n "$port" ] && ! [ -e /run/qubes-service/input-proxy-exclude-port ]; then
      port="${port#*=}"
      port="${port//\"/}"
      port="${port%/*}"
      port="${port//:/_}"
      port="${port}+"
  ...
  uniq="$(grep ^UNIQ= "$sysfs_path")"
  if [ -n "$uniq" ] && ! [ -e /run/qubes-service/input-proxy-exclude-serial ]; then
      uniq="${uniq#*=}"
      uniq="${uniq//\"/}"
      uniq="${uniq%/*}"
      uniq="${uniq//:/_}"
      uniq="+${uniq}"
  ...
  echo "QREXEC_ARG=+$port$product$uniq" > "$output"
  ```
  Spaces, `+`, earlier `/` (when multiple slashes appear), `\`, `'`, and non-ASCII/control bytes remain in `QREXEC_ARG`. This corrupts `+`-delimited device policy arguments, exposes `QREXEC_ARG` to systemd `EnvironmentFile` escape parsing, and propagates spaces directly into `qubes-input-sender:15` (`DEFAULT:QUBESRPC $SERVICE_RPC dom0`). Note that `grep ^UNIQ=` prevents injecting arbitrary new systemd variable names (only additional `UNIQ=` lines can match).
- **Preconditions under Qubes OS defaults:** Not exploitable across a VM boundary under default Qubes OS (`sys-usb -> dom0`), because `qrexec-client-vm` routes through dom0's `qrexec-daemon`, which independently sanitizes `SERVICE_RPC` via `sanitize_name()`, and a compromised `sys-usb` can already invoke `qrexec-client-vm` directly. Cross-boundary impact requires opt-in `sys-gui-gpu` (`input-dom0-proxy` enabled in `dom0`) with an untrusted USB/HID/BT input device attached directly to `dom0` (without `input-proxy-exclude-serial`).
- **Decisive verification observation:** Run `input-proxy-arg` against a sysfs/mock `uevent` containing spaces, `+`, multiple `/`, `\`, and non-ASCII bytes in `UNIQ=`, and observe that those characters are preserved verbatim in the generated `QREXEC_ARG=` line instead of being mapped under `LC_ALL=C` to `[A-Za-z0-9_.-]`.
- **Duplicate check:** Duplicate of prior tracker finding `ADV:32-MEDIUM` (`ref/tracker/advisories/02-outside-threat-model-worth-fixing/32-MEDIUM-fwupd-heads-whonix-flag-debian14-jcat-and-pciback-dracut.md:60`; patched in `ref/tracker/patches/verified/frontiers/qubes-app-linux-input-proxy-main.patch`, commit `9db808e7`). Not merged upstream in `r44` or `r43`.
- **r43 status:** Identical vulnerable code in `/srv/lanes/qubeswave/trees/r43/qubes-app-linux-input-proxy/qubes-rpc/input-proxy-arg` (`diff -ru` empty).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-app-linux-input-proxy/qubes-rpc/input-proxy-arg:<script-main>`: checked `qubes-input-sender` (see `Q44-G-0072-02`) and `qubes-app-linux-usb-proxy/src/usb-import` (reads kernel vhci `status` file only, no USB string descriptor to `EnvironmentFile`).
  - `qubesidx.py query "sysfs uevent UNIQ PHYS unsanitized environment file injection"`: checked top hits (`qubes-input-trigger`, `qubes-linux-utils/udev/udev-block-add-change`); no sibling `EnvironmentFile` writer parsing untrusted USB `UNIQ`.
- **Confidence:** `low` — real input-sanitization defect already tracked in `ADV:32-MEDIUM`, but requires opt-in `sys-gui-gpu` with untrusted HID directly in `dom0` for cross-boundary effect; under default `sys-usb -> dom0`, `qrexec-daemon` sanitizes the argument.

## LEAD Q44-G-0072-02 | qubes-app-linux-input-proxy/qubes-rpc/qubes-input-sender:15 | Unvalidated SERVICE_RPC splits QUBESRPC framing and unquoted EVENT_FILE reaches qrexec-client -l shell

- **Trust boundary & call chain:** Untrusted physical USB/HID/Bluetooth device -> `dom0` -> `sys-gui-gpu` (GuiVM) for `SERVICE_RPC`; local defense-in-depth shell sink in `dom0` for `EVENT_FILE`.
  Call chain: `qubes-input-sender-*@.service:ExecStart` -> `qubes-app-linux-input-proxy/qubes-rpc/qubes-input-sender:15` -> `qubes-core-qrexec/daemon/qrexec-client.c:383-385` (`parse_qubes_rpc_command` + `prepare_local_fds` -> `do_fork_exec` shell for `-l`) and target `qubes-core-qrexec/libqrexec/exec.c:exec_qubes_rpc2` (`:107-160`) for `"DEFAULT:QUBESRPC $SERVICE_RPC dom0"`.
- **Attacker control & vulnerable code:** In the `dom0` branch (when `/usr/bin/qrexec-client-vm` is absent and `TARGET_DOMAIN != dom0`), `qubes-input-sender:15` executes:
  ```bash
  /usr/bin/qrexec-client -d "$TARGET_DOMAIN" -l "/usr/bin/input-proxy-sender $EVENT_FILE" "DEFAULT:QUBESRPC $SERVICE_RPC dom0"
  ```
  1. `$SERVICE_RPC` carries device-derived `QREXEC_ARG` from `input-proxy-arg` without character validation and bypasses `qrexec-daemon`'s `sanitize_name()`. Target `exec_qubes_rpc2()` tokenizes the command on spaces (`strtok_r(prog_copy, " ", &savetok)`) and requires `i == 3 || i == 5`. One space in `UNIQ` yields 4 tokens and aborts attachment (DoS); two spaces yield 5 tokens where `argv[2]` (`QREXEC_REMOTE_DOMAIN`) and `argv[3..4]` (`QREXEC_REQUESTED_TARGET*`) come from the device serial instead of `dom0` (spoofing `QREXEC_REMOTE_DOMAIN` in `sys-gui-gpu`'s `input-proxy-receiver` device name).
  2. `$EVENT_FILE` is interpolated unquoted into `-l "/usr/bin/input-proxy-sender $EVENT_FILE"`, which `qrexec-client` runs through a shell in `dom0`. In normal service units `$EVENT_FILE` is `/dev/input/%i` (`eventN` from kernel/devtmpfs), so untrusted qubes or USB devices do not control it, making this a defense-in-depth hardening defect.
- **Preconditions under Qubes OS defaults:** Not reachable under default Qubes OS (`sys-usb -> dom0`), which takes line 9 (`qrexec-client-vm`) and is protected by `qrexec-daemon` `sanitize_name()`. Reaching line 15 requires opt-in `sys-gui-gpu` (`input-dom0-proxy` with `TARGET_DOMAIN != dom0` in `dom0`), and controlling `$SERVICE_RPC` requires an untrusted HID/USB/BT device attached to `dom0`.
- **Decisive verification observation:** Compare `qubes-input-sender` line 15 with `qubes-core-qrexec/qrexec/client.py:make_command` (`:83-99`, which explicitly asserts `" " not in rpcname` and `" " not in arg` and passes `--` to `qrexec-client-vm`): invoking `qubes-input-sender` in dom0 mode with a space-containing `SERVICE_RPC` passes extra space-separated tokens into `DEFAULT:QUBESRPC`, causing `exec_qubes_rpc2()` to reject (4 tokens) or populate `QREXEC_REMOTE_DOMAIN` from the injected token (5 tokens).
- **Duplicate check:** Duplicate of prior tracker finding `ADV:32-MEDIUM` (`ref/tracker/advisories/02-outside-threat-model-worth-fixing/32-MEDIUM-fwupd-heads-whonix-flag-debian14-jcat-and-pciback-dracut.md:60`; patched in `ref/tracker/patches/verified/frontiers/qubes-app-linux-input-proxy-main.patch`, commit `b6ee9250`). Not merged upstream in `r44` or `r43`.
- **r43 status:** Identical vulnerable code in `/srv/lanes/qubeswave/trees/r43/qubes-app-linux-input-proxy/qubes-rpc/qubes-input-sender` (`diff -ru` empty).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-app-linux-input-proxy/qubes-rpc/qubes-input-sender:<script-main>` and `qubesidx.py query "qrexec-client DEFAULT:QUBESRPC unvalidated service argument or unquoted -l shell command"`: checked `qubes-core-qrexec/qrexec/client.py:make_command` (properly asserts no `+`/` ` in `rpcname` and no ` ` in `arg`, uses `--`, no `-l`), `qubes-core-qrexec/lib/qubes-rpc-multiplexer` (properly quotes all positional args and disables globbing with `set -f`), and `qubes-core-qrexec/libqrexec/exec.c:exec_qubes_rpc2` (enforces `i == 3 || i == 5` and passes shell-mode args positionally). No unmitigated sibling shell-quoting bug found in those hits.
- **Confidence:** `low` — confirmed protocol-framing and quoting defect already tracked in `ADV:32-MEDIUM`, but requires opt-in `dom0 -> sys-gui-gpu` with an untrusted HID device attached to `dom0` (and `$EVENT_FILE` is not attacker-controlled via systemd units).
