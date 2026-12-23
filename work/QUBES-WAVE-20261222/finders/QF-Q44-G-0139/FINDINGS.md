# Findings - Chunk Q44-G-0139

## LEAD Q44-G-0139-01 | qubes-core-admin/qubes/vm/remotevm.py:42 | Unvalidated RemoteVM.transport_rpc allows qrexec policy line injection (policy_source spoofing) and libqrexec path traversal to arbitrary executables

### Trust boundary and call chain
- **Trust boundary:** `delegated Admin API caller (e.g., GuiVM or scoped management qube with admin.vm.property.Set on a RemoteVM) -> relayvm` (and `-> dom0` when chained with `LEAD Q44-G-0139-02`).
- **Call chain:**
  1. `qubes-core-admin/qubes/api/admin.py:352` (`QubesAdminAPI.vm_property_set` -> `_property_set` at `368-378`) accepts `admin.vm.property.Set+transport_rpc` and sanitizes the payload via `property.sanitize` (`qubes-core-admin/qubes/__init__.py:380-415`), which accepts every character in `string.printable` (including `\n`, `\r`, spaces, `/`, `..`, `+`, `=`).
  2. `qubes-core-admin/qubes/vm/remotevm.py:42-47` (`RemoteVM.transport_rpc`) defines no `setter` or character/format validator, storing the untrusted string verbatim and saving it to `qubes.xml` (XML 1.0 allows `\n`).
  3. `qubes-core-admin/qubes/api/internal.py:158-162` (`SystemInfoCache.get_system_info`) serializes `domain.transport_rpc` verbatim into `system_info["domains"][name]["transport_rpc"]`.
  4. When any qube makes any policy-allowed qrexec call to the `RemoteVM`, `qubes-core-qrexec/qrexec/policy/parser.py:854-876` (`AllowResolution.execute`) constructs `service = f"{transport_rpc}+{request.target}+{request.service}{request.argument}"`, appends `f"service={service}"` to `lines`, and returns `"\n".join(lines)` via `qrexec-policy-daemon` (`qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:134-142`).
  5. `qubes-core-qrexec/daemon/qrexec-daemon.c:878-985` (`parse_policy_response`) splits the response on `"\n"` (`strsep(&resp, "\n")`), accepts injected `policy_source=<domain>` whenever `request.requested_source` was unset, sets `*service_name` to the truncated prefix before `\n`, and ignores any trailing unknown `key=val` line (`strchr(current_response, '=') != NULL`, lines `966-972`).
  6. `qubes-core-qrexec/daemon/qrexec-daemon.c:1210-1265` (`handle_execute_service_child`) formats `QUBESRPC <service_name> <source_domain> ...` and passes it to `qrexec_execute_vm` (`relayvm`) or `run_qrexec_to_dom0` (if `relayvm` is `dom0`).
  7. On the target (`relayvm` via `qrexec-agent`, or `dom0` via `run_qrexec_to_dom0` at `qrexec-daemon-common.c:526-535`), `qubes-core-qrexec/libqrexec/exec.c:580-630` (`parse_qubes_rpc_command`), `795-805` (`find_qrexec_service`), and `395-400` (`find_file`) concatenate `path_start + "/" + name` with no `/` or `..` rejection and execute the resolved binary via `exec_qubes_rpc2` (`libqrexec/exec.c:150-165`) or connect to it if it is a Unix socket (`exec.c:807-825`).

### Attacker-controlled input, vulnerable code, and impact
- **Attacker controls:** The string stored in `RemoteVM.transport_rpc` (any ASCII printable characters, including `\n`, `/`, `..`, `+`, `' '`, `=`).
- **Vulnerable code (`qubes-core-admin/qubes/vm/remotevm.py:42-47`):**
```python
    transport_rpc = qubes.property(
        "transport_rpc",
        type=str,
        default=None,
        doc="Transport RPC used by the relay.",
    )
```
- **Downstream sinks (`qubes-core-qrexec/qrexec/policy/parser.py:861-876` and `libqrexec/exec.c:395-400`):**
```python
            transport_rpc = target_info["transport_rpc"]

            service = f"{transport_rpc}+{request.target}+{request.service}"
            service += f"{request.argument}"
            lines.extend(
                [
                    f"target={relayvm_name}",
                    f"target_uuid=uuid:{relayvm_info['uuid']}",
                    f"autostart={self.autostart}",
                    f"requested_target={request.target}",
                    f"service={service}",
                ]
            )
            if request.requested_source:
                lines.append(f"policy_source={request.source}")
            return "\n".join(lines)
```
```c
        memcpy(buffer, path_start, path_length);
        buffer[path_length] = '/';
        strcpy(buffer + path_length + 1, name);
        //LOG(INFO, "stat(%s)", buffer);
        res = lstat(buffer, statbuf);
```
- **What goes wrong:**
  1. **Policy-protocol line injection and caller spoofing:** Because `transport_rpc` accepts `\n`, setting it to `<chosen_service>+\npolicy_source=dom0\nx=` causes `parse_policy_response` to truncate `service=` at `<chosen_service>+` (dropping `+{request.target}+{request.service}{request.argument}`), accept the injected `policy_source=dom0` (spoofing `QREXEC_REMOTE_DOMAIN=dom0` on normal local calls where `request.requested_source` is unset), and ignore the trailing `x=+<target>+<service><arg>` line because it contains `=`. This allows invoking any arbitrary `/etc/qubes-rpc/*` service on `relayvm` (for example `qubes.VMRootShell+`) with empty argument and spoofed `QREXEC_REMOTE_DOMAIN=dom0` on any policy-allowed call to the `RemoteVM`, bypassing qrexec policy for `relayvm`.
  2. **Path traversal to arbitrary binaries or Unix sockets:** Because `QUBES_RPC_CONFIG_PATH` entries (`/run/qubes/rpc-config`, `/etc/qubes/rpc-config`) have depth 3 while `QREXEC_SERVICE_PATH` entries (`/run/qubes-rpc`, `/etc/qubes-rpc`) have depth 2 (`libqrexec/qrexec.h:188,191`), a `transport_rpc` prefix of `../../bin/sh+\npolicy_source=dom0\nx=` misses `load_service_config_raw` (`ENOENT`, returning `0`) and resolves `/etc/qubes-rpc/../../bin/sh` to `/bin/sh` in `find_qrexec_service`, causing `exec_qubes_rpc2` (`argv = ["/etc/qubes-rpc/../../bin/sh", NULL]`) to execute `/bin/sh` with vchan stdin/stdout directly on `relayvm` (or in `dom0` when combined with `LEAD Q44-G-0139-02`).
  3. **Related hardening note (`remotevm.py:49-54`):** `RemoteVM.remote_name` similarly omits `validate_name` (`qubes/vm/__init__.py:44-97`), writing unvalidated printable strings to `/remote/<name>` in `relayvm`'s QubesDB (`qubes/ext/relay.py:41,64`); while no core `r44` daemon executes `remote_name`, the reference transport script in `qubes-core-qrexec/doc/qrexec-remotevm.rst:158` passes it directly to `ssh "$remote_qube" ...`.

### Preconditions and unverified assumptions
- **Preconditions under Qubes OS defaults:** Not reachable on an unmodified default Qubes OS installation (no `RemoteVM` exists by default and `include/admin-local-rwx` is empty). Reachable in opt-in configurations where a `RemoteVM` exists and a non-dom0 qube (such as a `GuiVM` or delegated management qube, a boundary `qubes/ext/admin.py:53` already enforces via `PROTECTED_TAG_PREFIXES = (..., "relayvm-")`) is allowed `admin.vm.property.Set` on that `RemoteVM`, plus any single qrexec service allowed to call that `RemoteVM`.
- **Assumptions not yet runtime-tested:** Source-review only; live execution behavior of `exec_qubes_rpc2` and `qrexec-daemon` with a newline-containing `transport_rpc` has not been run on a live Qubes host.

### Decisive observation for verification
- After setting `transport_rpc` on a `RemoteVM` via `admin.vm.property.Set+transport_rpc` to a value containing a newline and `policy_source=dom0` (or a `../../` relative path):
  - **Pre-fix:** `admin.vm.property.Set` succeeds (`0\0`), `SystemInfoCache` exposes the multiline string, `AllowResolution.execute()` emits a separate `policy_source=dom0` line and truncated `service=` line, `parse_policy_response()` returns `RESPONSE_ALLOW` with `*policy_source == "dom0"` and `*service_name` equal to the injected service, and `find_file()` resolves `../../bin/sh` to `/bin/sh`.
  - **Post-fix:** `RemoteVM.transport_rpc` setter rejects any value that is not a valid single qrexec service name (rejecting `\n`, spaces, `/`, `..`, `+`, and non-service-name characters) with `QubesPropertyValueError`, and defense-in-depth checks in `AllowResolution.execute()` and `find_file()` reject newlines and path separators.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New.**
  - `ADV:20` / `QubesOS/qubes-core-qrexec#263` addresses `request.target` vs resolved target and missing `policy_source=` for RemoteVM->dom0 calls; it does not cover `transport_rpc` validation, newline injection, or `find_file` path traversal.
  - `ADV:11` addresses `\x0b`/`\x0c` XML save failures in generic string properties and explicitly noted `\n` is accepted by XML; it does not cover `transport_rpc` protocol injection into `qrexec-policy-daemon`.

### Comparison with r43 tree
- `r43` (`qubes-core-admin/qubes/vm/remotevm.py`) is byte-for-byte identical to `r44` (`diff -u` returned exit code `0`), so `r43` has the exact same vulnerable code.

### Cross-repo variant check
- `qubesidx.py similar r44:qubes-core-admin/qubes/vm/remotevm.py:RemoteVM.__init__:56` returned `QubesVM.__init__`, `LocalVM.__init__`, `AdminVM.__init__`, `DispVM.__init__`, `BaseVM.__init__`, `AppVM.__init__`; none of those classes define a property interpolated into `qrexec-policy-daemon`'s `service=` line.
- `qubesidx.py query "qrexec policy AllowResolution RemoteVM transport_rpc relayvm service target"` top hits checked:
  - `qubes-core-qrexec/qrexec/policy/parser.py:AllowResolution.execute` (`795-889`): checked all other interpolated values (`target`, `target_uuid`, `autostart`, `requested_target`, `policy_source`, `user`) — all other `system_info`-derived fields are validated domain names (`validate_name`) or UUIDs; only `transport_rpc` is an unvalidated `str` property.
  - `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:handle_request` (`343-417`): does not sanitize `system_info["domains"][...]["transport_rpc"]`.
  - `qubes-core-qrexec/daemon/qrexec-daemon.c:handle_execute_service_child` (`1182-1277`): passes `service_name` from policy response straight into `QUBESRPC` command line without re-calling `sanitize_name()`.
  - `qubes-core-admin/qubes/ext/relay.py:Relay.on_domain_start` (`34-42`): writes unvalidated `remote_name` to QubesDB (hardening sibling noted above).

### Confidence
- **High.** Every step from `qubes.property.sanitize` through `SystemInfoCache`, `AllowResolution.execute`, `parse_policy_response`, `handle_execute_service_child`, `load_service_config_raw`, `find_file`, and `exec_qubes_rpc2` was verified directly in the `r44` source with no gaps; the opt-in delegated Admin API precondition is clearly bounded.

---

## LEAD Q44-G-0139-02 | qubes-core-admin/qubes/vm/remotevm.py:34 | RemoteVM.relayvm defaults to vmclass=LocalVM, allowing dom0 (AdminVM) as relay and redirecting RemoteVM calls into dom0

### Trust boundary and call chain
- **Trust boundary:** `delegated Admin API caller (e.g., GuiVM or scoped management qube with admin.vm.property.Set on a RemoteVM) -> dom0`.
- **Call chain:**
  1. `qubes-core-admin/qubes/api/admin.py:352` (`QubesAdminAPI.vm_property_set` -> `_property_set` at `368-378`) accepts `admin.vm.property.Set+relayvm` with payload `b"dom0"`.
  2. `qubes-core-admin/qubes/vm/remotevm.py:34-40` defines `relayvm = qubes.VMProperty("relayvm", load_stage=4, allow_none=True, default=None)` without specifying `vmclass=qubes.vm.qubesvm.QubesVM` or a `setter` rejecting `AdminVM`.
  3. `qubes-core-admin/qubes/vm/__init__.py:706-767` (`VMProperty.__init__` and `__set__`) defaults `vmclass=LocalVM` and checks `isinstance(vm, LocalVM)`. Because `AdminVM` inherits from `LocalVM` (`qubes-core-admin/qubes/vm/adminvm.py:67`: `class AdminVM(LocalVM):`), `dom0` passes validation.
  4. `qubes-core-admin/qubes/ext/admin.py:68-107` only blocks `PROHIBITED_PROPERTIES = ["allowed_reboots_counter", "active_template"]` and performs no check that the caller may target `newvalue` (`dom0`) on `admin.vm.property.Set+relayvm`.
  5. `qubes-core-admin/qubes/ext/relay.py:49-65` (`Relay.on_property_set`) adds the protected tag `relayvm-dom0` to the `RemoteVM` and writes `/remote/<subject.name>` directly into `dom0.untrusted_qdb` (which `AdminVM.untrusted_qdb` provides at `qubes/vm/adminvm.py:318`).
  6. `qubes-core-admin/qubes/api/internal.py:153-157` (`SystemInfoCache.get_system_info`) publishes `"relayvm": "dom0"` for the `RemoteVM`.
  7. When any qube invokes any policy-allowed qrexec service on that `RemoteVM`, `qubes-core-qrexec/qrexec/policy/parser.py:854-876` (`AllowResolution.execute`) rewrites the policy verdict to `target=dom0`, `target_uuid=uuid:00000000-0000-0000-0000-000000000000`, `service={transport_rpc}+{request.target}+{request.service}{request.argument}` — bypassing the `is_dom0(target)` checks and all dom0 qrexec policies.
  8. `qubes-core-qrexec/daemon/qrexec-daemon.c:1232-1250` (`handle_execute_service_child`) sees `target_refers_to_dom0("dom0") == true` and invokes `run_qrexec_to_dom0(...)`, executing `transport_rpc` directly in `dom0`.

### Attacker-controlled input, vulnerable code, and impact
- **Attacker controls:** The `relayvm` property value (`"dom0"`) via `admin.vm.property.Set+relayvm` on a `RemoteVM` the attacker is permitted to configure.
- **Vulnerable code (`qubes-core-admin/qubes/vm/remotevm.py:34-40`):**
```python
    relayvm = qubes.VMProperty(
        "relayvm",
        load_stage=4,
        allow_none=True,
        default=None,
        doc="Local qube used as relay.",
    )
```
- **Relevant `VMProperty` default (`qubes-core-admin/qubes/vm/__init__.py:706`) and `AdminVM` inheritance (`qubes/vm/adminvm.py:67`):**
```python
    def __init__(self, name, vmclass=LocalVM, allow_none=False, **kwargs):
```
```python
class AdminVM(LocalVM):
```
- **What goes wrong:**
  1. **Direct dom0 qrexec policy bypass and privilege escalation:** A delegated management qube or `GuiVM` that has `admin.vm.property.Set` only on a `RemoteVM` (and is explicitly denied all dom0 services) can set `relayvm=dom0`. Any subsequent policy-allowed call to that `RemoteVM` (such as stock `qubes.OpenURL`/`qubes.Filecopy` or a custom non-dom0 rule) is silently redirected by `AllowResolution.execute` into `run_qrexec_to_dom0` for whatever service is named in `transport_rpc`. Combined with `LEAD Q44-G-0139-01` (`transport_rpc = "../../bin/sh+\npolicy_source=dom0\nx="` or a dom0 RPC such as `policy.Replace+...`), this yields direct arbitrary code execution in `dom0` with spoofed `source_domain=dom0`.
  2. **Unauthorized writes to dom0's QubesDB:** `qubes/ext/relay.py:61-64` immediately writes `/remote/<subject.name>` into `dom0`'s QubesDB.
  3. **Related functional note:** Setting `relayvm` to any VM whose name contains `.` fails in `qubes/ext/relay.py:60` (`Tags.add("relayvm-" + newvalue.name)` raises `ValueError`) after `relayvm` has already been updated in memory (sibling of `ADV:11`).

### Preconditions and unverified assumptions
- **Preconditions under Qubes OS defaults:** Not reachable on an unmodified default Qubes OS installation (no `RemoteVM` exists by default and `include/admin-local-rwx` is empty). Reachable whenever a non-dom0 qube is granted `admin.vm.property.Set` (or `admin.vm.property.Set+relayvm`) on a `RemoteVM` (delegated administration / `GuiVM` / RemoteVM management setups) and any qube can invoke at least one allowed qrexec service targeting that `RemoteVM`.
- **Assumptions not yet runtime-tested:** Source-review only; not yet executed against a live `qubesd` + `qrexec-daemon` instance.

### Decisive observation for verification
- Call `admin.vm.property.Set+relayvm` on a `RemoteVM` with payload `b"dom0"` (and then invoke a policy-allowed service targeting that `RemoteVM`):
  - **Pre-fix:** `admin.vm.property.Set+relayvm` succeeds (`0\0`), `relayvm-dom0` tag is added, `/remote/<name>` is written to dom0 QubesDB, `AllowResolution.execute()` emits `target=dom0` and `service=<transport_rpc>+...`, and `qrexec-daemon` enters the `target_is_dom0` (`run_qrexec_to_dom0`) branch.
  - **Post-fix:** `RemoteVM.relayvm` specifies `vmclass=qubes.vm.qubesvm.QubesVM` (or a setter rejecting `AdminVM`), so `admin.vm.property.Set+relayvm` with `dom0` raises `QubesPropertyValueError` (`wrong VM class`), and `AllowResolution.execute()` refuses `is_dom0(relayvm_name)` as defense in depth.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New.** Neither `ADV:20`, `ADV:41`, `ADV:11`, nor any open submission covers `RemoteVM.relayvm` accepting `AdminVM` (`dom0`).

### Comparison with r43 tree
- `r43` (`qubes-core-admin/qubes/vm/remotevm.py`) is identical to `r44`, so `r43` is equally affected.

### Cross-repo variant check
- `qubesidx.py query "VMProperty LocalVM AdminVM setter validation qubes property sanitize"` and direct audit of every `VMProperty(` in `qubes-core-admin/qubes/`:
  - `qubes/vm/templatevm.py:60` (`TemplateVM.netvm`) and `qubes/app.py:1178` (`default_netvm`): setters check `value.provides_network` (rejects `AdminVM`).
  - `qubes/vm/appvm.py:113,121` (`template`, `active_template`) and `qubes/app.py:1187` (`default_template`): explicit `vmclass=TemplateVM` (rejects `AdminVM`).
  - `qubes/vm/dispvm.py:272,280,319`, `qubes/vm/qubesvm.py:1025,1034`, `qubes/vm/adminvm.py:83`, `qubes/app.py:1214,1224`: setters enforce `template_for_dispvms` and `isinstance(value, QubesVM)` (rejects `AdminVM`).
  - `qubes/vm/qubesvm.py:824,832` (`guivm`, `audiovm`) and `qubes/app.py:1162,1170` (`default_guivm`, `default_audiovm`): `AdminVM` (`dom0`) is intentionally valid (the default GuiVM/AudioVM).
  - `qubes/app.py:1194,1202` (`updatevm`, `clockvm`): global (`admin.property.Set`, `dest_adminvm=True`) properties also default to `vmclass=LocalVM`; unlike `RemoteVM.relayvm`, they are global dom0 properties and do not redirect arbitrary VM-to-RemoteVM qrexec calls into `run_qrexec_to_dom0`.

### Confidence
- **High.** Verified directly across `remotevm.py:34`, `qubes/vm/__init__.py:706-767`, `adminvm.py:67,318`, `ext/relay.py:49-65`, `api/internal.py:153-157`, `qrexec/policy/parser.py:854-876`, and `daemon/qrexec-daemon.c:1232-1250`.
