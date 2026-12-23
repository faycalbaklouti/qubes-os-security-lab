# Security Audit Leads: Q44-G-0132 (`qubes-core-admin/qubes/vm/dispvm.py:1-880`)

## LEAD Q44-G-0132-01 | qubes-core-admin/qubes/vm/dispvm.py:441 | Cloned template firewall rules are never saved to firewall.xml, resetting named disposables to accept-all after qubesd restart

- **Trust boundary & call chain:** `guest (named DispVM) -> NetVM / external network` (firewall policy bypass).
  - Creation path: `QubesAdminAPI._vm_create` (`qubes/api/admin.py:1732`) -> `Qubes.add_new_vm` (`qubes/app.py:1763`) -> `DispVM.__init__` (`qubes/vm/dispvm.py:360,441`) -> `Firewall.clone` (`qubes/firewall.py:469-482`) -> `QubesVM.create_on_disk` (`qubes/vm/qubesvm.py:2664-2691`) -> `Qubes.save()` (`qubes/api/admin.py:1742`).
  - Restart/reload path: `Qubes.load` (`qubes/app.py:1439`) -> on subsequent start `NetVMMixin.on_pre_spawn` (`qubes/vm/mix/net.py:772`) -> `reload_firewall_for_vm` (`qubes/vm/mix/net.py:516`) -> `self.firewall` (`qubes/vm/mix/net.py:779`) -> `Firewall.__init__` (`qubes/firewall.py:453`) -> `Firewall.load` (`qubes/firewall.py:484-501`) -> `Firewall.load_defaults` (`qubes/firewall.py:465-467`).
- **Attacker control, vulnerable code, and failure mode:**
  - Untrusted code or documents opened inside a named disposable (`auto_cleanup=False`) control outbound network connections from that disposable, which are meant to be restricted by the firewall rules inherited from its disposable template.
  - Vulnerable code (`qubes-core-admin/qubes/vm/dispvm.py:441`):
    ```python
            self.firewall.clone(template.firewall)
    ```
  - `Firewall.clone()` (`qubes/firewall.py:469-482`) populates `self.rules` in memory only and does not write `firewall.xml` (indeed `self.dir_path` does not exist yet during `__init__`). Neither `DispVM` nor `QubesVM.create_on_disk()` calls `self.firewall.save()` after `os.makedirs(self.dir_path, ...)`. After any `qubesd` restart (reboot or `qubes-core-dom0` update), `Firewall.load()` sees no `firewall.xml` on disk and calls `load_defaults()`, replacing the cloned rules with `[Rule(None, action="accept")]` (unrestricted outbound access).
- **Preconditions & unverified assumptions:**
  - A named disposable (`auto_cleanup=False`) is created from a disposable template with non-default restrictive firewall rules, and `firewall.xml` is not manually saved on the named disposable before the next `qubesd` restart or host reboot. No unverified assumptions; entire persistence path checked in source.
- **Decisive verification observation:**
  - Create a named `DispVM` from a disposable template whose firewall policy is `drop` (no `accept` rules). Observe that `/var/lib/qubes/appvms/<named-disp>/firewall.xml` does not exist after creation, restart `qubesd`, start the named disposable, and verify that `qvm-firewall <named-disp>` and the NetVM's `/qubes-firewall/<ip>/0000` now show `action=accept` instead of `action=drop` (and outbound traffic succeeds).
- **Duplicate check:**
  - **Already reported (still unfixed in `r44`).** Matches `history.tsv` entries `ADV:04-HIGH-named-disposable-loses-inherited-firewall`, `QubesOS/qubes-issues#11318`, and open PR `QubesOS/qubes-core-admin#1000` (`ref/tracker/proofs/QubesOS__qubes-core-admin__1000-r3`).
- **`r43` status:**
  - **Present in `r43`** at `r43/qubes-core-admin/qubes/vm/dispvm.py:397` (identical code).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/dispvm.py:DispVM.__init__`: checked `DispVM.from_appvm` (`dispvm.py:962`), `AppVM.__init__` (`appvm.py:162`), `DispVM.gen_disposable` (`dispvm.py:1019`), `QubesVM.__init__` (`qubesvm.py:1232`), `TemplateVM.__init__` (`templatevm.py:71`). None call `firewall.clone`.
  - `qubesidx.py query --tree r44 "firewall clone rules without save firewall.xml persist on restart"`: top hits `Firewall.clone` (`firewall.py:469`), `Firewall.save` (`firewall.py:517`), `QubesAdminAPI.vm_firewall_set` (`api/admin.py:2351`, calls `save()` at line 2375). `rg firewall\.clone` across `r44/` confirms `dispvm.py:441` is the sole caller of `firewall.clone()`.
- **Confidence:** `high` — exact source path verified end-to-end and previously live-confirmed in Qubes OS 4.3.2.

---

## LEAD Q44-G-0132-02 | qubes-core-admin/qubes/vm/dispvm.py:451 | DispVM.__init__ retains default guivm-*/audiovm-* tags alongside template tags, enabling GuiVM/AudioVM policy bypass

- **Trust boundary & call chain:** `GuiVM / AudioVM -> dom0 (admin/qrexec policy bypass) / DispVM`.
  - `Qubes.add_new_vm` (`qubes/app.py:1763`) -> `DispVM.__init__` (`qubes/vm/dispvm.py:420`) -> `QubesVM.__init__` (`qubes/vm/qubesvm.py:1316`) -> `fire_event("domain-init")` -> `GUI.on_domain_init_load` (`qubes/ext/gui.py:170-176`) and `AUDIO.on_domain_init_load` (`qubes/ext/audio.py:87-93`) add `guivm-<default_guivm>` and `audiovm-<default_audiovm>` tags.
  - Returning to `DispVM.__init__` (`qubes/vm/dispvm.py:437-438`): `self.clone_properties(template, ...)` calls `PropertyHolder._property_init` (`qubes/__init__.py:651-659,785`), setting `_qubesprop_guivm` and `_qubesprop_audiovm` without firing `property-set:guivm` / `property-set:audiovm`.
  - `DispVM.__init__` (`qubes/vm/dispvm.py:451`): `self.tags.update(template.tags)` adds `template`'s tags without removing the stale default `guivm-*` / `audiovm-*` tags.
- **Attacker control, vulnerable code, and failure mode:**
  - A compromised GuiVM (`sys-gui`) or AudioVM (`sys-audio`) holds qrexec/admin policies matching `@tag:guivm-<guivm>` or `@tag:audiovm-<audiovm>` to manage only qubes assigned to it.
  - Vulnerable code (`qubes-core-admin/qubes/vm/dispvm.py:420-451`):
    ```python
        super().__init__(app, xml, *args, **kwargs)

        if xml is None and template is not None:
            ...
            self.clone_properties(
                template, set(proplist).intersection(self_props)
            )
            ...
            self.tags.update(template.tags)
    ```
  - Because `super().__init__()` fires `domain-init` before `guivm`/`audiovm` are cloned, `self.tags` gets `guivm-<default_guivm>` and `audiovm-<default_audiovm>`. Because `clone_properties` uses `_property_init` ("without side effects"), `GUI.on_property_set` (`ext/gui.py:114-130`) and `AUDIO.on_property_set` (`ext/audio.py:120-124`) never run to remove the old tags. `self.tags.update(template.tags)` then appends the template's tags, leaving the disposable carrying BOTH the default `guivm-*`/`audiovm-*` tags and the template's tags (or still carrying the default tag when `template.guivm` is `None`). Admin API policies targeting `@tag:guivm-sys-gui` or `@tag:audiovm-sys-audio` then grant a compromised GuiVM/AudioVM unauthorized access (listing, inspecting, starting, or cloning volumes) on disposables whose actual `guivm`/`audiovm` is `dom0` or `None`.
- **Preconditions & unverified assumptions:**
  - System has a non-dom0 `default_guivm` (e.g., `sys-gui`) or `default_audiovm` (e.g., `sys-audio`), and a disposable is created from a disposable template whose `guivm` or `audiovm` is explicitly set to a different domain (e.g., `dom0` or `None`). No unverified assumptions.
- **Decisive verification observation:**
  - Configure `default_guivm=sys-gui` (or `default_audiovm=sys-audio`) and a disposable template with `guivm=dom0` (or `guivm=None`). Spawn a disposable from that template and inspect `dispvm.tags`: observe that stale `guivm-sys-gui` / `audiovm-sys-audio` remains present alongside `guivm-dom0` (or alone if `guivm=None`), allowing `sys-gui` policy calls scoped to `@tag:guivm-sys-gui` to reach the disposable.
- **Duplicate check:**
  - **Already reported (still unfixed in `r44`).** Matches `history.tsv` entry `QubesOS/qubes-issues#11371` and open PR `QubesOS/qubes-core-admin#1014` (`ref/tracker/proofs/QubesOS__qubes-issues__11371-11372`, `ref/tracker/proofs/QubesOS__qubes-issues__11371__limited-gui-domain`).
- **`r43` status:**
  - **Present in `r43`** at `r43/qubes-core-admin/qubes/vm/dispvm.py:376-405` (identical code).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/dispvm.py:DispVM.__init__` and `qubesidx.py query --tree r44 "tags update copy guivm audiovm protected tags domain-init clone_properties"`: checked `AUDIO.on_domain_init_load` (`ext/audio.py:87`), `GUI.on_domain_init_load` (`ext/gui.py:170`), `GUI.on_property_set` (`ext/gui.py:114`), `Relay.on_domain_init_load` (`ext/relay.py:27`). `rg tags\.update` across `r44/` confirms `dispvm.py:451` is the only non-test production caller.
- **Confidence:** `high` — exact source mechanism verified and previously reproduced on live Qubes OS.

---

## LEAD Q44-G-0132-03 | qubes-core-admin/qubes/vm/dispvm.py:437 | DispVM.__init__ clones allowed_reboots via _property_init bypassing setter_allowed_reboots, poisoning qubes.xml and crashing qubesd on reload

- **Trust boundary & call chain:** `peer qube / guest (triggering @dispvm or guest reboot) -> dom0 (qubesd persistent DoS)`.
  - Creation path: peer qube invokes `@dispvm` qrexec service (`qubes.OpenURL`, `qubes.OpenInVM`, `qubes.StartApp`) or `admin.vm.CreateDisposable` (`qubes/api/admin.py:1752-1780`) -> `DispVM.from_appvm` (`dispvm.py:963`) -> `DispVM.gen_disposable` (`dispvm.py:1033`) -> `Qubes.add_new_vm(DispVM, template=appvm, auto_cleanup=True)` (`qubes/app.py:1763`) -> `DispVM.__init__` (`dispvm.py:424-438`) -> `PropertyHolder.clone_properties` (`qubes/__init__.py:764-789`) -> `PropertyHolder._property_init` (`qubes/__init__.py:651-659`) -> `app.save()` (`dispvm.py:1040`).
  - Reload crash path: `qubesd` restart -> `Qubes.load` (`qubes/app.py:1470` loads `auto_cleanup=True` at `load_stage=2`; `qubes/app.py:1486` loads `allowed_reboots` at `load_stage=4`) -> `PropertyHolder.load_properties` (`qubes/__init__.py:728`) -> `setattr(vm, "allowed_reboots", value)` -> `setter_allowed_reboots` (`dispvm.py:66-75`) -> uncaught `QubesPropertyValueError` aborts `Qubes.load()` and crashes `qubesd`.
  - Guest reboot path: running unnamed disposable triggers reboot (`VIR_DOMAIN_EVENT_STOPPED_REBOOT`) -> `QubesVM._domain_stopped_coro` (`qubes/vm/qubesvm.py:1951-1975`) -> `_check_and_increment_reboot_counter()` sets `_start_requested = True` -> `save_mem()` reserves memory -> `domain-shutdown` -> `DispVM.on_domain_shutdown` (`dispvm.py:869`) deletes domain (`_delete_domain()`) -> `qubesvm.py:1975` still schedules `self.start()` on the deleted domain.
- **Attacker control, vulnerable code, and failure mode:**
  - Any untrusted peer qube allowed by policy to spawn a disposable from a disposable template whose `allowed_reboots` property is non-zero (or automatic preloading of that template) triggers creation of an unnamed disposable (`auto_cleanup=True`) that illegally inherits `allowed_reboots != 0`. Furthermore, once the disposable is running, guest code inside it can trigger a reboot hitting the broken `_delete_domain()` + `self.start()` sequence.
  - Vulnerable code (`qubes-core-admin/qubes/vm/dispvm.py:66-75, 296-318, 424-438`):
    ```python
    def setter_allowed_reboots(self, prop, value):
        newvalue = qubes.vm.qubesvm.setter_allowed_reboots(self, prop, value)
        if newvalue != 0 and getattr(self, "auto_cleanup", False):
            raise qubes.exc.QubesPropertyValueError(
                self,
                prop,
                value,
                "allowed_reboots cannot be enabled when qube has auto_cleanup=True",
            )
        return newvalue
    ...
            proplist = [
                prop.__name__
                for prop in template.property_list()
                if prop.clone and prop.__name__ not in ["template"]
            ]
            self_props = [
                prop.__name__
                for prop in self.property_list()
                if self.property_is_default(prop)
            ]
            self.clone_properties(
                template, set(proplist).intersection(self_props)
            )
    ```
  - `QubesVM.allowed_reboots` (`qubesvm.py:990`) and `DispVM.allowed_reboots` (`dispvm.py:310`) default to `clone=True` (`qubes/__init__.py:177`) and `load_stage=4`, while `DispVM.auto_cleanup` (`dispvm.py:296`) defaults to `load_stage=2` (and has no setter checking `allowed_reboots`). Because `clone_properties` writes via `_property_init` (bypassing `setter_allowed_reboots`) and `DispVM.__init__` excludes only `"template"` from `proplist`, an unnamed disposable (`auto_cleanup=True`) receives `_qubesprop_allowed_reboots = template.allowed_reboots` and `app.save()` persists both `<property name="auto_cleanup">True</property>` and `<property name="allowed_reboots">N</property>` to `/var/lib/qubes/qubes.xml`. On the next `qubesd` restart (e.g., reboot or update while a preloaded or running disposable exists in `qubes.xml`), `load_properties(load_stage=2)` loads `auto_cleanup=True` and `load_properties(load_stage=4)` invokes `setter_allowed_reboots`, raising an uncaught `QubesPropertyValueError` that prevents `qubesd` from starting at all until `/var/lib/qubes/qubes.xml` is hand-edited.
  - Sibling issue in the same class: `DispVM.auto_cleanup` (`dispvm.py:296-300`) has no setter, so changing `auto_cleanup` from `False` to `True` on a named disposable that has `allowed_reboots != 0` creates the exact same un-loadable `qubes.xml`.
- **Preconditions & unverified assumptions:**
  - Requires a disposable template (`AppVM` with `template_for_dispvms=True`) to have an explicitly set non-zero `allowed_reboots` (not set by default; `default_allowed_reboots` is `0`), and `qubesd` to restart while an unnamed or preloaded disposable of that template is present in `qubes.xml` (always true while preloading is active for that template). No unverified assumptions; load stages and XML save/load path verified directly in `qubes/app.py:1465-1488` and `qubes/__init__.py:174-200,651-659,708-789`.
- **Decisive verification observation:**
  - Set `allowed_reboots = 1` on a disposable template `dvm-tpl`, spawn an unnamed disposable via `DispVM.from_appvm(dvm-tpl)` (or preload one), verify `dispvm.auto_cleanup is True` and `dispvm.allowed_reboots == 1` and both properties are written in `qubes.xml`, then reload `Qubes(store_path)` and observe `QubesPropertyValueError: allowed_reboots cannot be enabled when qube has auto_cleanup=True` aborting `Qubes.load()`.
- **Duplicate check:**
  - **NEW.** Searched `history.tsv` and `ref/tracker/` for `allowed_reboots` and `setter_allowed_reboots`: prior audit notes (`docs/audits/upstream-delta-2026-12-14.md`) only covered PR #810's missing method on reboot, qmemman type bugs, and `default_allowed_reboots` event name; neither `DispVM.__init__` cloning `allowed_reboots` nor the `qubes.xml` reload crash has been reported or tracked.
- **`r43` status:**
  - **Not in `r43`** (`r43` does not have `allowed_reboots` or `setter_allowed_reboots`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/dispvm.py:DispVM.__init__` and `qubesidx.py query --tree r44 "clone_properties _property_init bypass property setter allowed_reboots active_template"`: checked `PropertyHolder.clone_properties` (`qubes/__init__.py:764`), `Qubes.on_property_set_default_allowed_reboots` (`qubes/app.py:2051`), `setter_allowed_reboots` (`dispvm.py:66`). `rg clone_properties` confirms `dispvm.py:437` is the only non-test production VM-cloning call to `clone_properties` (aside from `Firewall.clone` cloning `Rule` objects).
- **Confidence:** `high` — deterministic source-verified bug in `qubes.xml` save/load invariant; persistent `qubesd` DoS once a disposable template has `allowed_reboots != 0`.

---

## LEAD Q44-G-0132-04 | qubes-core-admin/qubes/vm/dispvm.py:437 | DispVM.__init__ clones active_template from a running disposable template with a deferred template change, poisoning qubes.xml and crashing qubesd on reload

- **Trust boundary & call chain:** `peer qube (triggering @dispvm) -> dom0 (qubesd persistent DoS)`.
  - Creation path: peer qube triggers `@dispvm` service or `admin.vm.CreateDisposable` (`qubes/api/admin.py:1780`) -> `DispVM.from_appvm` (`dispvm.py:963`) -> `DispVM.gen_disposable` (`dispvm.py:1033-1042`) -> `DispVM.__init__` (`dispvm.py:424-438`) -> `clone_properties` -> `_property_init` sets `dispvm._qubesprop_active_template = dvm_tpl.active_template` (a `TemplateVM` with `template_for_dispvms=False`) -> `app.save()` (`dispvm.py:1040`).
  - Failure & persistence path: `DispVM.start` (`dispvm.py:1196-1223`) reads `template = get_active_template(self)` (the `TemplateVM`), fails `if not template.template_for_dispvms:` (`dispvm.py:1199`), enters `except:` -> `_delete_domain()` (`dispvm.py:1154`) -> `_preload_cleanup()` (`dispvm.py:1144`) calls `template.get_feat_preload()` on the `TemplateVM`, raising `AttributeError` BEFORE `del self.app.domains[self]` (`dispvm.py:1159`). The broken `DispVM` stays in `qubes.xml`.
  - Reload crash path: on next `qubesd` restart, `Qubes.load` (`qubes/app.py:1486`) calls `setattr(dispvm, "active_template", old_templatevm)` -> `_setter_template` (`dispvm.py:86-94`) raises uncaught `QubesPropertyValueError`, preventing `qubesd` from starting.
- **Attacker control, vulnerable code, and failure mode:**
  - Once an administrator changes the `template` property of a running disposable template (which R4.4 defers until shutdown by setting `dvm_tpl.active_template = old_templatevm` at `qubes/vm/appvm.py:70-72`), any untrusted peer qube allowed to spawn a disposable from that template (or automatic preload refill) triggers `DispVM.__init__`, writing an un-loadable entry into `/var/lib/qubes/qubes.xml` that persistently breaks `qubesd` across restarts.
  - Vulnerable code (`qubes-core-admin/qubes/vm/dispvm.py:424-438`):
    ```python
            proplist = [
                prop.__name__
                for prop in template.property_list()
                if prop.clone and prop.__name__ not in ["template"]
            ]
            self_props = [
                prop.__name__
                for prop in self.property_list()
                if self.property_is_default(prop)
            ]
            self.clone_properties(
                template, set(proplist).intersection(self_props)
            )
    ```
  - `AppVM.active_template` (`qubes/vm/appvm.py:124`) has `clone=True` (default) and is NOT excluded at `dispvm.py:427` (unlike `"template"`). `_property_init` bypasses `_setter_template`, setting `dispvm.active_template` to a `TemplateVM`.
- **Preconditions & unverified assumptions:**
  - Requires a running disposable template whose `template` property was changed in dom0 (pending deferred template change) before it shuts down, followed by any `@dispvm` request or preload refill.
- **Decisive verification observation:**
  - Start a disposable template `dvm-tpl`, change `dvm-tpl.template` to a second `TemplateVM` (setting `dvm-tpl.active_template = old_tpl`), request a disposable via `@dispvm` / `DispVM.from_appvm(dvm-tpl)`, observe the failed start leaving the disposable in `qubes.xml` with `<property name="active_template" ref="<old_tpl>"/>`, and observe `Qubes.load()` failing with `QubesPropertyValueError` from `_setter_template`.
- **Duplicate check:**
  - **Already recorded in internal tracker (not yet filed upstream; still unfixed in `r44`).** Matches `history.tsv` entry `AUDIT:exp-u36-2026-12-14` and `ref/tracker/proofs/QubesOS__qubes-core-admin__disposable-copies-active-template` (where it was classified as `bug:mid` due to the dom0 template-change precondition).
- **`r43` status:**
  - **Not in `r43`** (`r43` rejects changing `template` on a running AppVM and has no `active_template` property).
- **Cross-repo variant check:**
  - Same `qubesidx.py similar` and `qubesidx.py query` check as `LEAD Q44-G-0132-03`: `dispvm.py:437` is the sole production VM caller of `clone_properties`. Checked `AppVM.__init__` (`appvm.py:162`): does not call `clone_properties`.
- **Confidence:** `high` — verified directly in `dispvm.py:424-438`, `appvm.py:70-75`, and `dispvm.py:1144-1223`, and previously confirmed in live R4.4 testing.

---

## LEAD Q44-G-0132-05 | qubes-core-admin/qubes/vm/dispvm.py:600 | DispVM.is_preload_outdated ignores template firewall rules and tags, handing out preloaded disposables with stale permissive restrictions

- **Trust boundary & call chain:** `guest (untrusted content in preloaded DispVM) -> NetVM / external network / qrexec peer targets` (stale firewall & qrexec-policy tag enforcement).
  - `admin.vm.CreateDisposable` (`qubes/api/admin.py:1780`) -> `DispVM.from_appvm` (`dispvm.py:990`) -> `DVMTemplateMixin.request_preload` (`qubes/vm/mix/dvmtemplate.py:771`) -> `DispVM.is_preload_outdated` (`dispvm.py:600-638`).
  - Also called from `DVMTemplateMixin.refresh_outdated_preload` (`dvmtemplate.py:738`), which has no event handlers for `firewall-changed` or `domain-tag-add`/`domain-tag-delete` on the disposable template.
- **Attacker control, vulnerable code, and failure mode:**
  - Untrusted files, links, or code opened in a disposable control network requests and qrexec calls originating from that disposable.
  - Vulnerable code (`qubes-core-admin/qubes/vm/dispvm.py:600-638`):
    ```python
    def is_preload_outdated(self) -> dict:
        differed: dict[str, list] = {}
        if not self.is_preload:
            return differed

        appvm = qubes.vm.qubesvm.get_active_template(self)
        if self.volumes["private"].size != appvm.volumes["private"].size:
            differed["volumes_size"] = ["private"]
            return differed

        if self.has_ephemeral_storage != bool(
            appvm.features.get("ephemeral-storage", False)
        ):
            differed["features"] = ["ephemeral-storage"]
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
  - `is_preload_outdated()` checks only private volume size, `appvm.features.get("ephemeral-storage")`, `vol.is_outdated()`, and non-ignored properties. It never compares `self.firewall != appvm.firewall` or `self.tags` vs `appvm.tags` (nor template features other than `ephemeral-storage`, nor `default_dispvm`, which is listed in `PRELOAD_OUTDATED_IGNORED_PROPERTIES` at line 38). When an administrator tightens firewall rules or updates qrexec-policy tags on a disposable template while preloaded disposables are waiting, `is_preload_outdated()` returns `{}` and `request_preload()` hands out the waiting disposable carrying the old permissive firewall rules and old tags.
- **Preconditions & unverified assumptions:**
  - Preloading is enabled on the disposable template (enabled by default for `default_dispvm` on systems with ~15 GiB+ RAM), and the administrator tightens the disposable template's firewall rules or tags while one or more preloaded disposables are waiting in the queue.
- **Decisive verification observation:**
  - With a preloaded disposable waiting on `dvm-tpl`, set `dvm-tpl`'s firewall to `drop` (or remove a policy-granting tag from `dvm-tpl`), request a disposable via `qvm-run --dispvm=dvm-tpl`, and observe that `is_preload_outdated()` returns `{}` and the waiting disposable is handed out with the old `accept` firewall / old tag still active.
- **Duplicate check:**
  - **Already reported (still unfixed in `r44`).** Matches `history.tsv` entries `QubesOS/qubes-issues#11372`, open PR `QubesOS/qubes-core-admin#1015`, `ADV:01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall`, `ADV:49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix`, and `ref/tracker/proofs/QubesOS__qubes-core-admin__preload-keeps-old-features`.
- **`r43` status:**
  - **Present in `r43`** at `r43/qubes-core-admin/qubes/vm/dispvm.py:450-481` (same missing firewall/tag/feature checks).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/dispvm.py:DispVM.is_preload_outdated` and `qubesidx.py query --tree r44 "preloaded disposable outdated firewall tags features ephemeral-storage template"`: checked `DVMTemplateMixin.on_dvmtemplate_property_changed` (`dvmtemplate.py:171`), `DVMTemplateMixin.refresh_outdated_preload` (`dvmtemplate.py:725`), `DVMTemplateMixin.request_preload` (`dvmtemplate.py:757`). Confirmed `DVMTemplateMixin` also lacks `firewall-changed` and tag-change handlers to trigger `refresh_outdated_preload()`.
- **Confidence:** `high` — verified directly in `dispvm.py:600-638` and previously live-reproduced on Qubes OS 4.3.2.

---

## LEAD Q44-G-0132-06 | qubes-core-admin/qubes/vm/dispvm.py:615 | DispVM.is_preload_outdated misses TemplateVM-inherited ephemeral-storage and deferred TemplateVM root-source switches

- **Trust boundary & call chain:** `forensic / disk-persistence adversary (or guest on outdated TemplateVM) vs user expecting ephemeral-storage / updated TemplateVM on preloaded DispVM`.
  - `admin.vm.CreateDisposable` (`qubes/api/admin.py:1780`) -> `DispVM.from_appvm` (`dispvm.py:990`) -> `DVMTemplateMixin.request_preload` (`qubes/vm/mix/dvmtemplate.py:771`) -> `DispVM.is_preload_outdated` (`dispvm.py:615-637`).
  - Contrast with `DispVM._update_ephemeral_storage` (`dispvm.py:506`) which uses `self.features.check_with_template("ephemeral-storage", False)`.
  - Deferred TemplateVM switch path: `dvm-tpl` running with `active_template = tpl-old` and pending `template = tpl-new` -> `dvm-tpl` shuts down -> `AppVM.on_domain_shutdown` (`qubes/vm/appvm.py:186-190`) -> `apply_deferred_template` (`appvm.py:79-100`) -> `template_changed_update_storage_tree` (`appvm.py:56` skips paused/running preloaded `disp1`, leaving `disp1.volumes["root"].source == tpl-old.volumes["root"]`) -> `DVMTemplateMixin.on_dvmtemplate_domain_shutdown` (`dvmtemplate.py:163-169`) -> `refresh_outdated_preload()` -> `disp1.is_preload_outdated()`.
- **Attacker control, vulnerable code, and failure mode:**
  - Vulnerable code (`qubes-core-admin/qubes/vm/dispvm.py:615-637`):
    ```python
        if self.has_ephemeral_storage != bool(
            appvm.features.get("ephemeral-storage", False)
        ):
            differed["features"] = ["ephemeral-storage"]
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
    ```
  - **Bug 1 (`ephemeral-storage` inheritance mismatch):** `_update_ephemeral_storage()` (`dispvm.py:506`) reads `ephemeral-storage` recursively via `self.features.check_with_template("ephemeral-storage", False)` (inheriting from `TemplateVM` if set there), whereas `is_preload_outdated()` (`dispvm.py:615-617`) checks only `appvm.features.get("ephemeral-storage", False)` (and `TemplateVM` has no `domain-feature-set:ephemeral-storage` handler to refresh preloaded disposables). Consequently:
    - If an admin sets `ephemeral-storage=1` on a `TemplateVM` (to force all disposables of that template to keep writes off persistent/unencrypted storage), waiting preloaded disposables have `has_ephemeral_storage == False` and `appvm.features.get(...) == False`, so `is_preload_outdated()` returns `{}` and hands out a non-ephemeral disposable whose writes land unencrypted on disk (defeating the security goal of `ephemeral-storage`).
    - Conversely, once `ephemeral-storage=1` is set on the `TemplateVM`, every newly preloaded disposable gets `has_ephemeral_storage == True` from `_update_ephemeral_storage()`, and `is_preload_outdated()` evaluates `True != False`, discarding every preloaded disposable on every request.
  - **Bug 2 (deferred TemplateVM switch root-source drift):** When a running disposable template has its `template` switched from `tpl-old` to `tpl-new`, `DVMTemplateMixin.__on_property_set_template` (`dvmtemplate.py:505`) skips purging preloads because `self.is_running()` is `True`. When `dvm-tpl` later shuts down, `template_changed_update_storage_tree` (`appvm.py:56`) skips paused preloaded disposables, so `disp1.volumes["root"].source` remains `tpl-old.volumes["root"]`. Because `vol.is_outdated()` compares `disp1`'s snapshot only against its OWN `vol.source` (`tpl-old`, which did not change), and `"template"`/`"active_template"` are in `PRELOAD_OUTDATED_IGNORED_PROPERTIES` (`dispvm.py:35,54`), `is_preload_outdated()` fails to compare `self.volumes["root"].source != appvm.volumes["root"].source`. On `file` pools (`file.py:293`, where `is_outdated()` always returns `False`) or whenever `dvm-tpl`'s `private` volume did not commit a new origin (e.g. `snapshots_disabled` or `qubesd` reload applying deferred template at `domain-load`), `is_preload_outdated()` returns `{}` and hands out a preloaded disposable running the old `TemplateVM` rootfs.
- **Preconditions & unverified assumptions:**
  - Bug 1 requires preloading enabled and `ephemeral-storage=1` set on the `TemplateVM` rather than on each `dvm-tpl` AppVM directly (note `DispVM.__init__:417` also checks `template.features.get` rather than `check_with_template`, though `_update_ephemeral_storage` overrides it at `start()`). Bug 2 requires preloading enabled, a deferred `template` switch on a running `dvm-tpl`, and a storage pool/config where `private.is_outdated()` is `False` (such as `file` pool or `snapshots_disabled`, or `apply_deferred_template` running on `domain-load`).
- **Decisive verification observation:**
  - For Bug 1: With a preloaded disposable waiting on `dvm-tpl` (based on `tpl` with `supported-feature.ephemeral-storage=1`), set `tpl.features["ephemeral-storage"] = True`, then check `dispvm.is_preload_outdated()` -> returns `{}` (should report `{"features": ["ephemeral-storage"]}`), and requesting a disposable hands out `dispvm` with `has_ephemeral_storage == False`. Then preload a fresh disposable while `tpl.features["ephemeral-storage"] = True` and check `dispvm2.is_preload_outdated()` -> returns `{"features": ["ephemeral-storage"]}` despite matching the template.
  - For Bug 2: On a `file` pool (or with `private` non-outdated), switch `dvm-tpl.template` while `dvm-tpl` is running and `disp1` is preloaded, shut down `dvm-tpl`, and observe `disp1.is_preload_outdated()` returning `{}` while `disp1.volumes["root"].source != dvm-tpl.volumes["root"].source`.
- **Duplicate check:**
  - **NEW.** Searched `history.tsv` and `ref/tracker/` for `ephemeral-storage` and `is_preload_outdated`: zero matches; `ephemeral-storage` is a new `r44` feature.
- **`r43` status:**
  - **Not in `r43`** (`r43` does not have `ephemeral-storage` or deferred `active_template` changes).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/dispvm.py:DispVM.is_preload_outdated` and `qubesidx.py query --tree r44 "preloaded disposable outdated firewall tags features ephemeral-storage template"`: checked `DVMTemplateMixin.on_feature_set_ephemeral_storage` (`dvmtemplate.py:357`), `DispVM._update_ephemeral_storage` (`dispvm.py:498`), `DispVM.on_feature_pre_set_ephemeral_storage` (`dispvm.py:882`), `TemplateVM` (`templatevm.py:111-160`, confirmed no `ephemeral-storage` feature handler). Also checked `DispVM.__init__:417` which likewise uses `template.features.get("ephemeral-storage", False)` instead of `check_with_template`.
- **Confidence:** `high` for Bug 1 (`ephemeral-storage` `features.get` vs `check_with_template` inconsistency verified directly in source); `medium` for Bug 2 (masked on default `lvm_thin`/`reflink` pools when `dvm-tpl` shuts down normally and commits `private`, making `private.is_outdated()` return `True`, but exposed on `file` pools or `snapshots_disabled` / `domain-load` deferred apply).

---

## LEAD Q44-G-0132-07 | qubes-core-admin/qubes/vm/dispvm.py:664 | DispVM.wait_operational_preload buffers unbounded guest RPC output via run_service_for_stdio and leaks qrexec-client on timeout/cancellation

- **Trust boundary & call chain:** `guest (compromised disposable template / preloaded DispVM) -> dom0 (qubesd OOM crash / persistent DoS & process leak)`.
  - Preload startup path: `DVMTemplateMixin.on_domain_preload_dispvm_used` (`qubes/vm/mix/dvmtemplate.py:597`) -> `DispVM.from_appvm(..., preload=True)` (`dispvm.py:995`) -> `DispVM.gen_disposable` (`dispvm.py:1042`) -> `DispVM.start` (`dispvm.py:1205`) -> `QubesVM.start` (`qubes/vm/qubesvm.py:1735`) -> `domain-start` -> `DispVM.on_domain_started_dispvm` (`dispvm.py:721`) -> `DispVM.wait_operational_preload` (`dispvm.py:663-668`) -> `QubesVM.run_service_for_stdio` (`qubes/vm/qubesvm.py:2327-2356`) -> `asyncio.subprocess.Process.communicate()` (`qubesvm.py:2349`).
- **Attacker control, vulnerable code, and failure mode:**
  - In Qubes OS, a disposable template is an `AppVM` (untrusted by dom0), and `qrexec-agent` resolves RPC services from `/usr/local/etc/qubes-rpc` (stored on the AppVM's persistent `private` volume `/rw/usrlocal/etc/qubes-rpc/`) before `/etc/qubes-rpc` (`qubes-core-qrexec/libqrexec/qrexec.h:188`). A compromised disposable template (e.g., compromised while customizing it or an AppVM with `template_for_dispvms=True` and preloading enabled), or a preloaded disposable compromised during boot before `WaitForRunningSystem`/`WaitForSession` completes, controls the stdout and stderr streams of `qubes.WaitForRunningSystem` and `qubes.WaitForSession`.
  - Vulnerable code (`qubes-core-admin/qubes/vm/dispvm.py:663-668, 688-694`):
    ```python
            await asyncio.wait_for(
                self.run_service_for_stdio(
                    service,
                    stderr=subprocess.STDOUT,
                ),
                timeout=timeout,
            )
    ...
        except subprocess.CalledProcessError as e:
            raise qubes.exc.QubesException(
                "Error on call to '%s' during preload startup: %s"
                % (
                    service,
                    qubes.utils.sanitize_stderr_for_log(e.stdout),
                )
            )
    ```
  - `QubesVM.run_service_for_stdio` (`qubes/vm/qubesvm.py:2340-2355`):
    ```python
        kwargs.setdefault("stdin", subprocess.PIPE)
        kwargs.setdefault("stdout", subprocess.PIPE)
        kwargs.setdefault("stderr", subprocess.PIPE)
        ...
        p = await self.run_service(*args, **kwargs)
        stdouterr = await p.communicate(input=input)
    ```
  - **Failure mode 1 (unbounded dom0 `qubesd` RAM exhaustion — `r44` regression):** Unlike `r43`, which passed `stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL` (`r43/qubes-core-admin/qubes/vm/dispvm.py:509-510`), `r44` redirects `stderr=subprocess.STDOUT` into `stdout=subprocess.PIPE` and buffers the ENTIRE stream in `qubesd`'s Python process via `p.communicate()` with no byte limit. Even though `dispvm.py:663` discards output on success and `sanitize_stderr_for_log` (`qubes/utils.py:380`) truncates `e.stdout` to 4096 bytes on error, that truncation happens only *after* `p.communicate()` finishes reading all bytes. By streaming continuous output over vchan within the 60-second `qrexec_timeout` window, an untrusted guest can consume gigabytes of RAM in dom0 (where dom0 memory is typically ~4 GiB) and trigger OOM-kill of `qubesd` (or dom0 instability).
  - **Failure mode 2 (subprocess leak on timeout or early-request cancellation):** When `asyncio.wait_for(..., timeout=timeout)` expires or `on_domain_started_dispvm` (`dispvm.py:739`) cancels `wait_operational_preload` because the preloaded disposable was requested early, `QubesVM.run_service_for_stdio` (`qubesvm.py:2349`) does not catch `asyncio.CancelledError` or terminate/kill `p`, leaking the `qrexec-client` subprocess in dom0 until the guest exits or closes the service.
- **Preconditions & unverified assumptions:**
  - Preloading must be enabled on a disposable template that is compromised (or whose preloaded disposable is compromised before `qubes.WaitForRunningSystem`/`qubes.WaitForSession` exits). Availability/DoS impact only (dom0 `qubesd` OOM); Qubes XSA policy typically treats guest->dom0 availability DoS as lower severity than confidentiality/integrity breaks, though `qubesd` OOM affects all qubes on the host.
- **Decisive verification observation:**
  - In a disposable template with `preload-dispvm-max=1`, configure `/rw/usrlocal/etc/qubes-rpc/qubes.WaitForRunningSystem` to emit a large bounded test volume (e.g., 256 MiB of bytes) before exiting non-zero (or sleeping until timeout). Trigger preloading and measure dom0 `qubesd` RSS growth during `wait_operational_preload`: observe `qubesd` RSS growing linearly with guest output (instead of staying capped at ~4 KiB) and observe orphaned `qrexec-client` processes remaining after `asyncio.wait_for` timeout or early-request cancellation.
- **Duplicate check:**
  - **NEW.** Searched `history.tsv` and `ref/tracker/` for `run_service_for_stdio`, `WaitForRunningSystem`, `wait_operational_preload`, and `qubesd` OOM: not previously reported or tracked.
- **`r43` status:**
  - **Regression introduced in `r44`** for unbounded stdio buffering: `r43/qubes-core-admin/qubes/vm/dispvm.py:507-511` passed `stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL`, so `r43` is NOT vulnerable to OOM via `wait_operational_preload` (though `r43`'s `QubesVM.run_service_for_stdio` shares the subprocess-leak-on-cancellation issue).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/dispvm.py:DispVM.wait_operational_preload` and `qubesidx.py query --tree r44 "run_service_for_stdio communicate unbounded stdout stderr guest qrexec timeout cancel"`: checked `QubesVM.run_service_for_stdio` (`qubes/vm/qubesvm.py:2327`), `AdminVM.run_service_for_stdio` (`qubes/vm/adminvm.py:391`), and all non-test callers in `qubes-core-admin`:
    - **Sibling unbounded callers found** (all call `run_service_for_stdio` on untrusted guests without `DEVNULL` or byte caps): `qubes/vm/qubesvm.py:2155` (`qubes.SuspendPre`), `qubes/vm/qubesvm.py:2213` (`qubes.SuspendPost`), `qubes/vm/mix/net.py:391` (`qubes.WaitForNetworkUplink`), `qubes/storage/__init__.py:714` (`qubes.ResizeDisk`), `qubes/ext/pci.py:516` (`qubes.DetachPciDevice`).
    - **Safe caller contrast:** `qubes/ext/audio.py:109` (`qubes.SetAudioVM`) explicitly passes `stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL`.
- **Confidence:** `medium` — the unbounded dom0 memory allocation and `r44` regression from `DEVNULL` are 100% confirmed in source (`dispvm.py:664-667`, `qubesvm.py:2340-2355`), rated `medium` overall because exploitation requires a compromised disposable template (or boot-time preloaded dispvm compromise) and results in dom0 availability DoS (`qubesd` OOM) rather than code execution or data exfiltration.
