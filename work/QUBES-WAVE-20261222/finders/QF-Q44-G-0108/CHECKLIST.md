# Bug-Class Sweep Checklist — Q44-G-0108

Chunk: `Q44-G-0108` (`r44`, class `G`, 578 lines, 35 functions)
Files:
- `qubes-core-admin/qubes/ext/__init__.py:1-102`
- `qubes-core-admin/qubes/ext/admin.py:1-265`
- `qubes-core-admin/qubes/ext/audio.py:1-171`
- `qubes-core-admin/qubes/ext/backup_restore.py:1-40`

## a. C memory & integer safety
- Checked all 4 files (`ext/__init__.py:1-102`, `ext/admin.py:1-265`, `ext/audio.py:1-171`, `ext/backup_restore.py:1-40`).
- Result: Clean / not applicable. Pure Python 3 modules with no C code, no `ctypes` / `cffi`, no native buffer/length arithmetic, and no raw socket/vchan I/O.

## b. Shared memory & double-fetch
- Checked all QubesDB and XenStore touches:
  - `qubes/ext/audio.py:44-54` (`AUDIO.set_qubesdb_audiovm`), `qubes/ext/audio.py:160-171` (`AUDIO.on_domain_start`): dom0 writes `/qubes-audio-domain-xid` (derived from trusted dom0 integer `audiovm.xid` / `vm.xid`) into `vm.untrusted_qdb` and never reads guest-writable QubesDB keys.
  - `qubes/ext/admin.py:200-217` (`AdminExtension.policy_allows`): calls `SystemInfoCache.get_system_info(source.app)` and `self.policy_cache.get_policy()`. Found a state-ordering / stale-lookup issue in `admin_events.filter_events` (`ext/admin.py:160-173`) on `domain-delete` after `qubes/app.py:844` removes the deleted VM from `app.domains` (see section f and `LEAD Q44-G-0108-03`).
- Result: No shared-memory double-fetch; one post-delete `SystemInfoCache` policy-evaluation mismatch tracked under section f.

## c. Path, filename & filesystem safety
- Checked all filesystem/metadata interactions:
  - `qubes/ext/__init__.py:67-71` (`get_extensions`) and `qubes/ext/admin.py:238-239` (`on_device_attach` decorator): read root-owned dom0 `importlib.metadata.entry_points` (`qubes.ext`, `qubes.devices`).
  - `qubes/ext/admin.py:64-65` (`AdminExtension.__init__`) and `ext/admin.py:223-225` (`on_qubes_close`): manage `qrexec.policy.utils.PolicyCache` over dom0 `/etc/qubes/policy.d`.
  - No file opens, path joins, temp files, or untrusted filenames in this chunk.
- Result: Clean.

## d. Protocol framing & escaping
- Checked Admin API argument and event-name formatting:
  - `qubes/ext/admin.py:143`: `admin_vm_list.filter_vms` constructs `"+" + arg`; `arg` is already validated against `[A-Za-z0-9-+_.]` in `qubes/api/__init__.py:210-218` and empty for `admin.vm.List`.
  - `qubes/ext/admin.py:172`: `admin_events.filter_events` constructs `"+" + event.replace(":", "_")`; all static event names in `qubes-core-admin` use `[a-zA-Z0-9-_:]`, and dynamic feature/tag suffixes (`domain-feature-set:<feat>`, `domain-tag-add:<tag>`) are validated at `qubes/api/admin.py:109` (`[a-zA-Z0-9_.+-]+`) and `qubes/vm/__init__.py:211` (`[a-zA-Z0-9_-]+`).
  - `qubes/ext/audio.py:104-110`: `set_stubdom_audiovm_domid` formats `f"qubes.SetAudioVM+{audiovm_xid}"` where `audiovm_xid` is either integer `audiovm.xid` from libvirt/Xen or `-1`.
- Result: Clean.

## e. Command & option injection (Shell/C/Python)
- Checked subprocess and qrexec execution paths:
  - `qubes/ext/audio.py:109-115`: `qube.run_service_for_stdio(f"qubes.SetAudioVM+{audiovm_xid}", user="root", stubdom=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)`. Verified stubdom handler `qubes-vmm-xen-stubdom-linux/rootfs/qubes.SetAudioVM:1-19`: `domid` comes strictly from dom0 integer `audiovm.xid` (or `-1`), never guest-controlled; `pactl` runs inside the stubdom with integer `domid` only when `[ "$domid" -ge 0 ]`.
  - No `shell=True`, `eval`, `exec`, `os.system`, or `subprocess.Popen` calls in any of the 4 files.
- Result: Clean.

## f. Policy, authorization & state machine
- Checked every authorization handler, protected-tag/feature/property boundary, event filter, and tag-lifecycle state machine across all 4 files:
  1. `qubes/ext/admin.py:30-35,81-93` (`PROHIBITED_FEATURES`, `AdminExtension.on_feature_set_or_remove`): Blocks only `deferred-netvm-original` and `preload-dispvm*`. Does NOT block non-AdminVM callers with `admin.vm.feature.Set` (such as the paranoid backup-restore DispVM under `85-admin-backup-restore.policy:18` or a limited GUI/mgmt domain) from setting `tag-created-vm-with` (consumed by `ext/admin.py:232`) or `set-created-guivm` (consumed by `ext/gui.py:217`). -> **LEAD Q44-G-0108-01**.
  2. `qubes/ext/admin.py:53,109-123` (`PROTECTED_TAG_PREFIXES`, `AdminExtension.on_tag_set_or_remove`): Blocks only `created-by-`, `guivm-`, `audiovm-`, `relayvm-` for non-AdminVM callers. Does NOT protect `backup-restore-` (`backup-restore-mgmt`, `backup-restore-storage`, `backup-restore-in-progress`) or `disp-created-by-` (`qubes/api/admin.py:1783`). Under `85-admin-backup-restore.policy:21`, a crafted backup restored in `--paranoid-mode` can tag a restored qube `backup-restore-mgmt` (persisting after restore) or remove `backup-restore-in-progress` if `admin.vm.tag.Remove` is granted, and a limited GUI/mgmt qube with local `admin.vm.tag.Set` can self-tag `backup-restore-mgmt` to gain global `admin.vm.List`/`admin.vm.Create.*` and control over future paranoid restores. -> **LEAD Q44-G-0108-02**.
  3. `qubes/ext/admin.py:160-173` (`AdminExtension.admin_events.filter_events`): On `domain-delete` (`qubes/app.py:844-845`), `del self._dict[vm.qid]` runs before `fire_event("domain-delete", vm=vm)`, and `SystemInfoCache.on_domain_delete` invalidates the cache (`api/internal.py:80-84`). When `filter_events` calls `policy_allows(vm, "admin.Events", "+domain-delete", deleted_vm.name)`, `IntendedTarget.verify()` (`qrexec/policy/parser.py:453-460`) does not find the deleted VM in `system_info["domains"]` and silently rewrites `request.target` to `@default`. A policy rule of the form `admin.Events * src denied-vm deny` followed by `admin.Events * src @anyvm allow target=dom0` is bypassed because `denied-vm` does not match `@default` while `@anyvm` (`not is_dom0("@default")`) matches `@default` and `target=dom0` overrides `@default` in `Allow.evaluate()` (`parser.py:1218-1221`). Conversely, allowlist rules (`@tag:guivm-sys-gui`) fail to match `@default` and drop legitimate `domain-delete` events. -> **LEAD Q44-G-0108-03**.
  4. `qubes/ext/admin.py:227-234` (`AdminExtension.on_tag_add`): Iterates whitespace-separated tokens from `created_by.features.get("tag-created-vm-with", "")` and calls `vm.tags.add(tag_with_single)` directly, completely bypassing `on_tag_set_or_remove` and `PROTECTED_TAG_PREFIXES` (and raising unhandled `KeyError`/`ValueError` if the creator domain was deleted or a token contains disallowed tag characters). -> **LEAD Q44-G-0108-04**.
  5. `qubes/ext/audio.py:87-93` (`AUDIO.on_domain_init_load`): Does not handle `clone-properties`, skips cleanup when `vm.audiovm` is `None` (`audio.py:89`), and skips cleanup when an extra stale `audiovm-*` tag coexists with the current `audiovm-*` tag (`audio.py:90`). New `DispVM`s (`qubes/vm/dispvm.py:420-451`) run `domain-init` (stamping the global default `audiovm-*` tag) before `clone_properties(template)` and `self.tags.update(template.tags)`, leaving disposables whose template has `audiovm=None` or a non-default `audiovm` carrying stale `audiovm-<default>` tags even across `qubesd` restarts. -> **LEAD Q44-G-0108-05**.
  6. `qubes/ext/audio.py:147-158` (`AUDIO.on_property_set_default_audiovm`): Registers only `"property-set:default_audiovm"`, omitting `"property-reset:default_audiovm"` (unlike `Qubes.on_property_set_default_netvm` at `qubes/app.py:2037` and `on_property_set_default_dispvm` at `qubes/app.py:2070`). Resetting `default_audiovm` back to `dom0` via `qubes-prefs -D default_audiovm` / `admin.property.Reset+default_audiovm` fires only `property-reset:default_audiovm` (`qubes/__init__.py:311`), leaving every default-inheriting VM tagged `audiovm-sys-audio` until `qubesd` restarts, so an untrusted or decommissioned `sys-audio` keeps `@tag:audiovm-sys-audio` Admin API / qrexec access to all those VMs. -> **LEAD Q44-G-0108-06**.
  7. Also checked and cleared:
     - `qubes/ext/admin.py:67-79` and `95-107`: `on_property_set_or_reset` and `on_property_set_or_remove` are exact duplicates (non-security code redundancy).
     - `qubes/ext/admin.py:236-265` (`on_device_attach`): `mode != "manual"` skip of `devices_denied` was explicitly ruled intended behavior by marmarek in `QubesOS/qubes-issues#11323` (`RETRACTED-19`).
     - `qubes/ext/admin.py:127-146` (`admin_vm_list`): checks `admin.vm.List` with `"+" + arg` for `admin.backup.Info`; since `arg` is the backup profile name, policy matching can only be more restrictive (narrower), never wider, and `dest_vm` is always an existing domain in `self.app.domains`.
     - `qubes/ext/admin.py:177-190` (`admin_vm_stats`): R4.4 properly filters per-domain stats via `policy_allows(vm, "admin.vm.Stats", "+", dest)` (fixing the R4.3 `ADV:89` gap).
     - `qubes/ext/backup_restore.py:33-40` (`BackupRestoreExtension.on_domain_pre_start`): reliably blocks starting any domain (including preloaded disposables) carrying `backup-restore-in-progress`.
     - `qubes/ext/__init__.py:74-102` (`handler`): defaults `ha_vm = qubes.vm.LocalVM`, which excludes `RemoteVM` (`RemoteVM` subclasses `BaseVM`); verified `qrexec/policy/parser.py:807-819` does not emit `policy_source` when `is_dom0(target)`, so a `RemoteVM` cannot become `self.src` on dom0 Admin API calls (`admin-permission:*` handlers always run on a `LocalVM`).

## g. Network & firewall
- Checked all 4 files for networking, `vif+`, nftables, routing, or DNS rules.
- Result: Clean / not applicable. No network or firewall code in this chunk.

## h. Error paths & resource exhaustion
- Checked exception handling, async tasks, and cleanup across all 4 files:
  - `qubes/ext/admin.py:227-234` (`on_tag_add`): unguarded `vm.app.domains[...]` raises `KeyError` if a `created-by-<deleted>` tag is added (known bug `QubesOS/qubes-core-admin#1025`), and unguarded `vm.tags.add(...)` raises `ValueError` on invalid characters inside `tag-created-vm-with` during `admin.vm.Create*` after `add_new_vm` has already registered the VM (note: `api/admin.py:1734` runs outside the `try/except` cleanup at lines 1736-1741, leaving an uncreated half-initialized VM in `app.domains`). Mentioned in `LEAD Q44-G-0108-04`.
  - `qubes/ext/audio.py:80-85` (`on_domain_pre_shutdown`): passes `self` (the `AUDIO` extension instance) instead of `vm` as the first argument to `QubesVMInUseError(self, ...)`; functional bug only (no security impact).
  - `qubes/ext/audio.py:116-118` (`set_stubdom_audiovm_domid`): catches `subprocess.CalledProcessError` cleanly; if `qube.run_service_for_stdio` raises another `QubesException` inside the detached `asyncio.ensure_future` task, it logs an unhandled future exception without crashing `qubesd`.
  - `qubes/ext/admin.py:219-225` (`on_qubes_close`): cleans up `policy_cache` inotify watcher cleanly on app close.
  - `qubes/ext/admin.py:196-217` (`policy_allows`): guards `hasattr(source, "app")` during teardown and catches `parser.AccessDenied`.
- Result: No untrusted-qube resource-exhaustion or lock/FD leak defects found in this chunk; error-path nuance in `on_tag_add` recorded in `LEAD Q44-G-0108-04`.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`docs/submissions.md`, `advisories/`).
- Relevant historical entries and prior submissions checked:
  - `QubesOS/qubes-issues#11358` + `QubesOS/qubes-core-admin#1032` (`ADV:02`): already reported protecting `backup-restore-*` in `ext/admin.py:PROTECTED_TAG_PREFIXES` (still unmerged in both `r43` and `r44`; `disp-created-by-` gap is new).
  - `QubesOS/qubes-issues#11317` + `QubesOS/qubes-core-admin#1010` (closed) + `RETRACTED-03` + `ADV:02`: already reported `tag-created-vm-with` bypassing `PROTECTED_TAG_PREFIXES` in `ext/admin.py:on_tag_add` (closed unmerged; `PROHIBITED_FEATURES` restriction on `tag-created-vm-with`/`set-created-guivm` in `on_feature_set_or_remove` is not fixed and `set-created-guivm` privilege escalation was not reported).
  - `QubesOS/qubes-core-admin#1025`: already reported `KeyError` on deleted `created-by-*` creator in `on_tag_add` and `ext/gui.py:set_guivm_on_created_by`.
  - `QubesOS/qubes-issues#11371` + `QubesOS/qubes-core-admin#1014` (`ADV:49`): already reported stale `audiovm-*`/`guivm-*` tags on newly cloned disposables due to missing `clone-properties` handler (still unmerged in both `r43` and `r44`; `on_domain_init_load` persistence bug when `audiovm=None` or multiple `audiovm-*` tags exist is closely related).
  - `QubesOS/qubes-issues#11323` (`RETRACTED-19`): `devices_denied` manual-only check in `on_device_attach` was closed as intended behavior (not reported as a lead).
  - `ADV:89`: `admin.vm.Stats` missing filter on R4.3 was already fixed on `r44` (`ext/admin.py:177-190`).
  - **New (not in `history.tsv` or `ref/tracker/`):**
    - `LEAD Q44-G-0108-03`: `filter_events` `domain-delete` -> `@default` policy bypass / allowlist drop.
    - `LEAD Q44-G-0108-06`: `on_property_set_default_audiovm` (and sibling `ext/gui.py:on_property_set_default_guivm`) missing `property-reset:default_audiovm` / `property-reset:default_guivm` handler leaving stale `audiovm-sys-audio` / `guivm-sys-gui` policy tags.
    - `LEAD Q44-G-0108-01` (`set-created-guivm` feature privilege escalation via `on_feature_set_or_remove`) and the `disp-created-by-` aspect of `LEAD Q44-G-0108-02`.
