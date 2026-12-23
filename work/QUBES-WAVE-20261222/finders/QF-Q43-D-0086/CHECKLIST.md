# Bug-Class Sweep Checklist: Q43-D-0086

- **Chunk:** `Q43-D-0086` (`r43`, class `R43D`)
- **File:** `qubes-core-admin/qubes/vm/templatevm.py:1-188` (8 functions)
- **r44 comparison:** `qubes-core-admin/qubes/vm/templatevm.py` in `r43` and `r44` is code-identical; the only diff is line 180 in `on_property_set_child`'s docstring (`_default_with_template()` in `r43` vs `default_with_template()` in `r44`).

## a. C memory & integer safety
- **Checked:** `qubes-core-admin/qubes/vm/templatevm.py:1-188` (entire chunk).
- **Finding:** Clean / not applicable. Pure Python 3 module with no C code, `ctypes`, `struct`, native buffers, or integer arithmetic. Volume sizes in `TemplateVM.__init__` (`templatevm.py:73-108`) come from static `qubes.config.defaults` (`qubes/config.py:79-80`).

## b. Shared memory & double-fetch
- **Checked:** `templatevm.py:32-35` (`_default_appvm_default_bootmode`), `templatevm.py:43-50` (`appvms`), `templatevm.py:111-188` (all event handlers), and entry point `qubes/api/misc.py:52-68` (`qubes.FeaturesRequest`).
- **Finding:** Clean. No shared memory, Xen grants, or direct QubesDB reads occur in `templatevm.py`. `_default_appvm_default_bootmode` (`templatevm.py:32-35`) reads only dom0's in-memory `self.features["boot-mode.appvm-default"]` dict after `qubes/api/misc.py:52-63` has copied and validated QubesDB entries into a local Python dict. `TemplateVM.appvms` (`templatevm.py:43-50`) iterates `self.app.domains` (`VMCollection.vms()` at `qubes/app.py:495-503`), which builds a sorted list snapshot (`iter(sorted(self._dict.values()))`) and is not susceptible to live dict-mutation races.

## c. Path, filename & filesystem safety
- **Checked:** `templatevm.py:40` (`dir_path_prefix`), `templatevm.py:73-108` (`volume_config`), and callers `qubes/storage/file.py:190-210` and `qubes/vm/qubesvm.py:1098-1102`.
- **Finding:** Clean. `dir_path_prefix` uses constant `qubes.config.system_path["qubes_templates_dir"]` (`"vm-templates"`, `qubes/config.py:59`). `volume_config` keys (`root`, `private`, `volatile`, `kernel`) and parameters are hardcoded constants. No filesystem operations, path joins, or temp files are performed in `templatevm.py`.

## d. Protocol framing & escaping
- **Checked:** `templatevm.py:32-35` (`_default_appvm_default_bootmode`), `templatevm.py:52-58` (`appvm_default_bootmode`), `templatevm.py:125-188` (event handlers), plus `qubes/api/misc.py:52-63`, `qubes/api/admin.py:240-245,309-319,1170-1185`, `qubes/api/__init__.py:445-460` (`send_event`), `qubes/__init__.py:396-425` (`property.sanitize`), `qubes/app.py:1028-1036` (Jinja2 `autoescape=True`), and `templates/libvirt/xen.xml:65-71`.
- **Finding:** Clean for `templatevm.py` under Qubes OS defaults.
  - Guest-originated `boot-mode.appvm-default` via `qubes.FeaturesRequest` (`qubes/api/misc.py:61-63`) is strict ASCII limited to `[A-Za-z0-9\-.,_= ]` and must match a registered `boot-mode.kernelopts.<mode>` or `"default"` (`qubes/ext/core_features.py:187-196`), re-checked in `_default_bootmode` (`qubes/vm/qubesvm.py:239-248`).
  - Libvirt XML rendering (`templates/libvirt/xen.xml:65-71`) runs under Jinja2 `autoescape=True` (`qubes/app.py:1036`), preventing XML injection (QSB-066).
  - Event handlers (`templatevm.py:125-188`) emit only hardcoded event/property names (`"appvm_default_bootmode"`, `"bootmode"`, or the 9 allowlisted property names) without forwarding `value`/`newvalue`/`oldvalue`, so no framing/NUL injection occurs in `send_event` (`qubes/api/__init__.py:445-460`).
  - Note (known, outside this chunk): `appvm_default_bootmode` (`templatevm.py:52-58`) has `type=str` and no custom `setter`, so `admin.vm.property.Set` relies on `qubes.property.sanitize()` (`qubes/__init__.py:419`), which accepts `string.printable` including `\x0b`/`\x0c` (rejected by `lxml.etree` on `app.save()`). Under defaults, `admin.vm.property.Set` on a `TemplateVM` is dom0-only except `@tag:backup-restore-mgmt` during opt-in paranoid restore (`85-admin-backup-restore.policy:17`). This root cause in `qubes/__init__.py:419` is already documented in `history.tsv` (`ADV:11-LOW-dom0-qubesd-startup-and-save-failures`).

## e. Command & option injection (Shell/C/Python)
- **Checked:** `templatevm.py:1-188` and downstream consumers of `_default_appvm_default_bootmode` / `bootmode` in `qubes/vm/qubesvm.py:1881,1950,2178,2347-2359,2790`.
- **Finding:** Clean. `templatevm.py` contains no `subprocess`, `os.system`, `eval`, `exec`, or shell command construction. `_default_appvm_default_bootmode` supplies only a feature-name suffix looked up in `vm.features` (`boot-mode.kernelopts.<mode>` / `boot-mode.default-user.<mode>`). `start_qrexec_daemon` (`qubesvm.py:2169-2179`) passes `--` before domain arguments, and prior tracker review (`h05a-admin-fw-api-result.json`) already verified no dom0 command/option injection via `boot-mode.default-user.<mode>`.

## f. Policy, authorization & state machine
- **Checked:** `templatevm.py:52-188`, `qubes-rpc-policy/85-admin-backup-restore.policy:5-17`, `90-default.policy:25,78`, `91-admin-default-deny.policy:8-12`, `qubes/api/admin.py:309-355,1170-1315`, `qubes/ext/core_features.py:31-37,187-196`, `qubes/vm/qubesvm.py:222-271,1385-1386,1639-1657`, `qubes/vm/appvm.py:141-148`, `qubes/vm/mix/dvmtemplate.py:171-179,685-756`, and `qubes/vm/dispvm.py:32-60,365-395,456-481`.
- **Finding:** Clean for cross-boundary security defects; four dom0-only / non-security functional gaps noted:
  - `TemplateVM.__init__` (`templatevm.py:72`) asserts `"template" not in kwargs`, and `admin.vm.Create.TemplateVM` (`qubes/api/admin.py:1244-1252`) already checks `hasattr(vm_class, "template")` and raises `QubesValueError`, so an API caller cannot hit the `assert`.
  - `TemplateVM.on_template_domain_shutdown` (`templatevm.py:111-123`) runs after `domain-stopped` awaits `storage.stop()` (`qubesvm.py:1639-1640`, `1385-1386`), ensuring TemplateVM's root volume is committed before `qube.refresh_outdated_preload()` checks `vol.is_outdated()`.
  - Guest-triggered `boot-mode.appvm-default` via `qubes.FeaturesRequest` (`core_features.py:35,187-196`) is accepted only from the TemplateVM itself (which already supplies the root filesystem of all AppVMs based on it) and cannot target another TemplateVM or unrelated AppVMs.
  - Non-security functional/state observations (no untrusted cross-boundary trigger):
    1. `on_feature_bootmode_appvm_set` (`templatevm.py:133-139`) fires `property-reset:bootmode` twice on every default-bootmode child AppVM: once via line 133 (`property-reset:appvm_default_bootmode` -> `on_property_bootmode_appvm_reset` at lines 155-162) and a second time via lines 137-139.
    2. `domain-feature-delete:boot-mode.appvm-default` has no handler, so dom0 deleting that feature does not emit `property-reset:appvm_default_bootmode` or child `property-reset:bootmode` notifications (`core_features.py` never deletes `boot-mode.appvm-default`, so guests cannot trigger this path).
    3. `on_property_set_child` (`templatevm.py:164-188`) listens only to `property-set:*` for 9 properties and omits `property-reset:*` for those 9 properties as well as `virt_mode` (`_default_virt_mode` in `qubesvm.py:252-258`).
    4. `TemplateVM` property/bootmode reset notifications propagate only to direct `self.appvms`, not `DispVM` grandchildren; in addition, `DispVM.is_preload_outdated()` (`dispvm.py:471-477`, outside this chunk) compares live inherited `getattr(self, k)` against `getattr(appvm, k)`, which both reflect dynamic TemplateVM changes equally on dom0 property edits.

## g. Network & firewall
- **Checked:** `templatevm.py:60-69` (`TemplateVM.netvm`) and `qubes/vm/mix/net.py:67-82,151-160` (`_setter_netvm`, `NetVMMixin.netvm`).
- **Finding:** Clean. `TemplateVM.netvm` explicitly overrides `default=None` (`allow_none=True`), keeping TemplateVMs offline by default so updates traverse `qubes.UpdatesProxy` (`90-default.policy:78`), and reuses `QubesVM.netvm._setter` (`_setter_netvm`) to enforce `provides_network` and reject NetVM loops. No firewall or routing rules are defined in this chunk.

## h. Error paths & resource exhaustion
- **Checked:** `templatevm.py:43-50,111-188`, `qubes/app.py:495-503`, `qubes/api/misc.py:64-68`, `qubes/vm/mix/dvmtemplate.py:171-179,685-720`, and `qubes/vm/dispvm.py:456-481`.
- **Finding:** Clean for cross-boundary DoS leads in `templatevm.py`.
  - `on_template_domain_shutdown` (`templatevm.py:111-123`) can be triggered by a compromised TemplateVM shutting itself down at most once per dom0-initiated start (a halted TemplateVM cannot restart itself). If an unexpected error occurred in one `qube.refresh_outdated_preload()`, remaining `appvms` in the loop would be skipped, but `request_preload()` (`dvmtemplate.py:722-756`) still validates `is_preload_outdated()` at allocation time.
  - A compromised TemplateVM alternating `boot-mode.appvm-default` via `qubes.FeaturesRequest` causes `on_feature_bootmode_appvm_set` (`templatevm.py:125-139`) to emit 2x synchronous in-memory `property-reset:bootmode` events per default-bootmode child AppVM; on `dvmtemplate` children, `refresh_outdated_preload(delay=30)` inspects `is_preload_outdated()`, which returns `{}` (both `dispvm.bootmode` and `appvm.bootmode` evaluate identically and the running TemplateVM has not committed its root volume), so no preloaded DispVMs are destroyed or respawned. The dominant per-call cost is `self.app.save()` in `qubes/api/misc.py:68` (outside this chunk; `qubes.FeaturesRequest` spam is already tracked in `qubes-core-admin#1022` and `#1023`).

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`, plus `qubesidx.py` semantic queries and similarity searches on `templatevm.py` functions.
- **Finding:** Clean — no incomplete QSB fixes or unpatched sibling variants found in `templatevm.py`.
  - `QSB-050` (TemplateVM reinstall not resetting private volume): fixed in `qubes-core-admin-client`; `TemplateVM.volume_config["private"]` (`templatevm.py:82-94`) is intentionally persistent (`save_on_stop=True`).
  - `QSB-066` (libvirt XML injection): mitigated by Jinja2 `autoescape=True` (`qubes/app.py:1036`) and `misc.py:61` `safe_set`; `bootmode_kernelopts` in `xen.xml:65-71` is escaped.
  - `QSB-047` (default DispVM networking): orthogonal; `TemplateVM.netvm` defaults to `None`.
  - Prior tracker items touching related code outside `templatevm.py`: `ADV:01-MEDIUM` / `ADV:49-MEDIUM` / `qubes-core-admin#1015` / `qubes-issues#11372` (preloaded DispVM stale firewall/tags in `dvmtemplate.py`/`dispvm.py`), `ADV:02-MEDIUM` (paranoid backup restore leftover tag), `ADV:11-LOW` (`property.sanitize` `\x0b`/`\x0c` in `qubes/__init__.py:419`), `qubes-core-admin#1022` and `#1023` (`admin.Events` / `qubes.FeaturesRequest` limits), and `h05a-admin-fw-api-result.json` (audited `templatevm.py` and rejected `boot-mode.default-user.<mode>` as no dom0 impact).
