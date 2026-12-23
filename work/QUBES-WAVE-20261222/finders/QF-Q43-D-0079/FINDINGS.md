# Security Audit Findings: Q43-D-0079 (`qubes-core-admin/qubes/vm/dispvm.py:1-895`, tree `r43`)

---

## LEAD Q43-D-0079-01 | qubes-core-admin/qubes/vm/dispvm.py:397 | Cloned firewall rules in `DispVM.__init__` are never saved to `firewall.xml`, failing open to `0 accept` after `qubesd` restart

- **Trust boundary and call chain:**
  - `guest (named DispVM or surviving preloaded DispVM) -> dom0 / sys-firewall` (outbound network firewall bypass).
  - Call chain: `admin.vm.Create.DispVM` (`qubes/api/admin.py:1206` -> `_vm_create` at `admin.py:1310`) or `DispVM.gen_disposable` (`qubes/vm/dispvm.py:831`) -> `Qubes.add_new_vm` (`qubes/app.py:1439`) -> `DispVM.__init__` (`qubes/vm/dispvm.py:397`: `self.firewall.clone(template.firewall)`) -> `Firewall.clone` (`qubes/firewall.py:516-529`). On subsequent `qubesd` restart or reboot: `Qubes.load` -> `NetVMMixin.firewall` -> `Firewall.load` (`qubes/firewall.py:531-541`).
- **Attacker control, vulnerable code, and defect:**
  - Untrusted code running inside a named disposable (or a surviving preloaded disposable) based on a firewalled disposable template controls outbound network connections.
  - Vulnerable code (`qubes-core-admin/qubes/vm/dispvm.py:397`):
    ```python
            self.firewall.clone(template.firewall)
    ```
  - `Firewall.clone()` (`qubes/firewall.py:516-529`) replaces `self.rules` strictly in memory and never calls `self.save()` (nor can `DispVM.__init__` write `firewall.xml` before `create_on_disk()` creates `self.dir_path`). Neither `DispVM.gen_disposable()`, `QubesAdminAPI._vm_create()`, nor `QubesVM.create_on_disk()` persists `firewall.xml` afterward. When `qubesd` restarts (at every reboot or `qubes-core-dom0` RPM upgrade), `Firewall.load()` finds no `/var/lib/qubes/appvms/<name>/firewall.xml` and silently falls back to `[Rule(action="accept")]` (`0 accept`), granting unrestricted outbound network access on the next start or firewall reload.
- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - User locks down a disposable template's firewall (e.g. `drop` or allowlist), creates a named disposable (`auto_cleanup=False`) or has a preloaded disposable waiting, and `qubesd` restarts (normal reboot or package update). No non-default opt-in is required for named disposables; preloading is enabled by default on Qubes 4.3 installs with >= 15 GiB RAM.
  - No unverified assumptions; already verified live in tracker history.
- **Decisive verification observation:**
  - Create a disposable template with a single `drop` firewall rule, create a named `DispVM` from it, verify `/var/lib/qubes/appvms/<name>/firewall.xml` does not exist while `qvm-firewall <name> list` shows `0 drop`, restart `qubesd`, and verify `qvm-firewall <name> list` silently reverts to `0 accept` and outbound traffic from the started named disposable reaches an external listener through `sys-firewall`.
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **Already reported (open, unmerged):** `ADV:04-HIGH-named-disposable-loses-inherited-firewall`, `QubesOS/qubes-issues#11318`, and `QubesOS/qubes-core-admin#1000`.
- **Other tree (`r44`) check:**
  - **Same vulnerable code present in `r44`** at `trees/r44/qubes-core-admin/qubes/vm/dispvm.py:441` (`self.firewall.clone(template.firewall)` with no `firewall.save()` on creation).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/vm/dispvm.py:DispVM.__init__:318`: checked `AppVM.__init__`, `TemplateVM.__init__`, `QubesVM.__init__`, `DispVM.gen_disposable`, `QubesAdminAPI.create_disposable` (none call `firewall.clone`).
  - `qubesidx.py query "firewall clone without saving firewall.xml"` and repo-wide grep for `firewall.clone`: checked `Firewall.clone` (`qubes/firewall.py:469`), `Firewall.save`, `QubesVM.clone_disk_files` (`qubes/vm/qubesvm.py:2287`, which copies `firewall.xml` via `domain-clone-files` rather than `firewall.clone`), and `NetVMMixin.reload_firewall_for_vm`. `DispVM.__init__` is the sole caller of `firewall.clone` across `r43` and `r44`.
- **Confidence:** `high` — direct code-path proof and previously confirmed live on Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53` and `4.3.55`).

---

## LEAD Q43-D-0079-02 | qubes-core-admin/qubes/vm/dispvm.py:405 | `DispVM.__init__` retains stale default `guivm-*`/`audiovm-*` tags and unconditionally copies protected tags (`guivm-*`, `audiovm-*`, `relayvm-*`, `created-by-*`) from `template.tags` while firing `domain-tag-add:created-by-*`

- **Trust boundary and call chain:**
  - `limited GuiVM / AudioVM / management VM (e.g. sys-gui, sys-audio) -> dom0 / isolated DispVM` (Admin API and qrexec policy tag confusion / privilege escalation across GuiVM/AudioVM/creator domains).
  - Call chain: `Qubes.add_new_vm` (`qubes/app.py:1439`) -> `DispVM.__init__` (`dispvm.py:376-405`) -> `super().__init__` (`QubesVM.__init__`, `qubesvm.py:1196`: sets `self.events_enabled = True` and fires `domain-init` -> `GUI.on_domain_init_load` at `ext/gui.py:61-65` and `AUDIO.on_domain_init_load` at `ext/audio.py:87-93`) -> `self.clone_properties` (`dispvm.py:393-395`, `qubes/__init__.py:814` bypasses `property-set:*`) -> `self.tags.update(template.tags)` (`dispvm.py:405` -> `Tags.add` at `qubes/vm/__init__.py:178-186` -> fires `domain-tag-add:*` -> `AdminExtension.on_tag_add` at `ext/admin.py:194-200` and `GUI.set_guivm_on_created_by` at `ext/gui.py:238-246`).
- **Attacker control, vulnerable code, and defect:**
  - A compromised limited GUI domain (`sys-gui`), AudioVM (`sys-audio`), or management VM whose Admin API / qrexec policies authorize operations against `@tag:guivm-<vm>`, `@tag:audiovm-<vm>`, or `@tag:created-by-<vm>` targets.
  - Vulnerable code (`qubes-core-admin/qubes/vm/dispvm.py:376-405`):
    ```python
        super().__init__(app, xml, *args, **kwargs)

        if xml is None and template is not None:
            ...
            self.clone_properties(
                template, set(proplist).intersection(self_props)
            )

            self.firewall.clone(template.firewall)
            self.features.update(
                [
                    (key, value)
                    for key, value in template.features.items()
                    if not key.startswith("preload-dispvm")
                ]
            )
            self.tags.update(template.tags)
    ```
  - Two distinct defects occur here:
    1. **Stale default protected tags (known `#11371`/`#1014`):** `super().__init__` stamps `guivm-<default_guivm>` and `audiovm-<default_audiovm>` during `domain-init`. When `template` overrides `guivm` or `audiovm` (e.g. `default_guivm = sys-gui`, `template.guivm = dom0`), `clone_properties()` updates the property via `_property_init` without firing `property-set:guivm`/`audiovm`, leaving `guivm-sys-gui` and `audiovm-sys-audio` on the disposable alongside `guivm-dom0` and `audiovm-dom0`.
    2. **Unfiltered copying of `PROTECTED_TAG_PREFIXES` and live `created-by-*` hook firing at line 405 (NEW, not fixed even by PR `#1014`):** `self.tags.update(template.tags)` copies every tag on `template` without filtering `PROTECTED_TAG_PREFIXES = ("created-by-", "guivm-", "audiovm-", "relayvm-")` (`qubes/ext/admin.py:48`), *after* `clone_properties` and while `self.events_enabled` is `True`:
       - If a `DispVM` is constructed via `add_new_vm(DispVM, template=dvm, guivm=dom0, audiovm=None)` (overriding `guivm`/`audiovm` in `kwargs`), `self_props` skips cloning `guivm`/`audiovm`, yet line 405 still injects `template`'s `guivm-sys-gui`/`audiovm-sys-audio` tags onto the `dom0`-owned disposable.
       - If `template` carries `created-by-<creator>` (e.g., created by `sys-gui` or a management VM whose `set-created-guivm` feature is set), line 405 copies `created-by-<creator>` onto the disposable AND fires `domain-tag-add:created-by-<creator>`, invoking `GUI.set_guivm_on_created_by` (`ext/gui.py:246`), which silently overwrites `dispvm.guivm` back to `<creator>`'s `set-created-guivm` even if an administrator had explicitly reassigned `template.guivm = dom0`! Moreover, if `<creator>` (e.g. a deleted management disposable) no longer exists in `app.domains`, `vm.app.domains[creator]` in `ext/admin.py:198` and `ext/gui.py:244` raises an unhandled `KeyError`, breaking all disposable creation from that template.
- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - Opt-in split GUI/Audio (`sys-gui` / `sys-audio`) or non-dom0 management VM configuration; default single-dom0 setups have `default_guivm = default_audiovm = dom0`.
  - Unverified assumption: `admin.vm.Create.DispVM` (`admin.py:1253-1288`) only passes `name`/`label`/`pool` in `kwargs` (whereas `qvm-create --property` sets extra properties afterward via `admin.vm.property.Set`), so the explicit `kwargs` override path applies to direct Python/`add_new_vm` callers, whereas the `created-by-*` propagation and `set-created-guivm` overwrite trigger on **all** `DispVM` creation paths including `admin.vm.CreateDisposable` and `qvm-create`.
- **Decisive verification observation:**
  - (Part 1) With `default_guivm = sys-gui` and a disposable template with `guivm = dom0`, create a `DispVM` and observe `guivm-sys-gui` present in `qvm-tags <disp>` alongside `guivm-dom0`.
  - (Part 2, new) Create a disposable template whose tags include `created-by-<mgmt>` where `<mgmt>` has feature `set-created-guivm=<mgmt>`, reassign the template's `guivm` to `dom0` (or pass `guivm=dom0` to `add_new_vm(DispVM, template=dvm, guivm=dom0)`), create a `DispVM`, and observe `dispvm.guivm` silently reverted to `<mgmt>` and/or `guivm-<mgmt>` + `created-by-<mgmt>` present on `dispvm` (and `KeyError` on `DispVM` creation if `<mgmt>` is deleted).
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - Part 1 is **already reported (open, unmerged)** in `QubesOS/qubes-issues#11371` and `QubesOS/qubes-core-admin#1014`.
  - Part 2 (`dispvm.py:405` copying `PROTECTED_TAG_PREFIXES` and firing `domain-tag-add:created-by-*` / `set-created-guivm` overwrite / `KeyError` on deleted creator; not fixed by PR `#1014`, which did not modify `dispvm.py`) is **new** (0 hits in `history.tsv` and `ref/tracker/`).
- **Other tree (`r44`) check:**
  - **Same vulnerable code present in `r44`** at `trees/r44/qubes-core-admin/qubes/vm/dispvm.py:451` (`self.tags.update(template.tags)`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/vm/dispvm.py:DispVM.__init__:318`: checked `AppVM.__init__` and `TemplateVM.__init__` (neither copies `template.tags`).
  - `qubesidx.py query "copy protected tags guivm audiovm created-by from template"`: checked `AUDIO.set_tag_and_qubesdb_entry`, `AUDIO.on_domain_init_load`, `GUI.on_property_set`, `GUI.set_guivm_on_created_by`, `AdminExtension.on_tag_set_or_remove`, and `qubes/ext/relay.py` (`Relay.on_domain_init_load` / `on_property_set`, which also manages `relayvm-*` protected tags without a `clone-properties` handler).
- **Confidence:** `high` for Part 1 (already confirmed live in `#11371` proof); `medium` for Part 2 (100% confirmed in source, rated medium because security impact requires opt-in `sys-gui`/management VM setup).

---

## LEAD Q43-D-0079-03 | qubes-core-admin/qubes/vm/dispvm.py:449 | `DispVM.is_preload_outdated` and `PRELOAD_OUTDATED_IGNORED_PROPERTIES` fail to detect template firewall, tag, feature, and `default_dispvm` changes on waiting preloaded disposables

- **Trust boundary and call chain:**
  - `guest (untrusted workload opened in a preloaded DispVM) -> dom0 / sys-firewall / peer qubes` (bypass of tightened firewall rules, qrexec policy tags, GUI/service features, or `default_dispvm` nested-disposable restrictions).
  - Call chain: Peer qube or user requests `@dispvm` (`qrexec-policy-exec` -> `admin.vm.CreateDisposable` at `qubes/api/admin.py:1349`) -> `DispVM.from_appvm` (`dispvm.py:788`) -> `DVMTemplateMixin.request_preload` (`qubes/vm/mix/dvmtemplate.py:737`) -> `DispVM.is_preload_outdated` (`dispvm.py:449-481`, referencing `PRELOAD_OUTDATED_IGNORED_PROPERTIES` at `dispvm.py:34-61`); also proactive refresh via `DVMTemplateMixin.on_dvmtemplate_property_changed` (`dvmtemplate.py:178`) -> `refresh_outdated_preload` (`dvmtemplate.py:703`).
- **Attacker control, vulnerable code, and defect:**
  - Untrusted files, URLs, or peer-launched commands executing inside the newly requested disposable exploit stale, more-permissive controls inherited before the template was hardened.
  - Vulnerable code (`qubes-core-admin/qubes/vm/dispvm.py:34-38, 449-481`):
    ```python
    PRELOAD_OUTDATED_IGNORED_PROPERTIES = [
        "autostart",
        "backup_timestamp",
        "default_dispvm",
        ...
    ```
    ```python
    def is_preload_outdated(self) -> dict:
        differed: dict[str, list] = {}
        if not self.is_preload:
            return differed

        appvm = self.template
        if self.volumes["private"].size != appvm.volumes["private"].size:
            differed["volumes_size"] = ["private"]
            return differed

        for vol_name, vol in self.volumes.items():
            if vol.is_outdated():
                differed["volumes_outdated"] = [vol_name]
                return differed

        appvm_props = appvm.property_dict()
        props = self.property_dict()
        differed_props = [
            k
            for k in props.keys() & appvm_props.keys()
            if k not in PRELOAD_OUTDATED_IGNORED_PROPERTIES
            and getattr(self, k, None) != getattr(appvm, k, None)
        ]
        if not differed_props:
            return differed
        differed["properties"] = differed_props
        return differed
    ```
  - Four classes of template hardening changes fail to invalidate waiting preloaded disposables:
    1. **Firewall rules (`self.firewall` vs `appvm.firewall`):** Never compared; tightening `qvm-firewall <dvm-template>` (e.g. to `drop`) leaves waiting preloads with old permissive rules in `sys-firewall`.
    2. **Tags (`self.tags` vs `appvm.tags`):** Never compared; updating policy tags on `<dvm-template>` leaves waiting preloads matching old `@tag:*` qrexec/admin rules.
    3. **Features (`self.features` vs `appvm.features`):** Never compared; because `DispVM.__init__` (`dispvm.py:398-404`) copies all non-`preload-dispvm*` features onto the disposable, removing or tightening features like `gui-allow-fullscreen`, `gui-allow-utf8-titles`, `service.*`, `ipv6`, `net.fake-*`, or `prohibit-start` on `<dvm-template>` is shadowed by the preload's copied values and never triggers a refresh.
    4. **`default_dispvm` (`dispvm.py:37`):** Listed in `PRELOAD_OUTDATED_IGNORED_PROPERTIES`, so both `on_dvmtemplate_property_changed` and `is_preload_outdated` ignore changes when an admin sets `default_dispvm = ""` (or switches it to an offline template) to stop disposables from spawning nested `@dispvm` qubes under `90-default.policy`.
- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - Preloading is enabled by default on Qubes OS 4.3 installs with >= 15 GiB RAM (`preload-dispvm-max = 1`, or `2` on >= 32 GiB). Requires an admin to tighten a disposable template while preloads are already waiting; only affects the waiting preloads until consumed.
  - No unverified assumptions; all four sub-cases have been verified live in tracker history.
- **Decisive verification observation:**
  - With `preload-dispvm-max = 1` and a paused preloaded disposable waiting, tighten `appvm`'s firewall to `drop` (or remove a policy tag / unset `gui-allow-fullscreen` / set `default_dispvm = ""`), then request a disposable from `appvm` and observe `is_preload_outdated()` returns `{}` and `from_appvm()` hands out the stale preloaded disposable still carrying the old firewall/tags/features/`default_dispvm`.
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - Firewall and tags: **already reported (open, unmerged)** in `QubesOS/qubes-issues#11372`, `QubesOS/qubes-core-admin#1015` (fixes firewall only, omits tags), `ADV:01-MEDIUM`, and `ADV:49-MEDIUM`.
  - Features and `default_dispvm`: **already recorded in tracker only (held, not filed upstream)** as `U7-02` in `docs/audits/held-findings-evidence-2026-12-12.md`.
- **Other tree (`r44`) check:**
  - **Same vulnerable code present in `r44`** at `trees/r44/qubes-core-admin/qubes/vm/dispvm.py:34-63, 600-638` (where `r44` only added a single hard-coded check for the `ephemeral-storage` feature at lines 615-619, leaving firewall, tags, all other features, and `default_dispvm` unchecked).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/vm/dispvm.py:DispVM.is_preload_outdated:449`: checked `DVMTemplateMixin.on_dvmtemplate_property_changed`, `refresh_outdated_preload`, `request_preload`, `Storage.outdated_volumes`, and `FileVolume.is_outdated` (which unconditionally returns `False` on legacy `file` pools).
  - `qubesidx.py query "preloaded disposable outdated firewall tags features properties"`: checked `dvmtemplate.py` (in `r44`, only `on_feature_set_ephemeral_storage` refreshes preloads on feature change; no handler refreshes on general feature, firewall, or tag changes) and `qubes/firewall.py` (`Firewall._expire_rules`).
- **Confidence:** `high` — directly verified in source and previously reproduced live on Qubes OS 4.3.2 (`#11372`/`#1015` and `U7-02`).

---

## LEAD Q43-D-0079-04 | qubes-core-admin/qubes/vm/dispvm.py:786 | `DispVM.from_appvm` returns an already-running preloaded disposable before `admin.vm.CreateDisposable` adds `created-by-<src>`, defeating `set-created-guivm` isolation from `dom0`

- **Trust boundary and call chain:**
  - `guest (disposable created by a limited GuiVM or set-created-guivm caller) / sys-gui -> dom0` (GUI isolation bypass: disposable renders directly to `dom0`'s `qubes-guid`/Xorg instead of the caller's GuiVM, while its tags and `guivm` property grant the caller GuiVM admin control over a `dom0`-GUI-attached VM).
  - Call chain: Caller VM with feature `set-created-guivm = <guivm>` calls `admin.vm.CreateDisposable` (`qubes/api/admin.py:1322-1355`) on a preloaded disposable template `appvm` (whose `appvm.guivm` differs from `<guivm>`, e.g. `dom0`) -> `DispVM.from_appvm(appvm)` (`dispvm.py:786-791`) -> `appvm.request_preload()` -> `await dispvm.get_preload()` (`dispvm.py:856-885`, unpauses and returns the already-booted `dispvm`) -> `admin.py:1351`: `dispvm.tags.add("created-by-" + str(self.src))` -> `GUI.set_guivm_on_created_by` (`qubes/ext/gui.py:238-246`: `vm.guivm = guivm`) -> `GUI.on_property_set` (`qubes/ext/gui.py:131-143`, updates only `guivm-*` tag on the already-running VM).
- **Attacker control, vulnerable code, and defect:**
  - Untrusted code running inside the disposable created by a `sys-gui` (or a compromised `sys-gui` itself that holds `created-by-sys-gui` and `guivm-sys-gui` control over the returned disposable) reaches `dom0`'s GUI daemon (`qubes-guid`) and X11 server instead of being confined to `sys-gui`.
  - Vulnerable code (`qubes-core-admin/qubes/vm/dispvm.py:783-794`):
    ```python
        if not cls.can_gen_disposable(appvm, preload=preload):
            return None

        if (
            not preload
            and (dispvm := appvm.request_preload())
            and await dispvm.get_preload()
        ):
            return dispvm

        dispvm = await cls.gen_disposable(appvm, preload=preload, **kwargs)
        return dispvm
    ```
    Paired with `qubes-core-admin/qubes/api/admin.py:1349-1352`:
    ```python
        dispvm = await qubes.vm.dispvm.DispVM.from_appvm(appvm)
        # TODO: move this to extension (in race-free fashion, better than here)
        dispvm.tags.add("created-by-" + str(self.src))
        dispvm.tags.add("disp-created-by-" + str(self.src))
    ```
  - Without preloading, `from_appvm` returns a **halted** `DispVM`, so `dispvm.tags.add("created-by-...")` updates `dispvm.guivm` via `GUI.set_guivm_on_created_by` *before* `dispvm.start()` runs `domain-qdb-create` (`ext/gui.py:168-172`, which writes `/qubes-gui-domain-xid`) and starts `qubes-guid` in the target GuiVM.
  - With preloading enabled (`preload-dispvm-max >= 1`, default on >= 15 GiB RAM), `from_appvm` returns an **already-booted, already-unpaused** disposable whose QubesDB `/qubes-gui-domain-xid` is already `0` (`dom0`) and whose `qubes-guid` is already running in `dom0`. When `admin.py:1351` subsequently adds `created-by-<src>`, `GUI.set_guivm_on_created_by` sets `dispvm.guivm = sys-gui` on the running VM: `GUI.on_property_set` does not reject changing `guivm` on a running VM, does not detach `dom0`'s `qubes-guid`, and does not update `/qubes-gui-domain-xid`. As a result, a disposable that `set-created-guivm` was configured to isolate into `sys-gui` stays wired to `dom0`'s GUI stack while carrying `guivm=sys-gui`, `guivm-sys-gui`, and `created-by-sys-gui`. (Separately, `from_appvm` also silently drops `**kwargs` whenever a preloaded disposable is returned.)
- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - Requires an opt-in GuiVM / `set-created-guivm` configuration where a caller with `set-created-guivm=<guivm>` is allowed by Admin API policy to invoke `admin.vm.CreateDisposable` on a preloaded disposable template whose own `guivm` is `dom0` (or a different GuiVM). Preloading itself is enabled by default on Qubes 4.3 with >= 15 GiB RAM.
  - Unverified assumption: in standard `sys-gui` Salt deployments, check whether `sys-gui`'s policy allows `admin.vm.CreateDisposable` against a shared `dom0`-GuiVM `default-dvm` or only against `sys-gui`-owned templates; any shared disposable template (the exact use case `set-created-guivm` exists to handle) hits this bug immediately.
- **Decisive verification observation:**
  - Configure a disposable template `dvm` with `guivm=dom0` and `preload-dispvm-max=1` (wait for preload to pause), configure a caller VM `gui1` with feature `set-created-guivm=gui1` and Admin API permission for `admin.vm.CreateDisposable` on `dvm`, have `gui1` invoke `admin.vm.CreateDisposable` on `dvm`, and observe on the returned running disposable that `qvm-prefs <disp> guivm` is `gui1` and `qvm-tags <disp>` has `guivm-gui1`, while `qubesdb-read -d <disp> /qubes-gui-domain-xid` is still `0` (`dom0`) and `qubes-guid` for `<disp>` is running in `dom0`.
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **New:** 0 hits in `history.tsv` and `ref/tracker/` combining `set-created-guivm` with `DispVM.from_appvm` / preloaded disposables.
- **Other tree (`r44`) check:**
  - **Same vulnerable code present in `r44`** at `trees/r44/qubes-core-admin/qubes/vm/dispvm.py:988-994` (`DispVM.from_appvm`), `trees/r44/qubes-core-admin/qubes/api/admin.py:1780-1783` (`create_disposable`), and `trees/r44/qubes-core-admin/qubes/ext/gui.py:210-218` (`set_guivm_on_created_by`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/vm/dispvm.py:DispVM.from_appvm:760`: checked `QubesAdminAPI.create_disposable`, `DVMTemplateMixin.request_preload`, `DispVM.use_preload`, `DispVM.get_preload`.
  - `qubesidx.py query "set-created-guivm created-by tag preloaded running disposable"`: checked `GUI.set_guivm_on_created_by` (`ext/gui.py:210`), `GUI.on_property_set` (`ext/gui.py:114`), `GUI.on_domain_qdb_create` (`ext/gui.py:178`), and `AdminExtension.on_tag_add` (`ext/admin.py:194`, noting `tag-created-vm-with` is also applied after `from_appvm` unpauses the preload, though `SystemInfoCache` invalidates on `domain-tag-add:*`).
- **Confidence:** `medium` — 100% confirmed in source across both `r43` and `r44`; rated medium rather than high only because `set-created-guivm` / `sys-gui` is an opt-in configuration (not active in default single-dom0 installs).

---

## LEAD Q43-D-0079-05 | qubes-core-admin/qubes/vm/dispvm.py:836 | `DispVM.gen_disposable` lacks rollback on `create_on_disk()` failure, leaking persistent ghost domains in `app.domains`/`qubes.xml` and stalling preload consumers for 72 seconds

- **Trust boundary and call chain:**
  - `guest (any AppVM allowed by 90-default.policy to call @dispvm services) -> dom0 (qubesd state / availability)` (persistent dom0 domain-table & `qubes.xml` pollution and 72-second preload stall DoS).
  - Call chain: Any AppVM invokes `qubes.VMShell` / `qubes.VMExec` / `qubes.OpenURL` to `@dispvm` (allowed without prompt by `qubes-rpc-policy/90-default.policy:50,54,102,131,135`) -> `qrexec-policy-exec` (`qrexec_policy_exec.py:311`) -> `admin.vm.CreateDisposable` (`qubes/api/admin.py:1349`) -> `DispVM.from_appvm` (`dispvm.py:793`) -> `DispVM.gen_disposable` (`dispvm.py:817-842`); also automatic preload refill via `DVMTemplateMixin.on_domain_preload_dispvm_used` (`dvmtemplate.py:557`) -> `DispVM.from_appvm(self, preload=True)` -> `DispVM.gen_disposable(appvm, preload=True)`.
- **Attacker control, vulnerable code, and defect:**
  - Under default policy, an untrusted AppVM can spawn disposables via `@dispvm` without user interaction and exhaust storage pool capacity/metadata (or hit a transient storage error) while triggering `gen_disposable` both directly (`preload=False`) and indirectly via preload refills (`preload=True`).
  - Vulnerable code (`qubes-core-admin/qubes/vm/dispvm.py:830-842`):
    ```python
        app = appvm.app
        dispvm = app.add_new_vm(
            cls, template=appvm, auto_cleanup=True, **kwargs
        )
        if preload:
            dispvm.mark_preload()
        await dispvm.create_on_disk()
        # Save before a possible unclean shutdown.
        app.save()
        if preload:
            await dispvm.start()
            # Start method saves the qubes.xml.
        return dispvm
    ```
  - Compare `QubesAdminAPI._vm_create` (`qubes/api/admin.py:1310-1318`), which wraps `await vm.create_on_disk(...)` in `try: ... except: del self.app.domains[vm]; raise`, because `QubesVM.create_on_disk()` (`qubesvm.py:2245-2256`) only removes storage/directory and never removes the VM from `app.domains`.
  - In `DispVM.gen_disposable`, when `await dispvm.create_on_disk()` raises an exception:
    1. **Direct path (`preload=False`):** `dispvm` is never removed from `app.domains`. Because `dispvm` never starts, `domain-shutdown` never fires (`auto_cleanup` never deletes it). On the next unrelated `app.save()`, this broken ghost `DispVM` (with missing disk volumes) is persisted into `/var/lib/qubes/qubes.xml`, permanently leaking a `qid`, `dispid` (out of 10,000), and IP slot until an administrator removes it manually.
    2. **Preload path (`preload=True`):** `dispvm.mark_preload()` (`dispvm.py:835`) already appended `dispvm.name` to `appvm.features["preload-dispvm"]` and set `preload-dispvm-in-progress = True` *before* `create_on_disk()` ran. When `create_on_disk()` fails, the uncreated ghost stays in `appvm.features["preload-dispvm"]` (blocking further preloads if `len == preload-dispvm-max`), `is_preload_outdated()` returns `{}` for it, and the next caller (including a legitimate user or dom0) requesting `@dispvm` gets handed that ghost by `request_preload()` and stalls in `get_preload()` (`dispvm.py:869`) for `int(qrexec_timeout * 1.2)` (72 seconds by default) waiting on `self.preload_complete.wait()`, which is never set.
- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - Triggering via an untrusted guest requires `create_on_disk()` to fail (e.g. shared `vm-pool` storage/thin-metadata exhaustion caused by the guest filling volumes of its own `@dispvm`-spawned disposables, or a storage pool quota/error). Even after the guest's running disposables are killed and disk space is reclaimed, the leaked ghost `DispVM` entries persist in `app.domains` and `qubes.xml`.
  - Unverified assumption: whether a default LVM thin pool returns an error from `storage.create()` before dom0/pool freeze hits; once `create_on_disk()` raises any `StoragePoolException` or `OSError`, the missing rollback is deterministic.
- **Decisive verification observation:**
  - Cause `dispvm.create_on_disk()` to raise `qubes.storage.StoragePoolException` during `DispVM.from_appvm(appvm, preload=False)` and `DispVM.from_appvm(appvm, preload=True)`, then observe: (1) the failed `dispXXXX` remains in `app.domains` and survives a subsequent `app.save()` into `qubes.xml`; and (2) for `preload=True`, `dispXXXX` remains in `appvm.features["preload-dispvm"]` and a subsequent `DispVM.from_appvm(appvm)` blocks in `get_preload()` for `int(qrexec_timeout * 1.2)` seconds before timing out.
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **New:** Distinct from merged `QubesOS/qubes-core-admin#1005` / `#11348` (which handled `DispVM.start()` failure, not `gen_disposable()` `create_on_disk()` failure); 0 hits in `history.tsv` and `ref/tracker/`.
- **Other tree (`r44`) check:**
  - **Same vulnerable code present in `r44`** at `trees/r44/qubes-core-admin/qubes/vm/dispvm.py:1032-1044` (`DispVM.gen_disposable`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/vm/dispvm.py:DispVM.gen_disposable:817`: checked `QubesAdminAPI.create_disposable`, `DispVM.from_appvm`, `DispVM.start` (which already cleans up on exception), `DispVM.cleanup`.
  - `qubesidx.py query "add_new_vm create_on_disk rollback delete on exception"`: checked `QubesAdminAPI._vm_create` (`admin.py:1310-1318`, which *does* have `except: del self.app.domains[vm]; raise`), `QubesVM.create_on_disk` (`qubesvm.py:2232-2260`, which cleans disk only, not `app.domains`), and `Storage.create`. `DispVM.gen_disposable` is the missed sibling of `_vm_create`.
- **Confidence:** `low` — code defect is deterministic in both `r43` and `r44`, rated `low` security confidence because exploiting it from an untrusted guest requires pushing storage into a `create_on_disk()` failure (which already implies local storage pressure) and yields state pollution / 72s stall rather than isolation escape.
