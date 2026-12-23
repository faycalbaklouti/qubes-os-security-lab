# Bug-Class Audit Checklist: Q44-G-0130

Chunk: `Q44-G-0130` | Tree: `r44` | Class: `G` | File: `qubes-core-admin/qubes/vm/adminvm.py:1-533` (30 functions)

## a. C memory & integer safety
- **Checked:** Whole file (`adminvm.py:1-533`).
- **Findings:** Pure Python module; no C code, buffers, or raw pointer arithmetic. Integer conversions inspected:
  - `_default_maxmem` (`adminvm.py:59-61`): validates `val.isdigit()` before `int(val) // 1024` on dom0-only XenStore `/local/domain/0/memory/static-max` or dom0 libvirt XML `currentMemory`.
  - `AdminVM.start_time` (`adminvm.py:166-171`): parses `/proc/uptime` field 0 as `float` and converts timestamp to `int`; reads trusted dom0 `/proc/uptime`.
  - `AdminVM.get_mem` (`adminvm.py:233-243`), `AdminVM.get_mem_static_max` (`adminvm.py:245-251`), `AdminVM.get_cputime` (`adminvm.py:253-260`): operate on hypervisor/libvirt stats (`Host.get_vm_stats` in `qubes/app.py:403-710`) and read-only `maxmem`.
  - `on_feature_pre_set_preload_dispvm_threshold` (`adminvm.py:438-442`): `value.isdigit()` rejects negative values and non-digits.
  - `on_feature_pre_set_preload_dispvm_delay` (`adminvm.py:456-466`): `float(value)` accepts `inf`/`-inf`/`nan` if a dom0 administrator sets them (dom0-only functional edge case, no untrusted caller).
- **Result:** Clean (no cross-boundary security defects).

## b. Shared memory & double-fetch
- **Checked:** XenStore/QubesDB/libvirt reads in `_default_maxmem` (`adminvm.py:49-56`), `AdminVM.__init__` (`adminvm.py:143-144`), `AdminVM.libvirt_domain` (`adminvm.py:192-204`), `AdminVM.get_mem` (`adminvm.py:233-243`), `AdminVM.get_cputime` (`adminvm.py:253-260`), and `AdminVM.untrusted_qdb` (`adminvm.py:320-327`).
- **Findings:**
  - `AdminVM` represents dom0 (`qid=0`, `xid=0`, `name="dom0"`). `/local/domain/0/memory/static-max` is dom0-owned XenStore state, and `qubesdb.QubesDB("dom0")` connects to dom0's local QubesDB daemon (not a guest-writable daemon).
  - `Host.get_vm_stats()` (`qubes/app.py:565-670`) reads `mem_kb` and `cpu_time` from `xc.domain_getinfo` / libvirt for `domid=0`, not guest-writable XenStore `memory/meminfo` (which only populates `memory_with_swap_used`).
  - No shared-memory grant rings or guest-controlled double-fetch paths exist in `adminvm.py`.
- **Result:** Clean.

## c. Path, filename & filesystem safety
- **Checked:** File and path usage across `adminvm.py:1-533`.
- **Findings:**
  - `AdminVM.dir_path = None` (`adminvm.py:70`).
  - `AdminVM.start_time` (`adminvm.py:166`): opens constant path `"/proc/uptime"`.
  - `AdminVM.run_service` (`adminvm.py:380-389`): invokes constant configured binary `qubes.config.system_path["qrexec_rpc_multiplexer"]` (`/usr/lib/qubes/qubes-rpc-multiplexer`). Checked all callers across `r44` that can reach `AdminVM.run_service` / `AdminVM.run_service_for_stdio`:
    - `AppmenusExtension.update_appmenus` / `remove_appmenus` (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:74,100`): passes `"qubes.UpdateAppMenusFor+" + vm.name` and `"qubes.RemoveAppMenusFor+" + vm_name`, where VM names are validated against `^[a-zA-Z][a-zA-Z0-9_-]*$` by `qubes.vm.validate_name`.
    - `MicDeviceExtension.on_device_pre_attach_mic` / `on_device_pre_detach_mic` (`qubes-gui-daemon/qubesguidaemon/mic.py:148,183`): passes `f"qubes.AudioInputEnable+{vm.name}"` / `f"qubes.AudioInputDisable+{vm.name}"` (validated VM name).
    - `USBDeviceExtension.on_device_detach_usb` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:752`): calls `backend.run_service_for_stdio("qubes.USBDetach", user="root", input=f"{attached.port_id}\n".encode())`; when `backend` is `dom0`, `port_id` comes from dom0's own USB QubesDB/udev, not an untrusted VM.
    - `QubesAdminAPI._load_backup_profile` (`qubes-core-admin/qubes/api/admin.py:2448`): reads dom0 `/etc/qubes/backup/<profile>.conf` (dom0-only `admin.backup.Execute` with `"/" not in self.arg`) and calls `"qubes.BackupPassphrase+" + profile_name` on `passphrase_vm` configured in that dom0 file.
- **Result:** Clean.

## d. Protocol framing & escaping
- **Checked:** XML parsing, string formatting, and service/feature arguments (`adminvm.py:55-56, 357-389, 438-533`).
- **Findings:**
  - `_default_maxmem` (`adminvm.py:55-56`): calls `lxml.etree.fromstring(self.libvirt_domain.XMLDesc())` only on non-Xen local libvirt XML for dom0; no guest-controlled XML reaches it.
  - `AdminVM.run_service` (`adminvm.py:359-362`): explicitly rejects `filter_esc=True` (`NotImplementedError`).
  - `AdminVM.on_feature_set_preload_dispvm_max` (`adminvm.py:531`): formats `reason = "global feature was set to " + repr(value)` for internal logging only; `admin.vm.feature.Set` (`qubes/api/admin.py:1553`) already restricts feature values to ASCII `[\x20-\x7E]*`.
  - `AdminVM.devices_denied` (`adminvm.py:111-117`) and `AdminVM.keyboard_layout` (`adminvm.py:120-126`) use `_setter_denied_list` (`qubes/vm/qubesvm.py:147-176`) and `_setter_kbd_layout` (`qubes/vm/qubesvm.py:197-225`), which strictly validate formats with anchored regexes.
- **Result:** Clean.

## e. Command & option injection (Shell/C/Python)
- **Checked:** `AdminVM.run_service` (`adminvm.py:329-389`) and `AdminVM.run_service_for_stdio` (`adminvm.py:391-417`).
- **Findings:**
  - `asyncio.create_subprocess_exec(*cmd, **kwargs)` (`adminvm.py:389`) executes directly without a shell (`shell=False`).
  - When `user != "root"`, `cmd = ["runuser", "-u", user, "--"]` (`adminvm.py:377`) terminates `runuser` options with `--` before appending `[qrexec_rpc_multiplexer, service, source, "name", self.name]`.
  - When `user is None`, `user` is taken from dom0's `qubes` group (`grp.getgrnam("qubes").gr_mem[0]`) with fallback to `"root"` (`adminvm.py:364-370`); no guest controls `user`.
  - `source` is resolved via `self.app.domains[source].name` (`adminvm.py:357`), ensuring only an existing domain name or `"dom0"` is passed.
  - Note: `qubes-core-qrexec/lib/qubes-rpc-multiplexer` (outside this chunk) is executed as the subprocess target, but every caller targeting `AdminVM` passes fixed service prefixes and validated domain/profile names rather than untrusted guest strings.
- **Result:** Clean.

## f. Policy, authorization & state machine
- **Checked:** All `AdminVM` properties (`adminvm.py:70-134`), lifecycle methods (`adminvm.py:262-318`), and preload feature handlers (`adminvm.py:425-533`), plus callers in `qubes/api/admin.py`, `qubes/api/misc.py`, `qubes/ext/admin.py`, and `qubes-rpc-policy/*`.
- **Findings:**
  - Immutable identity properties: `name`, `qid`, `uuid`, `updateable`, and `maxmem` all use `setter=qubes.property.forbidden` (`adminvm.py:72-134`). `default_dispvm` enforces `qubes.vm.setter_disposable_template` (`adminvm.py:91`).
  - `admin.vm.Create.AdminVM` / `admin.vm.CreateInPool.AdminVM` are excluded from installed RPC endpoints (`Makefile:188-189`) and `AdminVM` cannot be created by untrusted qubes under default policy.
  - Lifecycle methods (`start`, `suspend`, `shutdown`, `pause`, `unpause`, `resume`, `kill`, `adminvm.py:262-318`) all unconditionally raise `QubesVMNotHaltedError` or `QubesVMError`, preventing any caller (even with mistaken permission) from altering dom0 power state.
  - Preload feature handlers (`adminvm.py:425-533`) fire only when features are set/deleted on `dom0` (`AdminVM`). Under default `qubes-rpc-policy/`, untrusted qubes cannot call `admin.vm.feature.Set` or `admin.vm.feature.Remove` on `@adminvm`/`dom0` (only `@tag:backup-restore-mgmt` can call `admin.vm.feature.Set` on `@tag:backup-restore-in-progress`, never dom0), and `qubes.FeaturesRequest` (`qubes/api/misc.py:41-81`) fires on `self.src` (the calling guest), never on `dom0`.
  - Noted non-security dom0-admin functional edge cases (not cross-boundary security issues):
    1. In `on_feature_pre_set_preload_dispvm_max` (`adminvm.py:501-509`), if `self.app.default_dispvm` is `None`, validation returns early without checking `value.isdigit()`, allowing a dom0 admin to store a non-digit string in dom0's `preload-dispvm-max` that later raises `ValueError` inside `DVMTemplateMixin.get_feat_global_preload_max()` (`dvmtemplate.py:665`) once `default_dispvm` is set.
    2. In `on_feature_pre_set_preload_dispvm_delay` (`adminvm.py:461-466`), `float(value)` accepts `"nan"`, `"inf"`, `"-inf"`; only a privileged dom0 administrator can set this feature under default policy.
    3. `AdminVM.run_service_for_stdio` (`adminvm.py:404-410`) does not include the `input = b""` workaround for empty stdin pipe present in `QubesVM.run_service_for_stdio` (`qubesvm.py:2343-2345`), though Python 3.13+ fixed bpo-39744.
- **Result:** Clean for cross-boundary security (above edge cases are dom0-local / non-security).

## g. Network & firewall
- **Checked:** Whole file (`adminvm.py:1-533`).
- **Findings:** `AdminVM` does not inherit `NetVMMixin` and contains no networking, routing, nftables/iptables, DNS, or proxy logic.
- **Result:** Clean (not applicable to this module).

## h. Error paths & resource exhaustion
- **Checked:** Exception handling and resource management across all 30 functions (`adminvm.py:1-533`).
- **Findings:**
  - `_default_maxmem` (`adminvm.py:45-64`): catches `(TypeError, ValueError, libvirt.libvirtError)` and falls back to `4096`.
  - `AdminVM.get_mem` (`adminvm.py:233-243`) and `AdminVM.get_cputime` (`adminvm.py:253-260`): use `Host.get_vm_stats()` cache (`qubes/app.py:507-515`) so repeated queries do not spam hypercalls; as documented in prior audit `AUDIT:upstream-delta-2026-12-22` (R1/R2), missing dom0 cache entries raise `KeyError(0)` and `cputime` unit changed to milliseconds, both functional non-security regressions.
  - `AdminVM.start_time` (`adminvm.py:158-172`): uses `with open(...)` context manager and caches `_start_time` after one read.
  - `AdminVM.untrusted_qdb` (`adminvm.py:320-327`) and `AdminVM.libvirt_domain` (`adminvm.py:192-204`): cache single connections rather than leaking FDs per call.
  - `AdminVM.run_service` (`adminvm.py:329-389`): not directly triggerable by untrusted qubes in a loop; callers (`AppmenusExtension`, `MicDeviceExtension`, `USBDeviceExtension`, backup) are policy-gated or dom0-initiated.
  - `AdminVM.on_feature_delete_preload_dispvm_max` (`adminvm.py:482-484`) and `AdminVM.on_feature_set_preload_dispvm_max` (`adminvm.py:531-533`): schedule background tasks via `asyncio.ensure_future(...)` only on dom0 feature mutations (dom0-admin-only).
- **Result:** Clean (no untrusted-qube-triggerable leak or DoS).

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `adminvm`, `AdminVM`, `preload-dispvm`, `run_service`, `maxmem`, `qrexec-rpc-multiplexer`.
- **Findings:**
  - `AUDIT:upstream-delta-2026-12-22` (`tracker/docs/audits/upstream-delta-2026-12-22.md`) already recorded the non-security functional regressions R1 (`AdminVM.get_cputime` unit change ns -> ms) and R2 (`AdminVM.get_mem`/`get_cputime` `KeyError(0)` if dom0 is absent from `get_vm_stats()`).
  - `ADV:49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix` and `AUDIT:exp-u36-2026-12-14` covered preloaded disposable policy/lifecycle issues in `dvmtemplate.py`/`dispvm.py`, not in `adminvm.py`.
  - No historical QSB targets `qubes/vm/adminvm.py`, and no incomplete QSB fix or sibling security defect was found in `adminvm.py`.
- **Result:** Clean.
