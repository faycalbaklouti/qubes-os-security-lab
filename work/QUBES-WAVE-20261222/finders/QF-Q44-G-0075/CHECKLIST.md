# Bug-Class Sweep Checklist: Q44-G-0075

Chunk: `Q44-G-0075` | Tree: `r44` (compared with `r43`) | Class: `G` | 108 lines | 3 functions:
- `qubes-app-linux-usb-proxy/qubes-rpc/qubes.USB:1-16`
- `qubes-app-linux-usb-proxy/qubes-rpc/qubes.USBAttach:1-20`
- `qubes-app-linux-usb-proxy/qubes-rpc/qubes.USBDetach:1-72`

All three files are byte-identical between `r44` and `r43`.

## a. C memory & integer safety
- Checked: all three files (`qubes.USB:1-16`, `qubes.USBAttach:1-20`, `qubes.USBDetach:1-72`).
- Finding: Not applicable (POSIX `/bin/sh` scripts, no C code). Integer operations are limited to `[ "$uid" -eq 0 ]` (`qubes.USB:11`), `i=0; [ "$i" -ge 50 ]; i=$((i + 1))` (`qubes.USBDetach:17-24`), and exit-code propagation (`qubes.USBAttach:19`, `qubes.USBDetach:64`), all over shell-controlled values.

## b. Shared memory & double-fetch
- Checked: all three files and sysfs/statefile interactions (`qubes.USBDetach:9-44,55-71`, `qubes.USBAttach:5,12-14`).
- Finding: No shared-memory ring or Xen grant page parsing in these scripts. In `qubes.USBDetach:18-25`, `/sys/bus/usb/devices/$busid/usbip_status` is polled locally from the backend kernel with a 5-second timeout (`50 * 0.1s`) before unbinding `usbip-host` (line 29), preventing the kernel crash from premature unbind. In `qubes.USBDetach:55-68`, `$statefile` under `/var/run/qubes` is read locally in the frontend VM (unused by `core3ext.py`; `/run/qubes` is `0775 root:qubes` per `qubes-core-agent-linux/vm-systemd/qubes-sysinit.sh:22-24`, intra-VM only since default Qubes VMs grant `%qubes` passwordless root).

## c. Path, filename & filesystem safety
- Checked:
  - `qubes.USB:4,12,15`: forwards `"$service_arg"` to `/usr/lib/qubes/usb-export` without constructing any path itself. Qrexec sanitizes service names and arguments to `[A-Za-z0-9._+-]` (`qubes-core-qrexec/daemon/qrexec-daemon.c:861-877,1432-1445`, `qubes-core-qrexec/qrexec/__init__.py:50`), blocking `/` and traversal. Under defaults, `core3ext.py:496-513` (`allow_usb_service`) permits only `+<port_id>` matching `usb_device_re` (`^[0-9]+-[0-9]+(\.[0-9]+)*$`).
  - `qubes.USBAttach:4-5`: `read domain busid` (missing `-r` and no local format check) builds `statefile="/var/run/qubes/usb-import-${domain}-${busid}.state"`. Under Qubes defaults, `qubes.USBAttach` has no allow/ask policy (`deny` to all VMs) and is called only by dom0 (`core3ext.py:714-720`). `domain` is validated by `qubes.vm.validate_name` (`qubes-core-admin/qubes/vm/__init__.py:44-85`: `\A[a-zA-Z][a-zA-Z0-9_.-]*\Z`, <= 31 chars). `busid` from `on_device_list_usb` (`core3ext.py:110,631`) is validated against `^[0-9]+-[0-9]+(_[0-9]+)*$` (and QubesDB `verify_path` in `qubes-core-qubesdb/daemon/db-cmds.c:41-72` rejects `\n`, whitespace, and `\`); `busid` from `on_device_get_usb` (`core3ext.py:638`) comes from an authorized Admin API caller and is limited by `RPCNAME_ALLOWED_CHARSET` (no `/`). No cross-boundary path traversal under defaults.
  - `qubes.USBDetach:4,9,18,29,35,41,55,68`: `read domain busid` (missing `-r` and no local format check) interpolates `$busid` into `/sys/bus/usb/devices/$busid/...` and `$domain`/`$busid` into `/var/run/qubes/usb-import-${domain}-${busid}.state`. Under Qubes defaults, VM callers are denied by qrexec policy; dom0 `core3ext.py:735-756` calls only the 1-arg backend branch on `backend` with `attached.port_id` obtained from `on_device_list_attached` -> `on_device_list_usb` (already validated by `usb_device_re`). Lack of local busid/domain validation is a defense-in-depth gap already patched in tracker `p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch` commit 2 (`3451cbae`), not cross-boundary exploitable under defaults.

## d. Protocol framing & escaping
- Checked:
  - `qubes.USB:1-16`: reads no stdin and emits no protocol stream itself.
  - `qubes.USBAttach:4`: `read domain busid` without `-r` interprets backslashes and puts trailing tokens into `busid`, but only dom0 supplies `<vmname> <port_id>\n` under defaults.
  - `qubes.USBDetach:4,60-66`: `read domain busid` lacks `-r`; line 60 uses `read -r port < "$statefile"`. Line 61 runs `grep -- "^\\(hs\\|ss\\)\\? *$port" "$DEVPATH/status"` without validating `$port` as digits or anchoring a trailing space (regex/prefix-match defense-in-depth issue, already patched in `p5-ipc-userspace` commit 2 `3451cbae`, in the 2-arg frontend branch not called by `core3ext.py` and reading only local kernel/root state).

## e. Command & option injection (Shell/C/Python)
- Checked:
  - All three scripts begin with `#!/bin/sh --` and `set -eu`.
  - `qubes.USB:4,5,12,15`: `"$service_arg"` is double-quoted everywhere. Under `set -u`, invoking with no `$1` aborts at line 4 before line 5 (fails closed). Line 12 runs under default `force-user='root'` (`qubes.USB.config:1`) and `allow_usb_service` `user=root` (`core3ext.py:508`). Line 15 (`exec sudo -E /usr/lib/qubes/usb-export "$service_arg"`) is unreachable under defaults; even if reached, `sudo` stops option parsing at `/usr/lib/qubes/usb-export` and `libqrexec/exec.c:55-61,134-160` prevents remote callers from injecting arbitrary environment variables.
  - `qubes.USBAttach:12-14`: `"$domain"`, `"qubes.USB+$busid"`, `"$statefile"` are double-quoted. `qrexec-client-vm` parses options via `getopt_long(..., "+tTa:p:s:h", ...)` (`agent/qrexec-client-vm.c:160`) and line 12 omits `--`, but `$domain` comes from dom0 `validate_name` (starts with `[a-zA-Z]`, never `-`).
  - `qubes.USBDetach:8-71`: all path and variable expansions (`"$busid"`, `"$usbip_sockfd"`, `"$statefile"`, `"$port"`, `"$DEVPATH/..."`, `"$status"`) are double-quoted; `grep --` and `rm -f --` use `--`.

## f. Policy, authorization & state machine
- Checked:
  - Default qrexec policy (`qubes-core-admin/qubes-rpc-policy/90-default.policy`): no `allow` or `ask` rules for `qubes.USB`, `qubes.USBAttach`, or `qubes.USBDetach` (all deny VM-to-VM calls by default).
  - `qubes.USB.config`: `force-user='root'`, enforced by `load_service_config_v2` (`libqrexec/exec.c:478-501`).
  - `core3ext.py:496-513` (`allow_usb_service`): temporarily allows `qubes.USB +<port_id> <source> <target> allow user=root` only while `qubes.USBAttach` is running.
  - `qubes.USBAttach:6-7,16-20`: tested under `/bin/sh`, `dash`, and `bash` — `SIGHUP` from `usb-import:176` triggers `trap "exit 0" HUP` (exit 0); unexpected 0 exit of `qrexec-client-vm` returns `1` (fail-closed); non-zero exit (e.g. `126`) propagates `$?`.
  - `qubes.USBDetach:61-65` (2-arg frontend branch): `if ! port_status=$(grep ...); then status=$?; ... exit "$status"; fi` sets `status=0` because `!` negates the pipeline exit code, returning exit 0 on `grep` failure without detaching. Already tracked in `ADV:13-LOW` and `ADV:50-LOW`; non-security functional bug outside Qubes threat model (not called by `core3ext.py`, frontend-local status only).

## g. Network & firewall
- Checked: all three files.
- Finding: Not applicable (no netfilter/nftables/routing/socket-bind rules; USBIP transport runs over qrexec vchan).

## h. Error paths & resource exhaustion
- Checked:
  - `qubes.USB:1-16`: immediate `exec`, no loops or persistent state.
  - `qubes.USBAttach:12-20` (**LEAD `Q44-G-0075-01`**): spawns `qrexec-client-vm "$domain" "qubes.USB+$busid" /usr/lib/qubes/usb-import "$statefile" </dev/null >/dev/null 2>/dev/null &` and executes `if wait "$!"; then` with **no timeout** and **no cleanup of `$!`**. Because `src/usb-import:119` (`read untrusted_devid untrusted_speed untrusted_extra`) also has no timeout (unlike `wait_for_attached:81-99` which has a 5s timeout), a compromised `sys-usb` can stall the `qubes.USB+$busid` handshake indefinitely, pinning `qubes.USBAttach` (and `qrexec-agent`'s `waitpid` in `libqrexec/process_io.c:394` even if dom0 disconnects), `core3ext.py:714` (`run_service_for_stdio`), its `allow_usb_service` policy file, and dom0's `qrexec-client` (33 Xen grant pages). Combined with `on_qdb_change` -> `utils.device_list_change:108` (`asyncio.ensure_future(resolve_conflicts_and_attach(...))`) when any running qube has an `AUTO` USB assignment from `sys-usb`, repeated QubesDB add/remove events let `sys-usb` exhaust dom0's default 1024-page `xen_gntalloc` grant pool (~31 calls) or the frontend/stubdom `qrexec-agent` `MAX_FDS = 256` table (~128 calls).
  - `qubes.USBDetach:17-25` (1-arg backend branch): teardown wait on `usbip_status = 2` is properly bounded to 5s (`50 * 0.1s`), exiting 1 on timeout.
  - `qubes.USBDetach:66-71` (2-arg frontend branch): `while [ -e "/sys/bus/usb/devices/$local_busid" ]; do sleep 0.2; done` lacks an empty-`$local_busid` check and loop timeout (if `$local_busid` were empty, `[ -e "/sys/bus/usb/devices/" ]` would loop forever), but this branch is not called by `core3ext.py` and reads only local kernel `vhci_hcd/status`.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-app-linux-usb-proxy`, `qubes.USB`, `USBAttach`, `USBDetach`, `usb-export`, `usb-import`, `usb-reset`, `usbip`, and `gntalloc`.
- Prior tracked items covering `qubes-app-linux-usb-proxy`:
  - `ADV:13-LOW-u2f-proxy-and-usb-proxy` and `ADV:50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide` (plus `patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch`): `qubes.USBDetach:61` `if !` exit-0 bug, missing busid/domain/port validation and grep trailing space in `qubes.USBDetach`, `usb-import` `[[ ]]`/empty `local_busid`, `usb-export` `cleanup()` backslash, `core3ext.py` `_serial` caching and cache rollback.
  - `ADV:25-LOW` (`core3ext.py` serial/identity parsing), `ADV:39-MEDIUM` (Linux 6.18 `usbip-host` UAF in `stub_rx.c`), `ADV:61-MEDIUM` (`qubes.GetDate` dom0 `gntalloc` exhaustion via `sys-net`, plus reverted `core3ext.py` attachment-cache regression PR #65), PR #66 (`core3ext.py` malformed interfaces `#11339`), and proof `usb-import-port-lock-11120` (`#11120` concurrent `vhci_hcd` port selection race in `usb-import`).
- Lead `Q44-G-0075-01` (`qubes.USBAttach:16` unbounded handshake wait / `sys-usb` auto-attach dom0 grant-pool and frontend/stubdom `qrexec-agent` exhaustion) is **new** and does not appear in `history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
