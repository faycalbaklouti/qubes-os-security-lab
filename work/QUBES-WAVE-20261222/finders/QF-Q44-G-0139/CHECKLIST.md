# Bug-Class Sweep Checklist - Chunk Q44-G-0139

Chunk scope:
- `qubes-core-admin/qubes/vm/remotevm.py:1-97` (11 functions + 4 class properties)
- `qubes-core-admin/qubes/vm/standalonevm.py:1-76` (2 functions)
- `qubes-core-admin/qubes/vm/templatevm.py:1-188` (8 functions + 2 class properties)

## a. C memory & integer safety
- **Checked:** All 3 files in this chunk are pure Python (`qubes-core-admin/qubes/vm/{remotevm,standalonevm,templatevm}.py`). Checked downstream C boundaries invoked via data from this chunk:
  - `qubes-core-qrexec/daemon/qrexec-daemon.c:878-985` (`parse_policy_response`), `1182-1277` (`handle_execute_service_child`)
  - `qubes-core-qrexec/libqrexec/exec.c:356-450` (`find_file`), `555-640` (`parse_qubes_rpc_command`), `775-830` (`find_qrexec_service`)
- **Found:** No direct C memory corruption in chunk files. Downstream C `parse_policy_response` and `find_file` are reachable with unvalidated `RemoteVM.transport_rpc` strings (see sections c and d, `LEAD Q44-G-0139-01`). `RemoteVM.get_mem` (`remotevm.py:63`), `get_mem_static_max` (`66`), and `get_cputime` (`69`) return literal `0`.

## b. Shared memory & double-fetch
- **Checked:** Checked QubesDB reads/writes and XenStore/SHM interactions reachable from chunk functions:
  - `qubes/api/misc.py:40-83` (`qubes.FeaturesRequest`) -> `qubes/ext/core_features.py:109-206` -> `standalonevm.py:66-76` (`on_domain_import_volume`), `templatevm.py:32-35` (`_default_appvm_default_bootmode`), `templatevm.py:125-139` (`on_feature_bootmode_appvm_set`).
  - `qubes/ext/relay.py:34-65` writing `domain.remote_name or domain.name` to `relayvm.untrusted_qdb` on `domain-init`/`property-set:relayvm`/`domain-start`.
- **Found:** No TOCTOU or shared-memory double-fetch defects inside the chunk. `FeaturesRequest` copies QubesDB keys into an in-memory dict (`untrusted_features`) and validates all values before dispatching `features-request`. `Relay` writes to QubesDB rather than trusting guest-modified keys.

## c. Path, filename & filesystem safety
- **Checked:**
  - `remotevm.py:42-47` (`RemoteVM.transport_rpc`) -> `qubes/api/internal.py:158-162` -> `qubes-core-qrexec/qrexec/policy/parser.py:861-876` -> `qubes-core-qrexec/libqrexec/exec.c:395-400` (`find_file`) and `795-805` (`find_qrexec_service`).
  - `remotevm.py:49-54` (`RemoteVM.remote_name`) -> `qubes/ext/relay.py:41,64` (written as QubesDB value at `/remote/{domain.name}`, where `domain.name` is validated by `validate_name` at `qubes/vm/__init__.py:44-97`).
  - `templatevm.py:41` (`dir_path_prefix = qubes.config.system_path["qubes_templates_dir"]`), `standalonevm.py:33-63` and `templatevm.py:73-108` (`volume_config` static keys `root`, `private`, `volatile`, `kernel`).
- **Found:** **LEAD Q44-G-0139-01** (`remotevm.py:42-47`): `RemoteVM.transport_rpc` has no setter/validator, permitting `/` and `..`. Because `find_file()` in `libqrexec/exec.c:395-400` concatenates `path_start + "/" + name` directly (assuming qrexec service-name sanitization), a `transport_rpc` value such as `../../bin/sh+` (combined with newline truncation) resolves `/etc/qubes-rpc/../../bin/sh` to `/bin/sh` while missing depth-3 `QUBES_RPC_CONFIG_PATH` entries (`/etc/qubes/rpc-config/../../bin/sh` -> `ENOENT`), allowing arbitrary binary or Unix-socket execution on `relayvm` or `dom0`.

## d. Protocol framing & escaping
- **Checked:**
  - `remotevm.py:42-47` (`RemoteVM.transport_rpc`) -> `qubes/__init__.py:409-415` (`property.sanitize` allows `string.printable`, including `\n`, `\r`, spaces, `+`) -> `qubes/api/internal.py:158-162` -> `qubes-core-qrexec/qrexec/policy/parser.py:861-876` (`"\n".join(lines)`) -> `qubes-core-qrexec/daemon/qrexec-daemon.c:892-975` (`parse_policy_response`) and `1241,1254` (`asprintf` into `QUBESRPC` cmdline).
  - `remotevm.py:49-54` (`RemoteVM.remote_name`): unvalidated `type=str` property written to `/remote/<name>` in QubesDB (`qubes/ext/relay.py:41,64`) without `validate_name`.
  - `templatevm.py:32-35,52-58` (`appvm_default_bootmode`) and `standalonevm.py:66-76` (`boot-mode.standalone-default` -> `boot-mode.active`) -> `qubes/vm/qubesvm.py:231-258,1155-1169` -> `templates/libvirt/xen.xml:65-71`.
- **Found:**
  - **LEAD Q44-G-0139-01** (`remotevm.py:42-47`): Newline injection in `transport_rpc` injects arbitrary lines into `qrexec-policy-daemon`'s newline-delimited response protocol. Specifically, `transport_rpc` ending in `\npolicy_source=dom0\nx=` truncates `service=` before `+{request.target}+{request.service}{request.argument}`, injects `policy_source=dom0` (spoofing `QREXEC_REMOTE_DOMAIN=dom0` whenever `request.requested_source` is unset), and causes `parse_policy_response` (`qrexec-daemon.c:966-972`) to ignore the trailing `x=+...` line as an unknown `key=val` entry. Spaces in `transport_rpc` also split tokens in `parse_qubes_rpc_command`/`exec_qubes_rpc2`.
  - **Hardening note (`remotevm.py:49-54`):** `remote_name` also lacks `validate_name`; no core `r44` daemon executes `remote_name`, though the official reference script in `qubes-core-qrexec/doc/qrexec-remotevm.rst:158` passes it unguarded to `ssh "$remote_qube" ... "$remote_qube" "$service"`, where leading `-` or shell metacharacters would inject SSH options/commands.
  - **Clean (`standalonevm.py`, `templatevm.py`):** Libvirt XML rendering uses Jinja2 `autoescape=True` (`qubes/app.py:1394`), and `qubes.FeaturesRequest` (`qubes/api/misc.py:72`) restricts feature values to `[A-Za-z0-9-.,_= ]`.

## e. Command & option injection (Shell/C/Python)
- **Checked:** Checked all subprocess/command construction and argument flows from chunk properties and handlers:
  - `remotevm.py:42-54` (`transport_rpc`, `remote_name`) -> `qrexec-daemon.c:1241,1254` -> `libqrexec/exec.c:119-165,555-640` and `doc/qrexec-remotevm.rst:158`.
  - `standalonevm.py:66-76` and `templatevm.py:32-35,125-162` (`boot-mode.*` -> `bootmode_kernelopts`, `get_default_user`).
- **Found:**
  - `RemoteVM.transport_rpc` (`remotevm.py:42-47`) allows spaces and newlines into `QUBESRPC` command lines (`LEAD Q44-G-0139-01`).
  - `RemoteVM.remote_name` (`remotevm.py:49-54`) lacks `validate_name` (hardening gap noted under section d).
  - Neither `standalonevm.py` nor `templatevm.py` invokes any shell or subprocess directly. (The known `boot-mode.default-user.*` space/hyphen validation gap in `core_features.py`/`qubesvm.py` is outside this chunk and was already triaged as non-security in `tracker/work/FINDINGS-ENTRY-POINTS-20261217/SUMMARY.md:47`.)

## f. Policy, authorization & state machine
- **Checked:**
  - `remotevm.py:34-40` (`RemoteVM.relayvm`), `qubes/vm/__init__.py:706-767` (`VMProperty`), `qubes/vm/adminvm.py:67` (`class AdminVM(LocalVM)`), `qubes/ext/admin.py:53,68-123` (`PROHIBITED_PROPERTIES`, `PROTECTED_TAG_PREFIXES`), `qubes/ext/relay.py:26-65`, `qubes/api/admin.py:344-378,1564-1744,1789-1820`, `qubes-core-qrexec/qrexec/policy/parser.py:853-876,1055-1067`.
  - `remotevm.py:72-97` (`is_running`, `is_halted`, `get_power_state`, `start`, `suspend`, `shutdown`, `kill`) against callers in `qubes/api/admin.py`, `qubes/api/internal.py`, `qubes/app.py`, `qubes/ext/{block,utils}.py`.
  - `templatevm.py:60-68` (`TemplateVM.netvm` default `None` + `QubesVM.netvm._setter`), `templatevm.py:111-188` (event propagation and preload refresh).
  - `standalonevm.py:32-76` (volume config and `domain-import-volume`).
- **Found:**
  - **LEAD Q44-G-0139-02** (`remotevm.py:34-40`): `RemoteVM.relayvm` uses `qubes.VMProperty` with default `vmclass=LocalVM` and no setter rejecting `AdminVM` (`dom0`). Because `AdminVM` subclasses `LocalVM` (`adminvm.py:67`), any caller granted `admin.vm.property.Set` on a `RemoteVM` can set `relayvm=dom0`. `qubes/ext/relay.py:59-64` then tags the `RemoteVM` with `relayvm-dom0` and writes `/remote/<name>` to `dom0.untrusted_qdb`, and `AllowResolution.execute` (`parser.py:854-876`) redirects any policy-allowed qrexec call targeting that `RemoteVM` to `target=dom0` (`run_qrexec_to_dom0`), bypassing dom0 qrexec policy completely and escalating `LEAD Q44-G-0139-01` to full arbitrary code execution in `dom0`.
  - **Non-security functional notes:**
    - Setting `RemoteVM.relayvm` to a VM whose name contains `.` raises `ValueError("Invalid character in tag")` in `qubes/ext/relay.py:60` (`Tags.add("relayvm-" + newvalue.name)`) after `property.__set__` has already mutated `relayvm` in memory (sibling of `ADV:11`'s dotted `guivm-`/`audiovm-` bug).
    - `TemplateVM.on_feature_bootmode_appvm_set` (`templatevm.py:133-139`) fires `property-reset:bootmode` on child AppVMs twice (once via `property-reset:appvm_default_bootmode` -> `on_property_bootmode_appvm_reset`, once directly in lines 137-139), and has no handler for `domain-feature-delete:boot-mode.appvm-default`.
    - `TemplateVM.on_property_set_child` (`templatevm.py:164-188`) omits `property-set:allowed_reboots` and `property-reset:*` events.
    - `TemplateVM.appvms` (`templatevm.py:43-50`) checks `vm.template is self` rather than `active_template`, so a running disposable template with a deferred template switch is skipped on `old_template` shutdown (`on_template_domain_shutdown`).
    - None of these functional notes break a security trust boundary.

## g. Network & firewall
- **Checked:** `templatevm.py:60-68` (`TemplateVM.netvm` default `None` and reuse of `QubesVM.netvm._setter` from `qubes/vm/mix/net.py:69`). Neither `remotevm.py` nor `standalonevm.py` defines firewall or networking rules directly (`StandaloneVM` inherits `QubesVM`/`NetVMMixin`).
- **Found:** Clean. `TemplateVM.netvm` defaults to `None` (templates remain disconnected from the network by default) and enforces `value.provides_network` and netvm cycle checks via `QubesVM.netvm._setter`.

## h. Error paths & resource exhaustion
- **Checked:**
  - `remotevm.py:56-97`: `__init__` enables events only when `xml is None` (matching `BaseVM` XML load lifecycle); `start`/`suspend`/`shutdown`/`kill` unconditionally raise `QubesException` subclasses caught cleanly by `qubesd` (`qubes/api/__init__.py:482`); `QubesInternalAPI.suspend_pre` (`qubes/api/internal.py:366`) skips non-`LocalVM` domains before calling `vm.suspend()`; `VMCollection.__delitem__` (`qubes/app.py:839`) skips `is_halted()` for non-`QubesVM` domains.
  - `templatevm.py:111-139`: checked whether a compromised `TemplateVM` toggling `boot-mode.appvm-default` via `qubes.FeaturesRequest` or shutting down repeatedly can exhaust dom0 resources via `refresh_outdated_preload()`. Verified in `qubes/vm/mix/dvmtemplate.py:567-598,725-755` that preloads are removed from the preload list before cleanup (preventing duplicate concurrent cleanup on repeat triggers) and replacement count is capped by `preload-dispvm-max` and available host memory threshold.
  - `standalonevm.py:32-76`: no locks, FDs, or unbounded loops.
- **Found:** Clean (no cross-boundary DoS or resource leak in this chunk).

## i. Historical QSB & duplicate check
- **Checked:** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `remotevm`, `standalonevm`, `templatevm`, `RemoteVM`, `relayvm`, `transport_rpc`, `remote_name`, `boot-mode`, `appvm_default_bootmode`, `policy_source`, and `qubes/vm/`.
  - `QSB-050` (2019, `qubes-core-admin-client` reinstall private volume reset): historical note in `templatevm.py:88-92` only; unrelated to current chunk code.
  - `ADV:20` / `QubesOS/qubes-core-qrexec#263` (`request.target` vs resolved target in `AllowResolution.execute`, and missing `policy_source=` for RemoteVM->dom0 calls): distinct from both `LEAD Q44-G-0139-01` (unvalidated `transport_rpc` newline injection + `find_file` path traversal) and `LEAD Q44-G-0139-02` (`relayvm` accepting `AdminVM`/`dom0`).
  - `ADV:11` (dotted qube name in `guivm-`/`audiovm-` tags and `\x0b`/`\x0c` XML save failures): covers `qubes/__init__.py:438` and `guivm`/`audiovm`, does not cover `RemoteVM.transport_rpc` newline/path injection or `RemoteVM.relayvm=dom0`; dotted `relayvm-` tag crash is a sibling of `ADV:11` and kept as a non-security note.
  - `tracker/work/FINDINGS-ENTRY-POINTS-20261217/SUMMARY.md:47` (`boot-mode.default-user.*`): outside this chunk (`core_features.py` / `qubesvm.py`) and already assessed as non-security.
- **Found:** Both `LEAD Q44-G-0139-01` and `LEAD Q44-G-0139-02` are **new** and not present in `history.tsv` or `ref/tracker/`. Both exist identically in `r43` and `r44` (`diff -u` of `remotevm.py` between `r43` and `r44` is empty).
