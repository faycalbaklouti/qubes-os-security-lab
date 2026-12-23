# Findings - Chunk Q44-G-0131

## LEAD Q44-G-0131-01 | qubes-core-admin/qubes/vm/appvm.py:124 | Missing clone=False on AppVM.active_template lets a guest @dispvm call permanently wedge qubesd across restarts

- **Trust boundary & call chain**:
  - `guest -> dom0` (persistent denial of service against dom0 `qubesd`, conditional on dom0 initiating a deferred template change on a running disposable template).
  - Precondition path (dom0): `admin.vm.property.Set +template` (`qubes/api/admin.py:379`) -> `AppVM.on_property_set_template` (`qubes/vm/appvm.py:204-209`) -> `template_changed` (`qubes/vm/appvm.py:70-72`) sets `dvm_tpl.active_template = oldvalue` (a `TemplateVM`).
  - Guest trigger path: untrusted AppVM calls any default-allowed `@dispvm` qrexec service (`qubes.OpenURL`, `qubes.OpenInVM`, `qubes.StartApp`, `qubes.GetImageRGBA`, `qubes.VMShell`, `qubes.VMExec`, `qubes.VMExecGUI` in `qubes-rpc-policy/90-default.policy`) -> `qrexec-policy-exec` (`qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:311`) -> `admin.vm.CreateDisposable` (`qubes/api/admin.py:1780`) -> `DispVM.from_appvm` (`qubes/vm/dispvm.py:985-996`) -> `DispVM.gen_disposable` (`qubes/vm/dispvm.py:1034-1042`, either directly or via `use_preload` -> `domain-preload-dispvm-used` refill) -> `Qubes.add_new_vm` (`qubes/app.py:1761`) -> `DispVM.__init__` (`qubes/vm/dispvm.py:424-441`) -> `PropertyHolder.clone_properties` (`qubes/__init__.py:764-789`).
- **Attacker control, vulnerable code, and failure mode**:
  - Once a disposable template (`AppVM` with `template_for_dispvms=True`) is running with a deferred template change, any untrusted guest whose `default_dispvm` points to that disposable template controls when to invoke `@dispvm` services under Qubes OS defaults.
  - Vulnerable code in `qubes-core-admin/qubes/vm/appvm.py:70-72` and `124-130`:
    ```python
        if not vm.is_halted():
            if vm.property_is_default("active_template"):
                vm.active_template = oldvalue
    ```
    ```python
        active_template = qubes.VMProperty(
            "active_template",
            load_stage=4,
            vmclass=qubes.vm.templatevm.TemplateVM,
            default=(lambda self: self.template),
            doc="Template in use.",
        )
    ```
  - `qubes.property.__init__` (`qubes/__init__.py:177`) defaults `clone=True`. Because `AppVM.active_template` omits `clone=False` (and `DispVM.__init__` at `dispvm.py:429` excludes only `"template"`), `DispVM.__init__` passes `"active_template"` to `clone_properties()`, which sets `self._property_init(prop, getattr(src, prop._attr_name))` (`qubes/__init__.py:785`), bypassing `DispVM._setter_template` (`dispvm.py:86-94`). The new `DispVM` receives a `TemplateVM` in `_qubesprop_active_template`.
  - `DispVM.gen_disposable` (`dispvm.py:1040`) persists this invalid `<property name="active_template">...</property>` entry into `/var/lib/qubes/qubes.xml`. `DispVM.start()` (`dispvm.py:1199`) then fails with `AttributeError: 'TemplateVM' object has no attribute 'template_for_dispvms'`, and its error cleanup `_delete_domain()` -> `_preload_cleanup()` (`dispvm.py:1145`) also fails with `AttributeError: 'TemplateVM' object has no attribute 'get_feat_preload'` before `del self.app.domains[self]`, leaving the corrupted disposable in `qubes.xml`. On the next `qubesd` restart or reboot, `Qubes.load()` invokes `DispVM._setter_template` and fails permanently with `QubesPropertyValueError: template for disposable must have template_for_dispvms=True` until manual XML repair in dom0.
- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Precondition: dom0 (or an authorized management qube) changes the `template` property of a running disposable template (`template_for_dispvms=True`) in Qubes OS 4.4, and an untrusted guest triggers `@dispvm` creation (or consumes a preloaded disposable to trigger refill) before the disposable template shuts down.
  - No unverified assumptions: the mechanism is directly established by source inspection and corroborated by prior R4.4 lab records. Note that the prior audit classified this as `bug:mid` rather than security because dom0 must initiate the template switch first.
- **Decisive observation for verification**:
  - Start a disposable template `dvm-tpl`, change its `template` property while running so `dvm-tpl.active_template` is non-default, then request a disposable from an unprivileged guest via `qubes.OpenURL` / `admin.vm.CreateDisposable`. Observe that the disposable fails to start, remains persisted in `qubes.xml` with `<property name="active_template"><old-TemplateVM></property>`, and restarting `qubesd` fails with `QubesPropertyValueError: template for disposable must have template_for_dispvms=True`. After adding `clone=False` to `AppVM.active_template` (and `DispVM.active_template`), the new disposable does not inherit `active_template` and starts cleanly.
- **Duplicate check**:
  - Already documented in tracker as Finding 2 of `AUDIT:exp-u36-2026-12-14` (`/srv/lanes/qubeswave/ref/tracker/docs/audits/exp-u36-2026-12-14.md` and `/srv/lanes/qubeswave/ref/tracker/proofs/QubesOS__qubes-core-admin__disposable-copies-active-template/README.md`). Not yet fixed in `r44` and not submitted upstream.
- **r43 tree comparison**:
  - Not present in `r43`: `r43` `qubes/vm/appvm.py` has no `active_template` property and forbids changing `template` on a running VM (`on_property_pre_set_template` raises `QubesVMNotHaltedError`).
- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/appvm.py:template_changed:61`: checked hits `DispVM.on_property_set_template` (`dispvm.py:941`), `DispVM.on_property_pre_set_template` (`dispvm.py:920`), `DVMTemplateMixin.__on_pre_property_set_template` (`dvmtemplate.py:475`), `apply_deferred_template` (`appvm.py:79`).
  - `qubesidx.py query --tree r44 "clone_properties active_template VMProperty clone False DispVM"`: checked hits `PropertyHolder.clone_properties` (`qubes/__init__.py:764`), `DispVM.on_property_pre_set_template` (`dispvm.py:920`), `template_changed` (`appvm.py:61`).
  - Variant found: `DispVM.active_template` (`qubes-core-admin/qubes/vm/dispvm.py:280-286`) also omits `clone=False` (currently no in-tree caller runs `clone_properties()` from a `DispVM` source, but it should also set `clone=False`). No other `VMProperty` in `r44` changes target `vmclass` across `AppVM -> DispVM` cloning.
- **Confidence**: `high` — exact source path verified across `appvm.py`, `dispvm.py`, `qubes/__init__.py`, and `90-default.policy`, and previously reproduced live on R4.4.

---

## LEAD Q44-G-0131-02 | qubes-core-admin/qubes/vm/appvm.py:204 | Deferred active_template is recorded in property-set:template after LocalVM extensions update running-guest policy tags

- **Trust boundary & call chain**:
  - `guest -> dom0` (qrexec policy tag mismatch on a running guest, conditional on dom0 switching a running qube's template to or from a Whonix/Kicksecure template).
  - Call chain: `admin.vm.property.Set +template` (`qubes/api/admin.py:379`) -> `qubes.property.__set__` (`qubes/__init__.py:271-279`) writes `self._qubesprop_template = newvalue`, then fires `property-set:template` (`pre_event=False`) -> `Emitter._get_ordered_mro` (`qubes/events.py:165-170`) dispatches in reversed MRO: `LocalVM` extension handlers (`@qubes.ext.handler("property-set:template")`, attached to `qubes.vm.LocalVM` by `qubes/ext/__init__.py:98`, such as `qubes-core-admin-addon-whonix` and `qubes-core-admin-addon-kicksecure`) run BEFORE `AppVM.on_property_set_template` (`qubes/vm/appvm.py:204-209`) -> `template_changed` (`qubes/vm/appvm.py:61-76`).
- **Attacker control, vulnerable code, and failure mode**:
  - A compromised running Whonix-Workstation qube (`@tag:anon-vm`) cannot initiate the template switch itself, but once dom0 switches its `template` property to a non-Whonix template while it is running, the guest can immediately invoke qrexec services that `@tag:anon-vm` denies (e.g., `qubes.GetDate` to read dom0 clock, or `qubes.OpenURL`/`qubes.OpenInVM` rules) while still executing the Whonix-Workstation OS.
  - Vulnerable code in `qubes-core-admin/qubes/vm/appvm.py:61-76` and `204-209`:
    ```python
    def template_changed(vm, oldvalue=None, newvalue=None):
        """
        React to template property change. If qube is running, defer the template
        change for a later opportunity. If the qube is halted, update the storage
        of the qube and its descendants, to follow the hierarchy of the new
        template.
        """
        if oldvalue == newvalue:
            return
        if not vm.is_halted():
            if vm.property_is_default("active_template"):
                vm.active_template = oldvalue
            elif newvalue == vm.active_template:
                del vm.active_template
            return
        template_changed_update_storage_tree(vm)
    ```
    ```python
        @qubes.events.handler("property-set:template")
        def on_property_set_template(self, event, name, newvalue, oldvalue=None):
            """Adjust root (and possibly other snap_on_start=True) volume
            on template change.
            """  # pylint: disable=unused-argument
            template_changed(self, oldvalue=oldvalue, newvalue=newvalue)
    ```
  - Because `self._qubesprop_template` is updated at `qubes/__init__.py:271` before `property-set:template` is fired and `AppVM.active_template` defaults to `lambda self: self.template` (`appvm.py:128`), any `LocalVM`-bound extension handler running before `AppVM.on_property_set_template` sees `get_active_template(vm) == newvalue` and `features.check_with_template(..., active=True)` resolved against `newvalue`. Those extensions therefore remove or add policy tags immediately instead of deferring until shutdown.
- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Precondition: dom0 switches a running qube's `template` property between a Whonix/Kicksecure template and a different template on Qubes OS 4.4.
  - Maintainer assessment note: on `QubesOS/qubes-core-admin#1041`, maintainers evaluated this as a usability/functional bug (`bug:low`) rather than a security boundary break because only dom0 can change `template` and the same policy applies once the qube restarts.
- **Decisive observation for verification**:
  - On a running `anon-whonix` qube (`@tag:anon-vm`), verify `qubes.GetDate` is refused by policy, switch `template` to a Fedora template while `anon-whonix` stays running, and observe whether `anon-vm` disappears from `vm.tags` and `qubes.GetDate` is immediately allowed before shutdown. Setting `active_template` in a `property-pre-set:template` handler keeps `anon-vm` intact until `domain-shutdown`.
- **Duplicate check**:
  - Already reported upstream as `QubesOS/qubes-issues#11418`, with open fix PR `QubesOS/qubes-core-admin#1041` (`AUDIT:exp-u36-2026-12-14` Finding 1, proof `ref/tracker/proofs/QubesOS__qubes-core-admin__deferred-template-tags/README.md`). Still unfixed in `r44`.
- **r43 tree comparison**:
  - Not present in `r43`: `r43` refuses changing `template` on a running VM (`QubesVMNotHaltedError`).
- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/appvm.py:template_changed:61` and `qubesidx.py query --tree r44 "property-set:template active_template ordering extension handler"`: checked hits `DispVM.on_property_set_template` (`dispvm.py:941`), `DVMTemplateMixin.__on_property_set_template` (`dvmtemplate.py:495`), `get_active_template` (`qubesvm.py:401`), `Features.check_with_template` (`features.py:193`), `default_with_template` (`qubesvm.py:271`).
  - Variant found: `DispVM.on_property_set_template` (`qubes-core-admin/qubes/vm/dispvm.py:941-960`) has the exact same `property-set:template` ordering issue for named disposables (`auto_cleanup=False`). Also `DVMTemplateMixin.__on_property_set_template` (`dvmtemplate.py:495-515`) runs before `AppVM.on_property_set_template` and checks `self.is_running()` instead of `not self.is_halted()`, so if `template` is changed while a disposable template is in `"Transient"` state (`is_running()==False`, `is_halted()==False`), `DVMTemplateMixin` schedules `domain-preload-dispvm-start` while `AppVM` defers the template change, triggering `LEAD Q44-G-0131-01`.
- **Confidence**: `high` — MRO dispatch order verified in `qubes/events.py:165-170`, `qubes/ext/__init__.py:98`, and `qubes/__init__.py:271-279`, and previously reproduced live on R4.4.

---

## LEAD Q44-G-0131-03 | qubes-core-admin/qubes/vm/appvm.py:58 | domain_loaded triggers template_changed_update_storage_tree on alphabetically-later disposables whose storage is still None, crashing qubesd startup and qvm-backup

- **Trust boundary & call chain**:
  - Primarily a dom0 availability / reliability defect (with cross-boundary relevance only if a running disposable template with a deferred template change halts during `qubesd` downtime/reboot, or when dom0 runs `qvm-backup` while the disposable template is running with a pending template change). No untrusted guest can initiate the template change on its own.
  - Call chain: `Qubes.load()` (`qubes/app.py:1497-1499`, iterating `self.domains` sorted alphabetically by `vm.name` via `VMCollection.vms` at `qubes/app.py:772` and `BaseVM.__lt__` at `qubes/vm/__init__.py:319`) -> `vm.fire_event("domain-load")` -> `AppVM.on_domain_loaded` (`qubes/vm/appvm.py:180-183`) -> `domain_loaded` (`qubes/vm/appvm.py:103-108`) -> `apply_deferred_template` (`qubes/vm/appvm.py:79-100`) -> `template_changed_update_storage_tree` (`qubes/vm/appvm.py:46-58`) -> `template_changed_update_storage` (`qubes/vm/appvm.py:31-43`, line 43 `vm.storage.init_volume(...)`).
  - Also triggered unconditionally during live backup via `Backup.backup_do()` (`qubes/backup.py:845`: `backup_app = qubes.Qubes(qubes_xml, offline_mode=True)`), where `offline_mode=True` forces `is_halted() == True` for every VM even while running.
- **Attacker control, vulnerable code, and failure mode**:
  - Vulnerable code in `qubes-core-admin/qubes/vm/appvm.py:31-58, 98-108`:
    ```python
    def template_changed_update_storage(vm):
        for volume_name, conf in vm.default_volume_config.items():
            if (
                conf.get("snap_on_start", False)
                and conf.get("source", None) is None
            ):
                config = conf.copy()
                vm.volume_config[volume_name] = config
                vm.storage.init_volume(volume_name, config)


    def template_changed_update_storage_tree(vm):
        template_changed_update_storage(vm)
        if not getattr(vm, "template_for_dispvms", False):
            return
        for qube in vm.app.domains.get_vms_based_on(vm):
            if not qube.is_halted():
                continue
            template_changed_update_storage(qube)
    ```
    ```python
        del vm.active_template
        template_changed_update_storage_tree(vm)
        vm.app.save()


    def domain_loaded(vm):
        """
        Apply deferred template changes, when appropriate.
        """
        assert vm.template
        apply_deferred_template(vm)
    ```
  - During `Qubes.load()` (`qubes/app.py:1468-1499`), every VM starts with `self.storage = None` (`qubes/vm/__init__.py:475`), and `self.storage = qubes.storage.Storage(self)` is only created when that VM's own `QubesVM.on_domain_init_loaded` (`qubes/vm/qubesvm.py:1354-1355`) runs during `domain-load` (or recursively upward for `vm.template` in `Storage.init_volume`, never downward for child VMs).
  - Because `self.domains` iterates alphabetically by `vm.name`, default disposable templates such as `debian-13-dvm`, `default-dvm`, or `fedora-44-dvm` are visited BEFORE default named disposables such as `sys-firewall`, `sys-net`, `sys-usb` (or `disp*` after `debian-13-dvm`/`default-dvm`).
  - When a disposable template has a pending deferred template (`active_template != template`) and is halted at `Qubes.load()` time (e.g., after reboot/shutdown or in `backup_do()` with `offline_mode=True`), `apply_deferred_template(vm)` calls `template_changed_update_storage_tree(vm)`, which iterates `get_vms_based_on(vm)` and calls `template_changed_update_storage(qube)` on each halted descendant `qube`. For any descendant whose name sorts after `vm.name`, `qube.storage` is still `None`, so line 43 (`vm.storage.init_volume(volume_name, config)`) raises an unhandled `AttributeError: 'NoneType' object has no attribute 'init_volume'`.
  - `Qubes.load()` (`qubes/app.py:1497-1499`) has no exception handler around `vm.fire_event("domain-load")`, so `qubesd` fails to start on boot/restart until `/var/lib/qubes/qubes.xml` is manually edited, and `qvm-backup` crashes whenever any such disposable template is running with a pending template change.
- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Precondition: Qubes OS 4.4 with a disposable template (`template_for_dispvms=True`) that has a halted descendant disposable sorting alphabetically after it (standard in default Qubes setups, e.g., `fedora-44-dvm` -> `sys-firewall`/`sys-net`/`sys-usb` or `debian-13-dvm` -> `sys-net`), and a deferred template change still present in `qubes.xml` when `Qubes.load()` runs (host reboot/poweroff while the disposable template was running with a pending change, `qubesd` restart after the disposable template halted during `qubesd` downtime, or `qvm-backup` run while the disposable template is running with a pending change).
  - Source-review finding; not yet executed in a live Qubes lab (per audit scope constraints).
- **Decisive observation for verification**:
  - Construct a `qubes.xml` containing a disposable template `debian-13-dvm` with `template=tpl2`, `active_template=tpl1`, and a halted named disposable `sys-net` with `template=debian-13-dvm`. Load it via `qubes.Qubes(qubes_xml, offline_mode=True)` (or restart `qubesd` with both halted). Observe `AttributeError: 'NoneType' object has no attribute 'init_volume'` at `qubes/vm/appvm.py:43` aborting `Qubes.load()`.
- **Duplicate check**:
  - **New** — not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
- **r43 tree comparison**:
  - Not present in `r43`: `r43` `AppVM.on_domain_loaded` only executes `assert self.template` and does not have deferred templates or `template_changed_update_storage_tree`.
- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/appvm.py:template_changed_update_storage_tree:46` and `qubesidx.py query --tree r44 "template_changed_update_storage_tree storage init_volume None"`: checked hits `template_changed_update_storage` (`appvm.py:31`), `apply_deferred_template` (`appvm.py:79`), `Storage.init_volume` (`storage/__init__.py:587`), `Storage._update_volume_config_source` (`storage/__init__.py:571`), `DispVM._update_ephemeral_storage` (`dispvm.py:498`).
  - Related defect in `Storage.init_volume` (`qubes/storage/__init__.py:596-605`): during `domain-load`, `Storage.init_volume` recursively initializes `getattr(self.vm, "template", None).storage`, NOT `active_template.storage`. If a VM with a deferred template loads before its `active_template` `TemplateVM`, `pool.volumes[volume_config["source"]]` misses the uninitialized `active_template` volume (raising `KeyError` on `ReflinkPool`/`FilePool` or returning an uncached stub `Volume` on `ThinPool`/`ZFSPool`).
- **Confidence**: `high` — every line of the call chain (`qubes/app.py:772,1497-1499`, `qubes/vm/__init__.py:319,475`, `qubes/vm/qubesvm.py:1354-1355`, `qubes/vm/appvm.py:43,55-58,98-108`, `qubes/backup.py:845`) is verified directly in the `r44` source tree.

---

## LEAD Q44-G-0131-04 | qubes-core-admin/qubes/vm/appvm.py:96 | apply_deferred_template calls vm.app.save() mid-Qubes.load() (and compares root source by identity), wiping <volume-config/> of all alphabetically-later VMs in qubes.xml

- **Trust boundary & call chain**:
  - Dom0 configuration and security-property integrity defect (can silently strip `ephemeral="True"` volatile encryption, custom `pool`, `size`, `revisions_to_keep`, `rw="False"`, and `private-changes` volume config from `/var/lib/qubes/qubes.xml` for every VM sorting alphabetically after the triggering VM). In the `appvm.py` path, dom0 must initiate a deferred template change (or use `CallbackPool` / hit the `is not` mismatch); however, the cross-file sibling `DVMTemplateMixin.on_domain_loaded` (`qubes/vm/mix/dvmtemplate.py:122`, present in both `r43` and `r44`) can be triggered when an untrusted guest requests a disposable and `qubesd` restarts while preload refill is in progress.
  - Call chain: `Qubes.load()` (`qubes/app.py:1497-1499`) -> `vm.fire_event("domain-load")` -> `AppVM.on_domain_loaded` (`appvm.py:180-183`) or `DispVM.on_domain_loaded` (`dispvm.py:641-646`) -> `domain_loaded` (`appvm.py:103-108`) -> `apply_deferred_template` (`appvm.py:79-100`) -> `vm.app.save()` (`appvm.py:96` or `appvm.py:100`) -> `Qubes.__xml__()` (`qubes/app.py:1522-1524`) -> `QubesVM.__xml__()` (`qubes/vm/qubesvm.py:1330-1339`).
- **Attacker control, vulnerable code, and failure mode**:
  - Vulnerable code in `qubes-core-admin/qubes/vm/appvm.py:79-100`:
    ```python
    def apply_deferred_template(vm):
        """
        If the qube is not running and there is a deferred template, update the
        storage of the qube and it's descendants, to the new template hierarchy.
        """
        if not vm.is_halted():
            return
        if vm.active_template == vm.template:
            if (
                vm.klass == "DispVM"
                and vm.template.volume_config["root"]["source"] is not None
                and vm.volume_config["root"]["source"]
                is not vm.template.volume_config["root"]["source"]
            ):
                # Disposable was running while disposable template had its deferred
                # template applied.
                template_changed_update_storage_tree(vm)
                vm.app.save()
            return
        del vm.active_template
        template_changed_update_storage_tree(vm)
        vm.app.save()
    ```
  - Two distinct defects combine here:
    1. **Premature `vm.app.save()` during `Qubes.load()` (`appvm.py:96, 100`)**: During `Qubes.load()` (`qubes/app.py:1497-1499`), `vm.fire_event("domain-load")` runs per VM in alphabetical `vm.name` order. Every VM `vm_later` not yet visited (and not an ancestor of `vm`) already has `self.volumes = {}` from `LocalVM.__init__` (`qubes/vm/__init__.py:472`), while `QubesVM.on_domain_init_loaded` (`qubesvm.py:1355`) has not yet populated `vm_later.volumes`. When `apply_deferred_template(vm)` calls `vm.app.save()`, `QubesVM.__xml__()` (`qubesvm.py:1335-1339`) sees `hasattr(vm_later, "volumes") == True` and `vm_later.volumes == {}`, so it serializes `<volume-config/>` (empty) for every alphabetically-later VM directly into `/var/lib/qubes/qubes.xml`. `Qubes.load()` never calls `save()` again after the loop (`qubes/app.py:1500-1508`), nor does `qubesd` startup (`qubes/tools/qubesd.py:66-100`). Thus `/var/lib/qubes/qubes.xml` on disk immediately loses all persisted `<volume>` attributes (`ephemeral="True"`, custom `pool`, `size`, `revisions_to_keep`, `rw="False"`, `vid`, `source`, and `private-changes`) for every later VM until an unrelated save or graceful `SIGTERM`. Any subsequent `qvm-backup` (`qubes/backup.py:843` copies `/var/lib/qubes/qubes.xml` from disk), `Qubes.load()` crash on a later VM (such as `LEAD Q44-G-0131-03`), `SIGKILL`, or power loss makes that `<volume-config/>` wipe permanent, silently disabling per-VM `ephemeral` volatile disk encryption and breaking VMs in non-default pools or with resized volumes.
    2. **Identity check `is not` on `Volume` objects (`appvm.py:90-91`)**: `vm.volume_config["root"]["source"] is not vm.template.volume_config["root"]["source"]` checks Python object identity rather than equality or `vid`. On `CallbackPool` (`qubes/storage/callback.py:410`), `get_volume()` instantiates a fresh `CallbackVolume` wrapper on every lookup, making `is not` unconditionally `True` on every `Qubes.load()` for every halted `DispVM` (even with no deferred template change!), triggering the `<volume-config/>` wipe above on every `qubesd` start. On `ThinPool` (`qubes/storage/lvm.py:160-172`) and `ZFSPool` (`qubes/storage/zfs.py:733-739`), if a halted `DispVM` loads before its disposable template's deferred `active_template`, `pool.volumes[vid]` misses `_volume_objects_cache` twice and returns two distinct uncached `ThinVolume`/`ZFSVolume` instances, falsely triggering `template_changed_update_storage_tree(vm)` (which switches the `DispVM` prematurely to the pending template via `Storage._update_volume_config_source`) and calling `vm.app.save()` mid-load.
  - Secondary note: `apply_deferred_template()` does not refresh or discard paused preloaded disposables when applying a deferred template to a disposable template; on `FilePool` (where `FileVolume.is_outdated()` returns `False`) or when applied during `domain-load`, paused preloaded disposables keep running the old template even after the disposable template switches.
- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Precondition for (1): an `AppVM` or `DispVM` sorting alphabetically before other VMs (e.g., `anon-whonix`, `app-*`, `disp*`) has a deferred template applied during `Qubes.load()` (for example after host reboot/poweroff while running with a deferred template, or `qubesd` restart after halting during `qubesd` downtime), followed by `qvm-backup`, a later-VM load crash, or an unclean shutdown before another `app.save()`.
  - Precondition for (2): `CallbackPool` (non-default pool), or `ThinPool`/`ZFSPool` with a halted `DispVM` sorting alphabetically before its disposable template's deferred `active_template`.
  - Source-review finding; not yet executed in a live Qubes lab (per audit scope constraints).
- **Decisive observation for verification**:
  - Create a `qubes.xml` with `a-appvm` (halted, `template=tpl2`, `active_template=tpl1`) and `z-appvm` (having `<volume name="volatile" ephemeral="True" .../>` and custom `pool`/`size`/`revisions_to_keep`). Call `qubes.Qubes(qubes_xml, offline_mode=True)` (without calling `app.save()` afterward) and inspect the on-disk `qubes_xml`: observe that `z-appvm`'s `<volume-config>` element has been overwritten with empty `<volume-config/>`, wiping `ephemeral="True"`, `pool`, `size`, and `revisions_to_keep`. Similarly, with `CallbackPool` and a halted `DispVM` `a-disp` (with no deferred template), observe `is not` at `appvm.py:91` evaluating `True` and triggering the same wipe.
- **Duplicate check**:
  - **New** — not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
- **r43 tree comparison**:
  - `qubes/vm/appvm.py` in `r43` does not contain `apply_deferred_template` or call `vm.app.save()` during `domain-load`.
  - **HOWEVER**, the cross-file sibling `DVMTemplateMixin.on_domain_loaded` (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:122`, calling `self.app.save()` inside `domain-load` when cleaning up absent or interrupted preloaded disposables) **IS present in both `r43` and `r44`**!
- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/appvm.py:apply_deferred_template:79` and `qubesidx.py query --tree r44 "app.save inside domain-load before storage volumes initialized"`: checked hits `AppVM.on_domain_loaded` (`appvm.py:180`), `QubesVM.on_domain_init_loaded` (`qubesvm.py:1348`), `BaseVM.on_domain_init_loaded` (`vm/__init__.py:413`), `DispVM.on_domain_loaded` (`dispvm.py:640`), plus a full repo grep for `.save(` across `qubes/`.
  - Confirmed sibling variant: `DVMTemplateMixin.on_domain_loaded` (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:66-123`, line 122 `self.app.save()`), present in both `r43` and `r44`. No other `domain-load` handler in `qubes-core-admin` calls `app.save()`.
- **Confidence**: `high` — every line of `Qubes.load()`, `LocalVM.__init__`, `QubesVM.__xml__`, `qubesd.py`, `backup.py`, `appvm.py`, `dvmtemplate.py`, `lvm.py`, `zfs.py`, and `callback.py` is verified directly in the `r44` and `r43` source trees.
