# Bug-Class Sweep Checklist: Q44-G-0077

Chunk: `Q44-G-0077` (`r44`, class `G`, 214 lines, 5 functions)
File: `qubes-app-linux-usb-proxy/qubesusbproxy/utils.py:1-214`

## Reachability Summary (Applies Across All Sweeps)

- `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:40-53` tries `from qubes.device_protocol import DeviceInfo, DeviceInterface, Port` and `from qubes.ext import utils`, falling back to `from qubesusbproxy import utils` only on `ImportError`.
- In both `r44` and `r43`, `qubes-core-admin/qubes/device_protocol.py` exports `DeviceInfo`, `DeviceInterface`, and `Port`, `qubes-core-admin/qubes/ext/utils.py` exists and imports cleanly in dom0, and `rpm_spec/qubes-usb-proxy-dom0.spec.in:14` enforces `Requires: qubes-core-dom0 >= 4.3.50`.
- No other file, entry point (`setup.py:41-55`), or test (`qubesusbproxy/tests.py`, which patches `qubes.ext.utils.*`) imports `qubesusbproxy.utils`.
- Even if the `except ImportError:` fallback were reached on pre-R4.3 `qubes-core-admin` lacking `qubes.device_protocol`, `qubesusbproxy/utils.py:29-30` unconditionally executes `from qubes import device_protocol` and `from qubes.device_protocol import VirtualDevice` and raises `ImportError`. Even if `qubes.device_protocol` existed without `qubes.ext.utils`, `utils.py:54,62,65,68` passes 2 arguments `device_class(vm, port_id)` to 1-argument `USBDevice.__init__(self, port)` (`core3ext.py:118`; fallback `DeviceInfo.__init__(self, port)` at `core3ext.py:62`), raising `TypeError`, and `core3ext.py:786` calls `utils.detach_attached_devices_on_shutdown(...)` which does not exist in `qubesusbproxy/utils.py` (`AttributeError`).
- Every bug class below was nevertheless audited line-by-line on `qubesusbproxy/utils.py:1-214` and cross-checked against its live twin `qubes-core-admin/qubes/ext/utils.py:1-263`.

## a. C Memory & Integer Safety

- Checked: `qubesusbproxy/utils.py:1-214` (imports at lines 21-31).
- Finding: Clean (not applicable). Pure Python module with no C code, C extensions, `ctypes`, or manual buffer/integer allocation arithmetic.

## b. Shared Memory & Double-Fetch / TOCTOU

- Checked: `device_list_change` (`utils.py:36-102`), `resolve_conflicts_and_attach` (`utils.py:105-125`), `compare_device_cache` (`utils.py:128-161`), and callers `USBDeviceExtension.on_qdb_change` (`core3ext.py:601-609`) and `attach_and_notify` (`core3ext.py:576-591`).
- Finding: Clean. No shared memory or Xen grant rings are accessed here. For QubesDB state changes between `device_list_change` and `resolve_conflicts_and_attach`, `utils.py:92-95` clones each matching assignment with concrete `VirtualDevice(device.port, device.device_id)`, pinning `device_id`. After `await confirm_device_attachment(device, frontends)` (`utils.py:110`), `ext.attach_and_notify(target, assignment)` (`utils.py:125`) re-evaluates `assignment.device` (`qubes-core-admin/qubes/device_protocol.py:1401-1431`); if the port's device disappeared or changed `device_id`, `UnknownDevice` is returned and `on_device_attach_usb` (`core3ext.py:683`) skips attachment. (Additionally, a compromised `sys-usb` already controls USB/IP traffic over `qubes.USB+<port_id>` regardless of QubesDB contents.)

## c. Path, Filename & Filesystem Safety

- Checked: `SOCKET_PATH = "/var/run/qubes"` (`utils.py:33`), `socket = "device-agent.GUI"` (`utils.py:173`), and `call_socket_service(guivm, socket, "dom0", params, SOCKET_PATH)` (`utils.py:202` -> `qubes-core-qrexec/qrexec/server.py:99-114`).
- Finding: Clean. Both `SOCKET_PATH` and `socket` are hardcoded constants; no attacker-controlled value reaches `os.path.join(rpc_path, service)`. No files, directories, symlinks, or temporary files are created or opened in `utils.py`.

## d. Protocol Framing & Escaping

- Checked: `_do_confirm_device_attachment` (`utils.py:172-214`) and `qrexec.server.call_socket_service` (`qubes-core-qrexec/qrexec/server.py:83-120`).
- Finding: Clean in this module.
  - Local path (`server.py:99-114`, default `guivm == "dom0"`): writes hardcoded ASCII header `device-agent.GUI dom0 name dom0\0` followed by `json.dumps(params).encode("ascii")` (`ensure_ascii=True` by default, preventing NUL, newline, or JSON framing injection).
  - Remote path (`server.py:117-120`, `qrexec/client.py:57-96`): passes `json.dumps(params)` on stdin to `qrexec-client`.
  - `params["source"]` (`utils.py:188`) is a trusted domain name; `params["argument"]` (`utils.py:190`) is `device.port_id` validated by `usb_device_re = ^[0-9]+-[0-9]+(_[0-9]+)*$` (`core3ext.py:629`).
  - `params["device_name"]` (`utils.py:189`) passes `device.description` (sanitized to printable ASCII including `<>&"'` by `core3ext.py:332-370`); downstream Pango markup rendering in `qubes-desktop-linux-manager`'s `qubes_device_agent.py` is already tracked in `ADV:61` / `qubes-issues#11384` / `qubes-desktop-linux-manager#366`.
  - Response parsing (`utils.py:210-214`) strictly requires `ask_response.startswith("allow:")` and `chosen in front_names`, failing closed (`""`) on any other value.

## e. Command & Option Injection (Shell/C/Python)

- Checked: `qubesusbproxy/utils.py:1-214` and downstream calls `call_socket_service` (`utils.py:202`) and `ext.attach_and_notify` (`utils.py:125`).
- Finding: Clean. No `subprocess`, `os.system`, `shell=True`, `eval`, or `exec` calls exist in `utils.py`. Indirect remote calls via `qrexec/client.py:76` use `asyncio.create_subprocess_exec` (argv list, no shell) with trusted `guivm` name and hardcoded service `"device-agent.GUI"`.

## f. Policy, Authorization & State Machine

- Checked: `device_list_change` (`utils.py:36-102`), `resolve_conflicts_and_attach` (`utils.py:105-125`), `compare_device_cache` (`utils.py:128-161`), `confirm_device_attachment` (`utils.py:164-169`), `_do_confirm_device_attachment` (`utils.py:172-214`).
- Finding: Clean for reachable default Qubes OS behavior; notable dead-code and minor/tracked observations documented below:
  1. **Dead-code-only missing backend filter (`utils.py:80-99`)**: `qubesusbproxy/utils.py:87-91` omits `and device.backend_domain == vm` (and line 80 omits `if front_vm.klass == "RemoteVM": continue`), which would let another backend VM advertising an existing `port_id` match a different backend's assignment and collide in `to_attach[device.port_id]`. Not triggerable because `qubesusbproxy/utils.py` is never imported in `r43`/`r44` and live `qubes-core-admin/qubes/ext/utils.py:85,95` already enforces both checks.
  2. **Assignment specificity and clone safety (`utils.py:82-98, 116-117`)**: iterates `reversed(sorted(get_assigned_devices()))` (most specific assignment first per `VirtualDevice.__lt__`, `device_protocol.py:506-530`), clones each matched assignment (`utils.py:93`) before storing in `frontends`, so `resolve_conflicts_and_attach:117` (`assignment.mode = AssignmentMode.AUTO`) mutates only the temporary clone, not persisted assignments in `_set`.
  3. **`devices_denied` not applied to auto-attach**: confirmed intentional upstream (`qubes-issues#11323`, `RETRACTED-19`); `devices_denied` (`qubes/ext/admin.py:236-265`) guards manual UI attach only.
  4. **Conflict denial `return` vs `continue` (`utils.py:119`, also live `qubes/ext/utils.py:168`)**: denying one conflicting device returns from `resolve_conflicts_and_attach`, skipping remaining devices in the same `to_attach` batch; fail-closed minor functional bug, not a security defect.
  5. **Strict target allowlist (`utils.py:110-119, 210-214`)**: both `_do_confirm_device_attachment` (`chosen in front_names`) and `resolve_conflicts_and_attach` (`front.name == target_name`) ensure a target outside the assigned candidates cannot be attached.
  6. **Single-target `default_target` preselection (`utils.py:192`, live `qubes/ext/utils.py:241`)**: preselects `front_names[0]` when `len(front_names) == 1`; popup-overlay auto-approval is already tracked in `ADV:91` (`qubes-issues#6768`).
  7. **Spoofed `/connected-to` QubesDB transitions (`utils.py:48-74, 128-161`)**: an untrusted VM modifying `/qubes-usb-devices/<id>/connected-to` in its own `untrusted_qdb` can emit spurious `device-attach:usb` / `device-detach:usb` events via `admin.Events` (`qubes/api/admin.py:67-86`), but `USBDeviceExtension.ensure_detach` (`core3ext.py:593-599`) is a no-op and no real USB attachment or qrexec policy change takes place.
  8. **GuiVM resolution (`utils.py:179-182`)**: `AdminVM` (`qubes/vm/adminvm.py`) has no `guivm` attribute, so default `guivm` is `"dom0"`.

## g. Network & Firewall

- Checked: `qubesusbproxy/utils.py:1-214`.
- Finding: Clean (not applicable). No network interfaces, sockets beyond local Qubes RPC (`SOCKET_PATH`), routing, DNS, conntrack, or firewall rules exist in this chunk.

## h. Error Paths & Resource Exhaustion

- Checked: `device_list_change:76,102`, `resolve_conflicts_and_attach:105-125`, `compare_device_cache:128-161`, `confirm_device_attachment:164-169`, `_do_confirm_device_attachment:201-208`.
- Finding: Clean under Qubes OS defaults.
  - `confirm_device_attachment:164-169` catches all `Exception`s, logs to `sys.stderr`, and fails closed by returning `""`.
  - `ext.devices_cache[vm.name] = current_devices` (`utils.py:76`) replaces the per-VM cache dictionary on every update rather than growing unboundedly; `compare_device_cache` is O(|cache| + |current_devices|).
  - `_do_confirm_device_attachment:205-206` polls `while not socked_call.done(): await asyncio.sleep(0.1)` without a timeout (and `device_list_change:102` fires `asyncio.ensure_future(...)` without deduplication), which could accumulate pending prompt tasks if a non-default `ask-to-attach` / conflicting USB assignment or compromised separate `sys-gui` existed; under Qubes OS defaults, `guivm` is trusted `dom0`, no USB `ask-to-attach` or conflicting assignments exist, and `qubesusbproxy/utils.py` is unreachable.

## i. Historical QSB & Duplicate Check

- Checked: `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/tracker/`, `/srv/lanes/qubeswave/r43-delta.tsv`, `diff -u` against `r43`, and `qubesidx.py similar` / `qubesidx.py query`.
- Finding: Clean (no unaddressed regressions or sibling variants in this chunk).
  - `r43` vs `r44`: `qubes-app-linux-usb-proxy/qubesusbproxy/utils.py` is byte-for-byte identical in `r43` and `r44` (`r43-delta.tsv:146`), as is its live replacement `qubes-core-admin/qubes/ext/utils.py`.
  - Prior tracker/upstream items verified:
    - `ADV:61` / `qubes-issues#11384` / `qubes-desktop-linux-manager#366`: Pango markup in USB device descriptions rendered in `qui-devices` / `qubes-device-agent`.
    - `ADV:91` / `qubes-issues#6768`: qube override-redirect popup hiding focused confirmation prompts with preselected `default_target`.
    - `RETRACTED-19` / `qubes-issues#11323`: `devices_denied` intentionally applies only to manual UI attachment, not auto-attach.
    - `ADV:13`, `ADV:50`, `qubes-issues#11379`, `qubes-app-linux-usb-proxy#65`, `qubes-app-linux-usb-proxy#66`: pertain to `core3ext.py` or VM-side `usb-import`/`usb-export`/`qubes.USB*`, not `qubesusbproxy/utils.py`.
  - Cross-repo similarity check (`qubesidx.py similar` and `qubesidx.py query`): confirmed `qubes-core-admin/qubes/ext/utils.py` is the active cross-repo twin (scores `0.9838` for `device_list_change`, `0.9874` for `_do_confirm_device_attachment`), and already carries the `RemoteVM`, `device.backend_domain == vm`, and `Port(...)` fixes absent from the dead `qubesusbproxy/utils.py`.
