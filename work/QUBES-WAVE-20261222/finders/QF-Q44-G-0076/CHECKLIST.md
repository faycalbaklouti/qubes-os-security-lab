# Bug-Class Audit Checklist — Chunk Q44-G-0076

Target: `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:1-799` (tree `r44`, 39 functions/blocks).
Comparison tree checked: `r43` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:1-833`).

## a. C memory & integer safety
- **Checked:** Full file `core3ext.py:1-799`.
- **Result:** Clean / not applicable. Pure Python module with no C code, `ctypes`, `cffi`, `struct`, or raw pointer arithmetic. All calls into the C QubesDB binding (`vm.untrusted_qdb.list`, `vm.untrusted_qdb.read` at `core3ext.py:250, 279, 367, 624, 644`) pass Python `str` paths and receive Python `list[str]` / `bytes` / `None`.

## b. Shared memory & double-fetch / TOCTOU
- **Checked:**
  - `USBDevice._load_interfaces_from_qubesdb` (`core3ext.py:245-262`), `USBDevice._load_desc_from_qubesdb` (`core3ext.py:264-323`), `USBDevice.attachment` (`core3ext.py:363-391`): separate non-atomic QubesDB reads of `/desc`, `/interfaces`, and `/connected-to`.
  - `USBDeviceExtension.attach_and_notify` (`core3ext.py:576-591`): `device = assignment.device` caches identity fields before `await utils.confirm_device_attachment(...)` (line 580) and does not re-read QubesDB after user confirmation before calling `on_device_attach_usb` (line 586). Assessed against threat model: a physical USB device on the same port can already dynamically re-enumerate after attachment (known BadUSB limitation), and a compromised `sys-usb` already controls USBIP data after attach; not elevated as an independent security lead.
  - `allow_usb_service` (`core3ext.py:506-509`): writes `/run/qubes/policy.d/50-usb-proxy-{port_id}-{uuid}.policy` directly with `open(path, "x")` while `qrexec-policy-daemon` watches `IN_CREATE | IN_MODIFY` (`qubes-core-qrexec/qrexec/policy/utils.py:56-62`). Because an empty file is valid policy and the single small rule line completes in one write syscall, this is non-atomic hygiene rather than an exploitable race.
  - `on_device_attach_usb` (`core3ext.py:708`) and `on_device_detach_usb` (`core3ext.py:748`): mutate `self.devices_cache` before awaiting `run_service_for_stdio` without rolling back on failure (functional cache-drift bug, previously tracked in PR #65).

## c. Path, filename & filesystem safety
- **Checked:**
  - `allow_usb_service` (`core3ext.py:502-513`): **LEAD (`Q44-G-0076-02`)**. Interpolates `port_id` into `os.path.join(RUNTIME_POLICY_DIR, f"50-usb-proxy-{port_id}-{uuid.uuid4().hex}.policy")` without validating `port_id` against `usb_device_re` or `FILENAME_ALLOWED_CHARSET`. When `port_id` arrives via `on_device_get_usb` (`core3ext.py:638-647`) containing an uppercase letter (allowed in qrexec arguments, forbidden by `qrexec/policy/parser.py:72,101`), `qrexec-policy-daemon` rejects the filename with `AccessDenied`, denying every qrexec call host-wide. (`/` is forbidden in qrexec arguments, blocking `../` traversal over qrexec, though `allow_usb_service` itself lacks any path-separator check.)
  - `USBDevice._load_usb_known_devices` (`core3ext.py:442`): reads fixed trusted dom0 path `/usr/share/hwdata/usb.ids`. Clean.
  - `USBDeviceExtension.__init__` (`core3ext.py:522-524`): `os.path.exists("/etc/qubes-rpc/qubes.USB")` fixed dom0 path. Clean.

## d. Protocol framing & escaping
- **Checked:**
  - `USBDevice._load_interfaces_from_qubesdb` (`core3ext.py:245-262`) and `USBDevice._sanitize` (`core3ext.py:325-361`): **LEAD (`Q44-G-0076-03`)**.
    - `_sanitize(..., safe_chars=string.hexdigits)` replaces disallowed bytes with `"_"` at line 359 even though `"_"` is not in `string.hexdigits`, causing `DeviceInterface(..., devclass="usb")` (`qubes/device_protocol.py:759`) to raise unhandled `ProtocolError`.
    - Colon-only `untrusted_interfaces` (e.g., `b":::"`) passes `if not untrusted_interfaces:` (line 253) and sets `self._interfaces = []` (empty list), breaking the non-empty interface invariant (not fixed even in open PR #66).
    - Hex tokens longer than 6 characters (e.g., `b"0301010"` or `b"080650b000000"`) pass `_sanitize` and are accepted by `DeviceInterface.__init__` (which only logs a stderr warning), producing 8-char or 14-char encodings that break `DeviceInterface.from_str_bulk` (`QubesValueError`) or inject a spoofed `Block Device` (`b000000`, `devclass="block"`) upon client deserialization.
  - `USBDevice._load_desc_from_qubesdb` (`core3ext.py:264-323`) & `USBDevice.safe_chars` (`core3ext.py:129-131`): verified `DeviceSerializer.pack_property` / `unpack_properties` (`qubes/device_protocol.py:80-163`) against quotes, backslashes, and `='` payloads; `serialize_str` escapes all `'` to `\'` and all tested payloads round-tripped cleanly with no property injection.
  - `usb_device_re` (`core3ext.py:110`) and `usb_connected_to_re` (`core3ext.py:112`): both use `$` rather than `\Z`. For `usb_device_re`, QubesDB `verify_path` (`qubes-core-qubesdb/daemon/db-cmds.c:38-71`) blocks `\n` in key paths. For `usb_connected_to_re`, a trailing `\n` passes regex, fails `app.domains[...]` with `KeyError`, and logs a raw trailing newline at `core3ext.py:387` (minor log injection; noted alongside Lead 03).
  - Stdin framing to `qubes.USBAttach` (`core3ext.py:717-718`) and `qubes.USBDetach` (`core3ext.py:755`): `backend_domain.name` is a validated Qubes VM name; `attached.port_id` in detach comes from `on_device_list_usb` (`usb_device_re`); `device.port_id` in attach lacks `usb_device_re` validation if sourced from `on_device_get_usb` (qrexec arg charset prevents newline/whitespace injection, though empty `""` yields `"sys-usb \n"`).

## e. Command & option injection (Shell/C/Python)
- **Checked:** Full file `core3ext.py:1-799`.
- **Result:** Clean. No `shell=True`, `os.system`, `os.popen`, `eval`, or `exec`. Subprocess execution occurs only via `QubesVM.run_service_for_stdio` (`core3ext.py:714, 752`), which invokes `qrexec-client` with a fixed argument list (`qubes/vm/qubesvm.py:2327`) and passes `backend_domain.name` / `port_id` over stdin. Error output logged via `QubesUSBException` is sanitized with `qubes.utils.sanitize_stderr_for_log` (`core3ext.py:728-729, 760-761`).

## f. Policy, authorization & state machine
- **Checked:**
  - `allow_usb_service` (`core3ext.py:496-513`), `on_device_attach_usb` (`core3ext.py:670-730`), `on_device_detach_usb` (`core3ext.py:732-762`): **LEAD (`Q44-G-0076-01`)**. Temporary `qubes.USB +{port_id} {source} {target} allow user=root` policy rule remains active for the unbounded execution duration of untrusted frontend `qubes.USBAttach` (no timeout, `cancellable = False`, detached `asyncio.ensure_future` on hotplug auto-attach, no revocation in `on_device_detach_usb`, and orphaned if `qubesd` is killed/OOMed). A compromised frontend qube (or HVM stubdomain) holding `qubes.USBAttach` open retains unauthorized `qubes.USB+{port_id}` access to `sys-usb` after user detach, enabling silent re-attach and hijacking of any future sensitive USB device plugged into the same physical port.
  - `on_device_get_usb` (`core3ext.py:638-647`) -> `allow_usb_service` (`core3ext.py:496-513`): **LEAD (`Q44-G-0076-02`)**. Missing `usb_device_re` validation and trailing `"/"` prefix delimiter lets a scoped `admin-local-rwx` caller (e.g., `sys-gui` or limited management VM) trigger creation of `/run/qubes/policy.d/50-usb-proxy-A-<uuid>.policy` via a managed VM's QubesDB entry, causing a persistent host-wide qrexec `AccessDenied` DoS affecting dom0 and qubes outside the caller's scope.
  - `USBDevice.attachment` (`core3ext.py:363-391`) & `on_device_list_attached` (`core3ext.py:660-668`): **LEAD (`Q44-G-0076-03`)**. Any running AppVM is watched on `/qubes-usb-devices` (`core3ext.py:564`) and can write `connected-to = "<victim_vm>"` (including `dom0` or halted VMs) plus malformed `/interfaces`, spoofing attached devices on victim VMs and crashing `admin.vm.device.usb.Attached` on every victim VM. Also `b":::"` and >6-hex `/interfaces` bypass `qubes.ext.admin.on_device_attach` `devices_denied` (even `u******` / `?******`).
  - `_auto_attach_devices` (`core3ext.py:528-558`): checked wildcard `AnyPort` backend spoofing; `DeviceAssignment.devices` (`qubes/device_protocol.py:1403`) returns `[]` when `not self.backend_domain`, so an unrelated AppVM cannot hijack another VM's auto-attach rules. Clean.
  - `on_device_assign_usb` (`core3ext.py:764-771`), `on_domain_shutdown` (`core3ext.py:778-788`), `on_qubes_close` (`core3ext.py:795-799`): checked state cleanup; `autoattach_locks[vm.uuid]` is deleted on shutdown, `devices_cache` and `autoattach_locks` cleared on close. Note `attach_and_notify:589` fires `device-attach:usb` even if `on_device_attach_usb` returned early because VM stopped (minor functional bug).

## g. Network & firewall
- **Checked:** Full file `core3ext.py:1-799`.
- **Result:** Clean / not applicable. No network interfaces, routing, `vif+`, conntrack, DNS, or nftables/iptables rules exist in this chunk.

## h. Error paths & resource exhaustion
- **Checked:**
  - `on_device_attach_usb` (`core3ext.py:714-720`) and `on_device_detach_usb` (`core3ext.py:752-756`): **LEAD (`Q44-G-0076-04`)**. Both await `run_service_for_stdio` (`qubes/vm/qubesvm.py:2327-2356`), which calls `await p.communicate()` with no timeout and unbounded stdout/stderr buffering in `qubesd`. A compromised frontend VM (on attach), compromised `sys-usb` (on detach), or attachment-spoofing AppVM (if user clicks Detach) can hang the handler indefinitely or stream unbounded output to OOM-kill `qubesd` in `dom0`. OOM-killing `qubesd` inside `allow_usb_service` also skips `finally: os.unlink(path)`, permanently orphaning the `qubes.USB+{port_id}` allow rule until dom0 reboot (or across reboots in `r43`).
  - `on_device_attach_usb:708` / `on_device_detach_usb:748`: `devices_cache` updated before RPC and not reverted on error (functional bug).
  - `_auto_attach_devices:558`: `await asyncio.wait(in_progress)` does not retrieve exceptions from finished tasks (minor unhandled-exception log noise).
  - `USBDeviceExtension.__init__` / `on_qubes_close`: does not sweep stale `50-usb-proxy-*.policy` files left in `/run/qubes/policy.d` after a `qubesd` crash.

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
- **Findings:**
  - No historical QSBs directly target `qubesusbproxy/core3ext.py`.
  - Prior tracker/upstream items on `core3ext.py`:
    - `ADV:13-LOW` / `ADV:25-LOW`: `self._serial` overwriting `self._name` (fixed upstream in `b59e15d`, verified fixed at `core3ext.py:320`).
    - `QubesOS/qubes-issues#11379`, `ADV:61-MEDIUM`, `PR #65`: `on_device_list_attached` backend domain bug (upstream reverted cache listing in `9d4e53d`; PR #65 closed).
    - `QubesOS/qubes-issues#11339` & open `PR #66`: non-hex `/interfaces` raising `ProtocolError` in `_load_interfaces_from_qubesdb` (still unmerged in `r44` and `r43`; PR #66 fixes non-hex and >6-hex, but does NOT fix `b":::"` empty list and does not note cross-VM `Attached` DoS amplification via `USBDevice.attachment`).
    - Unsubmitted `p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch`: added `usb_device_re` + trailing `"/"` to `on_device_get_usb` and `if not parsed: return result` to `_load_interfaces_from_qubesdb` on `r43` (predated `r44`'s `allow_usb_service` in `/run/qubes/policy.d/`).
    - `QubesOS/qubes-issues#11323` / `RETRACTED-19` / `uncovered-territories-coverage-2026-12-12.md`: maintainer clarified `devices_denied` is a manual-attach UI safety check, not a boundary against a compromised backend.
    - `h06-proxies-input-usb-result.json`: previously checked and rejected trailing-newline regex bypass, `DeviceSerializer` property injection, and `r43` `modify_qrexec_policy` path traversal.
  - **New leads not in `history.tsv` or `ref/tracker/`:** `Q44-G-0076-01` (unbounded `qubes.USBAttach` policy persistence & USB port hijacking), `Q44-G-0076-02` (`r44` `on_device_get_usb` -> `allow_usb_service` uppercase policy filename host-wide qrexec `AccessDenied` DoS), `Q44-G-0076-03`'s new gaps (`b":::"` empty list surviving PR #66, 13-hex `Block Device` deserialization spoofing, and cross-VM `Attached` DoS via any AppVM's `connected-to`), and `Q44-G-0076-04` (unbounded `run_service_for_stdio` buffering / `qubesd` OOM -> orphaned policy file).
