# Findings: Q44-G-0075

## LEAD Q44-G-0075-01 | qubes-app-linux-usb-proxy/qubes-rpc/qubes.USBAttach:16 | Unbounded handshake wait enables USBVM-triggered dom0 grant-pool and frontend qrexec-agent exhaustion

### Trust boundary and call chain
- Trust boundaries:
  1. `USBVM (sys-usb) -> dom0` (system-wide persistent denial of service via `xen_gntalloc` grant-pool exhaustion and `/run/qubes/policy.d/` file accumulation).
  2. `USBVM (sys-usb) -> frontend AppVM or HVM Linux stubdomain (<vm>-dm)` (cross-qube RPC persistent denial of service via `qrexec-agent` `connection_info[MAX_FDS]` slot exhaustion).
- Exact call chain:
  1. Compromised `sys-usb` writes/removes device entries under `/qubes-usb-devices/<port>/` and triggers watches via `qubesdb-write /qubes-usb-devices ''`.
  2. `dom0` `qubesd` handles `domain-qdb-change:/qubes-usb-devices` in `USBDeviceExtension.on_qdb_change` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:604-611`), calling `qubes.ext.utils.device_list_change` (`qubes-core-admin/qubes/ext/utils.py:34-108`).
  3. For each newly added port matching a running qube's `AUTO` USB assignment (`device_protocol.py:1396-1412,1561-1573`), `device_list_change` schedules an unthrottled background task via `asyncio.ensure_future(resolve_conflicts_and_attach(ext, to_attach))` (`qubes-core-admin/qubes/ext/utils.py:108,157-177`) -> `USBDeviceExtension.attach_and_notify` (`core3ext.py:576-591`) -> `USBDeviceExtension.on_device_attach_usb` (`core3ext.py:663-733`), without acquiring `self.autoattach_locks` (used only on `domain-start` / `domain-resumed`).
  4. `on_device_attach_usb` enters `allow_usb_service(device.port_id, name, device.backend_domain.name)` (`core3ext.py:496-513,708-722`), creating `/run/qubes/policy.d/50-usb-proxy-<port_id>-<uuid>.policy`, and awaits `vm.run_service_for_stdio("qubes.USBAttach", user="root", ...)` (`qubes-core-admin/qubes/vm/qubesvm.py:2327-2356`), spawning a `qrexec-client` in `dom0` (holding 33 Xen grant pages per active connection out of dom0's default 1024-page `xen_gntalloc` limit).
  5. Inside the honest frontend AppVM (or HVM Linux stubdomain, where `qubes-vmm-xen-stubdom-linux/rootfs/gen:137-140` installs `usb-import` and `qubes.USBAttach`), `qrexec-agent` runs `/etc/qubes-rpc/qubes.USBAttach` (`qubes-app-linux-usb-proxy/qubes-rpc/qubes.USBAttach:1-20`).
  6. `qubes.USBAttach:12-20` backgrounds `qrexec-client-vm "$domain" "qubes.USB+$busid" /usr/lib/qubes/usb-import "$statefile" </dev/null >/dev/null 2>/dev/null &` and blocks indefinitely in `if wait "$!"; then` (`qubes.USBAttach:16`).
  7. `/usr/lib/qubes/usb-import:119` blocks indefinitely on `read untrusted_devid untrusted_speed untrusted_extra` waiting for the first line from `sys-usb`'s `qubes.USB+$busid` service.

### Attacker-controlled input, vulnerable code, and impact
- Attacker controls: `sys-usb` controls both its own `/qubes-usb-devices/*` QubesDB subtree (triggering `on_qdb_change` on demand) and the `qubes.USB+$busid` qrexec service response stream read by `usb-import:119`.
- Vulnerable code (`qubes-app-linux-usb-proxy/qubes-rpc/qubes.USBAttach:6-20`):
```sh
export "SERVICE_ATTACH_PID=$$"
trap "exit 0" HUP
# don't let qrexec-client-vm keeping open FDs - that would prevent
# qubes.USBAttach service to end.
# On the other hand, access stderr from inside of usb-import, to report
# connection errors
qrexec-client-vm "$domain" "qubes.USB+$busid" \
    /usr/lib/qubes/usb-import "$statefile" \
    </dev/null >/dev/null 2>/dev/null &
# prefer reporting remote error code
if wait "$!"; then
    exit 1
else
    exit "$?"
fi
```
- What goes wrong: `qubes.USBAttach` is a handshake supervisor whose normal completion requires `usb-import:176` to send `SIGHUP` after receiving `<devid> <speed>` and attaching to `vhci_hcd` (note `usb-import:81-99` `wait_for_attached` already enforces a 5-second timeout once kernel attachment begins, and `qubes.USBDetach:17-25` enforces a 5-second timeout on teardown). However, neither `qubes.USBAttach:16` (`wait "$!"`) nor `usb-import:119` (`read`) nor `core3ext.py:714` (`run_service_for_stdio`) enforces any timeout while waiting for `sys-usb` to complete the initial handshake. If compromised `sys-usb` accepts `qubes.USB+$busid` and neither writes a newline nor closes the stream, `usb-import` never sends `SIGHUP` and `qubes.USBAttach` blocks indefinitely.
  - Because `core3ext.py:706` updates `devices_cache` before `await` and a subsequent QubesDB removal clears `devices_cache` (`qubes/ext/utils.py:78`) while leaving `connected-to` absent, `sys-usb` can toggle a single port-pinned `AUTO` assignment (or advertise distinct ports for a wildcard-port `AUTO` assignment) repeatedly in separate QubesDB change notifications. Each notification spawns a new concurrent `resolve_conflicts_and_attach` coroutine, a new `/run/qubes/policy.d/50-usb-proxy-*.policy` file in `dom0`, a new `qrexec-client` in `dom0` (33 Xen grant pages), and a new hung `qubes.USBAttach` + `qrexec-client-vm` + `usb-import` chain in the frontend qube or HVM stubdomain.
  - Around 31 concurrent stalled attaches exhaust `dom0`'s default 1024-page `xen_gntalloc` pool, blocking new qube starts and new qrexec calls system-wide until `sys-usb`, the hung `qrexec-client` processes, or the target qube is stopped.
  - Even if `dom0` raises `xen_gntalloc` or kills `qrexec-client` on its side, `qubes-core-qrexec/libqrexec/process_io.c:390-401` closes pipes and blocks in `waitpid(local_pid, &status, 0)` until `qubes.USBAttach` exits, leaving the background `qrexec-client-vm` and `usb-import` alive and pinning 2 `qrexec-agent` `connection_info` slots (`MAX_FDS = 256`, `libqrexec/qrexec.h:34`) per stalled attach — wedging all qrexec services in the target AppVM or HVM stubdomain after ~128 stalls.
  - Even without an `AUTO` assignment (manual `qvm-usb attach`), a single stall from `sys-usb` hangs `qubes.USBAttach`, holds open the temporary `/run/qubes/policy.d/50-usb-proxy-*.policy` file in `dom0`, and leaves the frontend `qrexec-agent` child blocked in `waitpid` if `qvm-usb attach` is interrupted.

### Preconditions and unverified assumptions
- Preconditions:
  - Compromised `sys-usb` (default Qubes USBVM).
  - For rapid unattended system-wide DoS (`dom0` grant exhaustion / frontend `MAX_FDS` exhaustion): at least one running qube has an `AUTO` (`auto-attach`) USB device assignment referencing `sys-usb` (supported built-in Qubes OS feature, not enabled by default on a fresh install with no USB assignments). Without an `AUTO` assignment, impact is limited to hanging each user-initiated `qvm-usb attach` call and leaking its temporary policy file / frontend `qrexec-agent` slot.
- Assumptions not yet live-verified (source review only):
  - Exact grant-page count per active `dom0` `qrexec-client` vchan connection (33 pages against default 1024-page `xen_gntalloc` limit) is taken from verified prior tracker advisory `ADV:61-MEDIUM` rather than measured live here.
  - Exact QubesDB watch coalescing rate in `qubesd` determines how many QubesDB write pairs per second are needed to spawn 31 concurrent `resolve_conflicts_and_attach` tasks (note that advertising 31 distinct ports `1-1`..`1-31` in 31 separate notifications avoids any remove/add race for wildcard-port assignments).
  - Fixing only `qubes.USBAttach` (and `usb-import`) with a bounded handshake timeout and killing `$!` on timeout stops `USBVM -> honest AppVM/stubdom` and `USBVM -> dom0` via honest frontends, whereas defending `dom0` against a compromised frontend VM additionally requires a timeout and concurrency cap in `core3ext.py` / `qubes/ext/utils.py`.

### Decisive observation for verification
- In a Qubes OS test environment with a running frontend AppVM (or HVM with `stubdom-qrexec`) configured with an `AUTO` USB assignment from `sys-usb`, and a stalled `qubes.USB` handler on `sys-usb` that accepts connections without sending a newline or closing:
  1. Trigger a single attach and observe that `qubes.USBAttach`, `qrexec-client-vm`, `usb-import`, `dom0`'s `qrexec-client`, and `/run/qubes/policy.d/50-usb-proxy-*.policy` remain alive indefinitely past any reasonable handshake window (e.g. >30s), and that interrupting `qvm-usb attach` in `dom0` still leaves `qubes.USBAttach` and its `qrexec-agent` child blocked in the frontend.
  2. Repeatedly toggle (or add distinct matching ports to) `/qubes-usb-devices/` in `sys-usb` QubesDB and observe the count of concurrent `qubes.USBAttach` processes, `/run/qubes/policy.d/50-usb-proxy-*.policy` files, and active `qrexec-client` / `xen_gntalloc` usage in `dom0` climbing monotonically until `dom0` qrexec / VM starts fail (or until frontend `qrexec-agent` stops accepting new connections).
  3. After adding a handshake timeout + child termination in `qubes.USBAttach` (and `usb-import` / `core3ext.py`), verify that stalled attaches terminate cleanly within the timeout, unlink the temporary policy file, release `qrexec-client` grants and frontend `qrexec-agent` slots, and leave normal USB attach/detach unaffected.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `ADV:61-MEDIUM-core-qubes-getdate-gntalloc-backup-usb-proxy-qvc-and-aem` reported the analogous `xen_gntalloc` exhaustion vector via `sys-net -> dom0` (`qubes.GetDate` / `qvm-sync-clock`), not USB proxy / `qubes.USBAttach`.
  - `ADV:13-LOW-u2f-proxy-and-usb-proxy` and `ADV:50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide` reported only the `qubes.USBDetach:61` / `usb-import` `if !` grep exit-status bugs, empty `local_busid`, and missing local input validation.
  - `AUDIT:exp-u31-2026-12-14` noted `qubes.USBAttach` is present in the full stubdomain rootfs and checked `usb-import` speed/devid parsing, not handshake timeouts.
- Status: **New** (not previously reported or fixed).

### Other tree (`r43`) comparison
- **Affected identically in `r43`:**
  - `r43/qubes-app-linux-usb-proxy/qubes-rpc/qubes.USBAttach` is byte-identical to `r44` (`wait "$!"` at line 16 with no timeout).
  - `r43/qubes-app-linux-usb-proxy/src/usb-import` is byte-identical to `r44` (`read` at line 119 with no timeout).
  - `r43/qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:744` (`on_device_attach_usb`) and `r43/qubes-core-admin/qubes/ext/utils.py:108` (`device_list_change`) have the same unbounded `run_service_for_stdio("qubes.USBAttach", ...)` and unthrottled `resolve_conflicts_and_attach` scheduling; in `r43`, `modify_qrexec_policy` (`core3ext.py:490-541`) also leaves persistent rules in `/etc/qubes-rpc/policy/qubes.USB+<port_id>` while hung.

### Cross-repo variant check
- Ran `qubesidx.py similar -k 12 'r44:qubes-app-linux-usb-proxy/qubes-rpc/qubes.USBAttach:<script-main>'` and `qubesidx.py query --tree r44 -k 12 'run_service_for_stdio wait without timeout hang untrusted backend qrexec'`.
- Checked hits:
  - `qubes-app-linux-usb-proxy/src/usb-import:119` (`<script-main>`): direct co-contributor — blocks indefinitely in `read untrusted_devid untrusted_speed untrusted_extra` on untrusted `sys-usb` input, whereas `wait_for_attached` (`usb-import:81-99`) has a 5s timeout.
  - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:714` (`USBDeviceExtension.on_device_attach_usb`) and `:752` (`on_device_detach_usb`): direct co-contributors — both call `run_service_for_stdio` (`qubes-core-admin/qubes/vm/qubesvm.py:2327-2356`, which has no `timeout` parameter) without `asyncio.wait_for`.
  - `qubes-app-linux-usb-proxy/qubes-rpc/qubes.USBDetach:17-25` (`<script-main>`): backend branch already bounds `usbip_status` wait to 5s; unused 2-arg frontend branch (`:69-71`) loops on `while [ -e "/sys/bus/usb/devices/$local_busid" ]` without a timeout or empty-string check, but reads only local kernel sysfs.
  - `qubes-core-admin/qubes/ext/pci.py:516` (`PCIDeviceExtension.on_device_pre_detached_pci`): calls `vm.run_service_for_stdio("qubes.DetachPciDevice", ...)` without timeout, but only on manual user-initiated PCI detach (no `on_qdb_change` auto-trigger loop from an untrusted VM).
  - `qubes-core-qrexec/qubes-rpc-base/qubes.WaitForSession:2-42` (`<script-main>`): waits locally on `qrexec-server.$user.sock` and `systemctl --user --wait` inside the same VM (not waiting on a remote untrusted peer VM).
  - `qubes-app-linux-input-proxy/qubes-rpc/qubes-input-sender:3-20`: long-lived sender run inside the USBVM itself pushing to dom0; no dom0-side auto-attach amplification loop.

### Confidence
- **`medium`**: Every step of the call chain (`on_qdb_change` -> `device_list_change` -> `resolve_conflicts_and_attach` -> `on_device_attach_usb` -> `allow_usb_service` -> `run_service_for_stdio` -> `qubes.USBAttach:16 wait "$!"` -> `usb-import:119 read` -> `process_io.c:394 waitpid`) is directly verified in both `r44` and `r43`, and the failure mode matches Qubes OS's cross-boundary persistent denial-of-service impact class (`USBVM -> dom0` and `USBVM -> AppVM/stubdom`). Rated `medium` rather than `high` because (1) rapid unattended amplification to system-wide grant-pool or `qrexec-agent` exhaustion requires an opt-in `AUTO` USB device assignment to a running qube, (2) it is a compositional availability bug spanning `qubes.USBAttach:16`, `src/usb-import:119`, and `core3ext.py:714`/`utils.py:108`, and (3) live grant-pool exhaustion was not run in this source-only audit.

---

## Non-lead notes (clean functions in chunk)
- `qubes-app-linux-usb-proxy/qubes-rpc/qubes.USB:2-16` (`clean`): Forwards qrexec-sanitized, quoted `"$service_arg"` directly to `/usr/lib/qubes/usb-export` as `root` (enforced by `/etc/qubes/rpc-config/qubes.USB` `force-user='root'` and `allow_usb_service` `user=root`). Missing `$1` fails closed under `set -eu` at line 4 before line 5; `sudo -E` fallback is unreachable under defaults and carries no attacker-controlled environment variables.
- `qubes-app-linux-usb-proxy/qubes-rpc/qubes.USBDetach:2-72` (`clean`): VM callers are denied by default qrexec policy; dom0 (`core3ext.py:752`) invokes only the 1-arg backend branch with `usb_device_re`-validated `attached.port_id` and a 5s teardown timeout (lines 17-25). The 2-arg frontend branch has the known `if ! port_status=$(grep ...); then status=$?` exit-0 bug (line 61, already tracked in `ADV:13-LOW` / `ADV:50-LOW` and patched in `p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch`) plus missing local input/port validation and an unbounded local sysfs wait loop (lines 69-71), none of which crosses a Qubes trust boundary under defaults.
