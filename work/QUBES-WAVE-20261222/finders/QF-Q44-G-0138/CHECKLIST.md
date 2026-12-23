# Security Audit Checklist — Chunk Q44-G-0138

- **Chunk:** `Q44-G-0138` (`tree r44`, class `G`, 642 lines, 25 functions)
- **File:** `qubes-core-admin/qubes/vm/qubesvm.py:2845-3486`
- **Threat model:** Untrusted qube / stubdom / USBVM / NetVM / peer qube -> dom0 (`qubesd`) or another trust domain under Qubes OS defaults.
- **Result:** 0 cross-boundary security leads across all 25 functions (several dom0-only functional/reliability notes documented below).

## a. C memory & integer safety
- **Scope checked:** Pure Python module (`qubesvm.py:2845-3486`). Checked all native-library / C-extension crossings invoked from this chunk:
  - `libvirt` domain calls in `set_power_state` (`:3038-3055`), `is_running` (`:3082`), and `_update_libvirt_domain` (`:3397`).
  - XenStore (`xen.lowlevel.xs`) calls in `start_time` (`:3172-3177`), `create_xs_entries` (`:3267-3276`), and `on_property_set_maxmem` (`:3351-3355`).
  - QubesDB (`qubesdb`) writes/removals in `create_qdb_entries` (`:3282-3325`) and `update_qdb_netvm_entries` (`:3362-3390`).
  - `libqubes-pure` ctypes call in `qubes/api/admin.py:2753-2768` upstream of `set_notes` (`:3243-3255`).
  - Integer conversions: `self.maxmem * 1024` (`:3144`, `:3275`, `:3354`) uses Python arbitrary-precision `int` validated non-negative by `_setter_non_negative_int` (`qubesvm.py:883`); `int(float(start_time))` (`:3177`) parses dom0-owned XenStore `/vm/<uuid>/start_time`; `int(info[self.xid]["cpu_time"] / 1000000)` (`:3157`) uses Xen hypervisor `cpu_time`.
- **Findings:** Clean. Note that `create_xs_entries` (`:3266-3270`) intentionally grants guest write access to `memory/meminfo` and `memory/swapinfo`; the downstream float-overflow DoS on 310+ digit `meminfo` strings lives in `qubes/qmemman/algo.py:37-56` (outside this chunk, previously tracked in `ref/tracker/audit/phase1/core-admin.md` M1), and `qubes/app.py:564-584` validates `isascii()` + `isdigit()` within XenStore entry quotas.

## b. Shared memory & double-fetch
- **Scope checked:** XenStore and QubesDB interactions across the chunk:
  - `start_time` (`:3172-3177`): reads `/vm/{self.uuid}/start_time` once and caches in `self._start_time` (cleared in `on_libvirt_domain_stopped` at `:1929`). `/vm/<uuid>` is owned by dom0/libxl and not writable by domU.
  - `create_xs_entries` (`:3261-3276`): runs in `start()` (`:1646`) immediately after `libvirt_domain.createWithFlags(VIR_DOMAIN_START_PAUSED)` (`:1641`) while the guest is still paused. Explicitly calls `xs.set_permissions(..., [{"dom": xid}])` only for `memory/meminfo` and `memory/swapinfo`; `memory/hotplug-max` (`:3272-3276`) inherits dom0-owned read-only `/local/domain/<xid>/memory` permissions from libxl, preventing the guest from forging `hotplug-max` read by `qubes/qmemman/systemstate.py:200-206`.
  - `create_qdb_entries` (`:3278-3327`) and `update_qdb_netvm_entries` (`:3357-3390`): one-way dom0 -> guest writes to `self.untrusted_qdb`; dom0 never reads back the keys written here (`/name`, `/type`, `/default-user`, `/qubes-*`).
  - `get_mem` (`:3125-3136`) and `get_cputime` (`:3146-3157`): read Xen hypervisor fields (`memory_assigned_usable`, `cpu_time`) from `self.app.host.get_vm_stats()`, never guest-controlled `memory_with_swap_used` or `swap_used`.
- **Findings:** Clean.

## c. Path, filename & filesystem safety
- **Scope checked:** Every filesystem path constructed or opened in the chunk:
  - `is_qrexec_running` (`:3104-3105`): `os.path.exists("/var/run/qubes/qrexec.%s" % name)` where `self.name` is validated by `qubes/vm/__init__.py:44-98` (`validate_name`: max 31 chars, `\A[a-zA-Z][a-zA-Z0-9_.-]*\Z`, forbids leading `.`/`-`/`_`/digit, forbids `/`, forbids ending in `-dm` so `self.name + "-dm"` cannot collide with another qube). `/var/run/qubes/` is dom0-owned.
  - `kernelopts_common` (`:3193-3200`): `os.path.join(self.storage.kernels_dir, "default-kernelopts-common.txt")`. `self.kernel` is dom0/Admin-API controlled and `_setter_kernel` (`qubesvm.py:69-81`, outside chunk) rejects `/`. (Minor outside-chunk hardening note: `_setter_kernel` does not explicitly reject `".."` or `"."`, which can reach `/var/lib/qubes/default-kernelopts-common.txt`, still dom0-owned and non-guest-writable.)
  - `notes_file` (`:3224-3227`), `get_notes` (`:3229-3241`), `set_notes` (`:3243-3255`): joins validated dom0 `self.dir_path` (`/var/lib/qubes/<prefix>/<name>`) with hardcoded `"notes.txt"`. Directory is dom0-owned (`0o775`, `root:qubes`); no guest filesystem access.
- **Findings:** Clean.

## d. Protocol framing & escaping
- **Scope checked:**
  - `_update_libvirt_domain` (`:3393-3410`) -> `BaseVM.create_config_file` (`qubes/vm/__init__.py:620-634`) -> `templates/libvirt/xen.xml` and `templates/libvirt/devices/{block,net,pci}.xml`: Jinja2 environment sets `autoescape=True` (`qubes/app.py:1394`), closing QSB-066 XML injection. Checked every template variable: no `|safe` filters exist; `kernelopts_common` (`:3180-3218`) uses hex `self.uuid.hex` and dom0 kernel opts; `bootmode_kernelopts` (`qubesvm.py:1155-1170`) comes from `qubes.FeaturesRequest` restricted to `[A-Za-z0-9\-.,_= ]` in `qubes/api/misc.py:69-75`; block `port_id` is restricted to `\A[a-z0-9-]{1,12}\Z` in `qubes/ext/block.py:42`.
  - `set_notes` (`:3243-3255`): caller `qubes/api/admin.py:2744-2774` enforces 256,000-byte payload limit, strict UTF-8 decoding, and `libqubes-pure` `qubes_pure_code_point_safe_for_display` sanitization (plus `\t\n`).
  - `create_qdb_entries` (`:3278-3327`): writes `/qubes-random-seed` using `base64.b64encode(qubes.utils.urandom(64))` (88 ASCII bytes, fresh SHA-512 of `os.urandom(64)`). `/default-user` (`:3284`) uses `self.get_default_user()`, which can reflect TemplateVM/StandaloneVM `boot-mode.default-user.<mode>` filtered to `safe_set` in `qubes/api/misc.py:69-75` (same-or-lower trust target: TemplateVM already owns its derived AppVMs' rootfs).
- **Findings:** Clean.

## e. Command & option injection (Shell/C/Python)
- **Scope checked:** Searched all 642 lines for `subprocess`, `os.system`, `popen`, `eval`, `exec`, shell expansion, and argument construction.
  - None of the 25 functions execute subprocesses directly.
  - `create_qdb_entries` (`:3316`) calls `qubes.utils.get_timezone()` (`qubes/utils.py:48-72`), which only inspects dom0 `/etc/localtime` and (in the hardlink fallback) invokes `find` with argv list and `str(tz_info.st_ino)` (no untrusted input).
  - Checked indirect flow of `get_default_user()` (`:3284`) to `start_qrexec_daemon` (`qubesvm.py:2604-2611`): uses `execve` argv list with `--` option terminator.
- **Findings:** Clean.

## f. Policy, authorization & state machine
- **Scope checked:**
  - `set_power_state` (`:2846-3055`), `is_halted` (`:3057-3063`), `is_running` (`:3065-3083`), `is_paused` (`:3085-3093`): verified state transitions against `on_libvirt_domain_lifecycle` (`qubesvm.py:1824-1938`) and `xen.xml:113-115` (`on_poweroff=destroy`, `on_reboot=preserve`, `on_crash=destroy`). Guest self-halt/crash/reboot/S3-suspend all fire libvirt events that update `_power_state`, `_is_running`, and `_start_time`.
    - *Functional note (dom0-only):* `is_paused` (`:3093`) checks `self._power_state == "Paused"` without calling `self.set_power_state()`, so if `qubesd` restarts while a domain is already paused and `is_paused()` runs before `get_power_state()`, it returns `False`. Not guest-triggerable.
  - `on_domain_is_fully_usable` (`:3110-3121`): `qrexec` feature from `qubes.FeaturesRequest` (`qubes/ext/core_features.py:221-225`) is ignored for template-based VMs and cannot override an already-set `qrexec` feature.
  - `on_property_pre_set_maxmem` (`:3329-3340`) & `on_property_set_maxmem` (`:3342-3355`): gated by `admin.vm.property.Set+maxmem` permission (denied to untrusted qubes under defaults). `supported-feature.memory-hotplug` from a TemplateVM/StandaloneVM with VM-provided kernel (`qubesvm.py:2496-2501`) cannot exceed dom0's `self.maxmem`.
    - *Functional note (dom0-only):* `on_property_set_maxmem` (`:3345`) returns early on `newvalue == 0` without clearing XenStore `memory/hotplug-max`.
  - `get_notes` / `set_notes` (`:3229-3255`): gated by `admin.vm.notes.Get` / `admin.vm.notes.Set` (`qubes/api/admin.py:2729,2743`, denied to untrusted qubes under defaults).
  - `_clean_volume_config` (`:3432-3442`), `_patch_pool_config` (`:3445-3466`), `_patch_volume_config` (`:3469-3486`): gated by `admin.vm.CreateInPool` (`qubes/api/admin.py:1653-1738`) which validates pool existence via `app.get_pool()`, restricts volume keys to `{"root", "private", "volatile", "kernel"}`, and enforces mutual exclusion of `pool` and `pools`.
    - *Functional/hardening note (dom0-only, non-default):* `_clean_volume_config` (`:3433-3442`) omits `"ephemeral"` and `"revisions_to_keep"` from `common_attributes`, so creating or cloning a VM with explicit `pool`/`pools` drops a manually set non-default `volatile.ephemeral=True` (`DispVM` with `ephemeral-storage` restores `ephemeral=True` at start in `dispvm.py:520,537`). Not guest-triggerable under defaults.
  - `create_qdb_entries` (`:3316-3322`): `anon-timezone` can only be turned ON (never off) by a TemplateVM/StandaloneVM via `qubes.FeaturesRequest` (`qubes/ext/core_features.py:208-212`).
- **Findings:** Clean for cross-boundary security; dom0-only functional notes recorded above.

## g. Network & firewall
- **Scope checked:**
  - `create_qdb_entries` (`:3300-3314`) and `update_qdb_netvm_entries` (`:3357-3390`), plus caller `NetVMMixin.on_property_set_netvm` (`qubes/vm/mix/net.py:630-653`) and guest consumers `qubes-core-agent-linux/network/setup-ip:220-268` and `qubes-iptables:29-55`.
  - No firewall/nftables rules are generated directly in this chunk; all network QubesDB values (`mac`, `visible_ip`, `visible_netmask`, `visible_gateway`, `dns`, `visible_ip6`, `visible_gateway6`, `gateway`, `gateway6`, `netmask`) are dom0-authoritative and written only to the VM's own `untrusted_qdb`.
  - *Functional/reliability note (dom0-triggered, non-default):* `update_qdb_netvm_entries` (`:3372-3377`) writes `/qubes-ip6` and `/qubes-gateway6` when `visible_ip6`/`visible_gateway6` are truthy, but lacks `else: self.untrusted_qdb.rm(...)` branches. Switching a running qube from an IPv6-enabled NetVM to an IPv4-only NetVM leaves stale `/qubes-ip6` and `/qubes-gateway6` entries in the qube's QubesDB (and `qubes/vm/mix/net.py:639-640` returns before calling `update_qdb_netvm_entries()` when `netvm` is set to `None`, bypassing lines `3378-3390`). Under Qubes OS defaults, `ipv6` is disabled, NetVM switching is dom0-only, and IPv4-only NetVMs (`sys-whonix`, default `sys-firewall`) drop IPv6 forwarding anyway, so this is not an attacker-triggerable cross-boundary leak.
- **Findings:** Clean for cross-boundary security; non-default dom0 functional bug noted above.

## h. Error paths & resource exhaustion
- **Scope checked:**
  - `set_power_state` (`:3036-3055`): catches `VIR_ERR_NO_DOMAIN` and sets `_power_state = "NA"`, re-raising unexpected errors.
  - `get_notes` / `set_notes` (`:3229-3255`): `admin.py:2744` caps notes payload at 256,000 bytes; file handles use `with open(...)` context managers (no FD leaks).
  - `get_mem` / `get_cputime` (`:3125-3157`): delegate to cached `get_vm_stats()` (`qubes/app.py:507-509`). Previously documented non-security regressions from `QubesOS/qubes-core-admin#859` (`ref/tracker/docs/audits/upstream-delta-2026-12-22.md` R1/R3/R4: `KeyError` if cache contains `{'name': None}`, brief `0` memory on newly started VM, ms vs ns unit change).
  - `create_xs_entries` (`:3261-3276`), `create_qdb_entries` (`:3278-3327`), `_update_libvirt_domain` (`:3393-3410`): all invoked within `QubesVM.start()` (`qubesvm.py:1633-1738`) which rolls back storage/power state/kills the domain on exception.
  - `delay` (`:3416-3429`): only called with fixed `delay=2` and `[cleanup()]` from `dispvm.py:1086` and `dvmtemplate.py:786`; no untrusted delay or unbounded task creation.
- **Findings:** Clean.

## i. Historical QSB & duplicate check
- **Scope checked:** Searched `/srv/lanes/qubeswave/history.tsv` (159 `qubes-core-admin` rows) and `/srv/lanes/qubeswave/ref/tracker/` against all 25 functions and symbols in `qubesvm.py:2845-3486`.
  - **QSB-038** (qube name handling / policy bypass): `is_qrexec_running` (`:3095-3105`) relies on `validate_name` (`qubes/vm/__init__.py:44-98`), which enforces `[a-zA-Z][a-zA-Z0-9_.-]*`, max 31 chars, and forbids `-dm` suffix; fix intact.
  - **QSB-066** (XML injection through libvirt domain configuration): `_update_libvirt_domain` (`:3393-3410`) uses `create_config_file()` with Jinja2 `autoescape=True` (`qubes/app.py:1394`) and strict `FeaturesRequest` ASCII allowlist (`qubes/api/misc.py:69-75`); fix intact with no sibling bypass found in `kernelopts_common` (`:3180-3218`) or `xen.xml`.
  - **Prior audit / PR overlaps:**
    - `QubesOS/qubes-core-admin#859` / `upstream-delta-2026-12-22.md` (R1/R3/R4): covers `get_mem` (`:3131-3136`) and `get_cputime` (`:3146-3157`) functional regressions.
    - `QubesOS/qubes-core-admin#1018` / `#1019` / `#1042` / `#1044` / `#1006`: cover `set_power_state` docstring, empty `notes.Set`, netvm-change firewall rules, and `qmemman` hotplug-max latency.
    - `phase1/core-admin.md` M1 / `06-LOW-DOS-qmemman-freeze`: covers guest `memory/meminfo` overflow in `qubes/qmemman/algo.py` (outside this chunk).
  - **r43 vs r44 delta check:** Compared `r43/qubes-core-admin/qubes/vm/qubesvm.py:2362-2997` against `r44:2839-3486`. Material changes in `r44` are power-state caching (`set_power_state`, `is_running`, `is_paused`), `get_vm_stats()` migration (`get_mem`, `get_mem_static_max`, `get_cputime`), cached `start_time`, extracted `create_xs_entries` (adding `swapinfo`), `on_property_pre_set_maxmem`/`on_property_set_maxmem`, `get_active_template(self)` in `create_qdb_entries`, and removal of `relative_path`/`get_pref_mem`. None introduce a cross-boundary security vulnerability in this chunk.
- **Findings:** No regressions of prior QSB fixes and no unaddressed cross-boundary security siblings in chunk `Q44-G-0138`.
