# Findings: Chunk Q43-D-0059

## LEAD Q43-D-0059-01 | qubes-core-admin/qubes/ext/gui.py:181 | Missing property-reset:default_guivm handler leaves stale guivm-* policy tags on all default-GuiVM qubes

- **Trust boundary & call chain**:
  - Boundary: `GuiVM (sys-gui / sys-gui-gpu / sys-gui-vnc) -> dom0 / dom0-displayed qubes`.
  - Call chain (reset path): `admin.property.Reset+default_guivm` (`qubes-core-admin/qubes/api/admin.py:357-371`) -> `delattr(dest, "default_guivm")` -> `property.__delete__` (`qubes-core-admin/qubes/__init__.py:312-343`) -> fires `property-reset:default_guivm` (never `property-set:default_guivm`) -> `self.app.save()` (`admin.py:371`).
  - Call chain (delete path): `Qubes.on_domain_deleted` (`qubes-core-admin/qubes/app.py:1698-1711`) -> `delattr(self, "default_guivm")` -> fires `property-reset:default_guivm` -> no handler in `qubes-core-admin/qubes/ext/gui.py:181-192`.
  - Policy enforcement consumer: `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:246-259` (`tag = "guivm-" + remote_domain`), Admin API `admin-local-rwx` / `admin-local-ro` rules targeting `@tag:guivm-<guivm>` (`qubes-mgmt-salt-dom0-virtual-machines/qvm/template-gui.jinja`), and `SystemInfoCache` (`qubes-core-admin/qubes/api/internal.py:36-109`, which only invalidates on per-VM `property-set:guivm` / `property-reset:guivm` / `domain-tag-*`).

- **Attacker control, vulnerable code, and failure mechanism**:
  - Vulnerable code (`qubes-core-admin/qubes/ext/gui.py:181-192`):
    ```python
    @qubes.ext.handler("property-set:default_guivm", system=True)
    def on_property_set_default_guivm(
        self, app, event, name, newvalue, oldvalue=None
    ):
        for vm in app.domains:
            if hasattr(vm, "guivm") and vm.property_is_default("guivm"):
                vm.fire_event(
                    "property-set:guivm",
                    name="guivm",
                    newvalue=newvalue,
                    oldvalue=oldvalue,
                )
    ```
  - Every other global default property handler in `qubes/app.py` subscribes to both `property-set:*` and `property-reset:*` (`app.py:1721` `clockvm`, `app.py:1754` `default_netvm`, `app.py:1769` `default_dispvm`). `GUI.on_property_set_default_guivm` subscribes only to `property-set:default_guivm`.
  - When an administrator resets `default_guivm` back to the system default (`dom0`, `qubes/app.py:837-843`) via `qubes-prefs -D default_guivm` (`admin.property.Reset+default_guivm`) or removes the default GuiVM (`app.py:1711`), `property-reset:default_guivm` fires with no listener in `gui.py`.
  - For every qube whose `guivm` property is at default (`vm.property_is_default("guivm") == True`), `vm.guivm` immediately resolves to `dom0` (so `qvm-prefs <vm> guivm` displays `D dom0` and newly started VMs display in `dom0`), but `vm.tags` retains `guivm-<old_guivm>` (and lacks `guivm-dom0`), `admin.py:371` persists the stale tags to `qubes.xml`, and `SystemInfoCache` is not invalidated.
  - A compromised or retired GuiVM (`sys-gui`) therefore retains full `@tag:guivm-sys-gui` Admin API and qrexec privileges (including `admin-local-rwx` property/feature/device/volume/firewall modification and `policy.EvaluateSimple` authorization) over every dom0-displayed default-GuiVM qube until `qubesd` restarts. On the delete path (`app.py:1711`), if a qube with the same name (`sys-gui`) is later created, it inherits access to all qubes still carrying the stale `guivm-sys-gui` tag.

- **Preconditions & unverified assumptions**:
  - Requires an opt-in GuiVM setup (`sys-gui` / `sys-gui-gpu` / `sys-gui-vnc`) where `default_guivm` was set to that GuiVM and subsequently reset to default (`qubes-prefs -D default_guivm` / `admin.property.Reset+default_guivm`) or the GuiVM was deleted without restarting `qubesd`.
  - Not a default-installation bug (default Qubes OS uses `dom0` as `default_guivm`). No unverified code assumptions: verified `qubes/__init__.py:312-345`, `qubes/api/admin.py:357-371`, `qubes/app.py:837-843,1698-1711`, and `qubes/api/internal.py:36-109`.

- **Decisive verification observation**:
  - Set `app.default_guivm` to a GuiVM `test-gui`, confirm default-GuiVM qube `work` has tag `guivm-test-gui` and `test-gui` is allowed `admin.vm.List` on `work`. Reset `default_guivm` via `admin.property.Reset+default_guivm` (equivalent to `qubes-prefs -D default_guivm`). Observe that `work.guivm` is now `dom0`, yet `work.tags` still contains `guivm-test-gui` (and lacks `guivm-dom0`), `qubes.xml` persists `guivm-test-gui`, `SystemInfoCache` still reports `guivm-test-gui` (and `guivm: test-gui` until cache invalidation), and `test-gui`'s Admin API / `policy.EvaluateSimple` calls targeting `work` are still allowed.

- **Duplicate check**:
  - **New**. Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: not covered by `QubesOS/qubes-issues#11371`, `QubesOS/qubes-core-admin#1014` (only handles `clone-properties` on disposables), `ADV:49`, `ADV:84` (Salt policy revert), `ADV:89`, or `ADV:92`.

- **Parity in `r44`**:
  - **Same vulnerable code in `r44`** at `qubes-core-admin/qubes/ext/gui.py:132-143` (identical single-event handler `@qubes.ext.handler("property-set:default_guivm", system=True)`).

- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/ext/gui.py:GUI.on_property_set_default_guivm` and `qubesidx.py query --tree r43|r44 "property-set default_guivm default_audiovm tag sync reset"`:
    - **Confirmed sibling variant**: `qubes-core-admin/qubes/ext/audio.py:147-158` (`AUDIO.on_property_set_default_audiovm`, identical in `r43` and `r44`) subscribes only to `property-set:default_audiovm` and omits `property-reset:default_audiovm`, leaving stale `audiovm-<old>` protected policy tags and stale `/qubes-audio-domain-xid` in running VMs' QubesDB when `default_audiovm` is reset to `dom0`.
    - Checked and clean: `qubes-core-admin/qubes/app.py:1721` (`clockvm`), `1753-1766` (`default_netvm`), `1768-1801` (`default_dispvm`) all handle both `property-set:*` and `property-reset:*`.

- **Confidence**:
  - **High**. Every event path, property reset mechanism, policy tag consumer, and cache invalidation path was directly verified in source on both `r43` and `r44`.

---

## LEAD Q43-D-0059-02 | qubes-core-admin/qubes/ext/gui.py:61 | Stale and extra guivm-* policy tags persist across clone_properties and domain-load

- **Trust boundary & call chain**:
  - Boundary: `GuiVM (sys-gui) -> dom0 / other-GuiVM / headless qubes (guivm=None)`.
  - Call chain A (disposable creation, known): `DispVM.from_appvm` (`qubes-core-admin/qubes/vm/dispvm.py:761`) / `DispVM.__init__` -> `BaseVM.__init__` fires `domain-init` -> `GUI.on_domain_init_load` (`gui.py:61-65`) adds `guivm-<app.default_guivm>` -> `PropertyHolder.clone_properties` (`qubes/__init__.py:793-818`) copies `guivm` via `_property_init` without firing `property-set:guivm` -> stale `guivm-<default_guivm>` tag remains alongside or instead of the cloned `guivm`.
  - Call chain B (`domain-load` startup / `qubesd` restart, **new gap**): `Qubes.load` -> fires `domain-load` -> `GUI.on_domain_init_load` (`gui.py:61-65`) checks only `if getattr(vm, "guivm", None): if "guivm-" + vm.guivm.name not in vm.tags:`.

- **Attacker control, vulnerable code, and failure mechanism**:
  - Vulnerable code (`qubes-core-admin/qubes/ext/gui.py:61-65`):
    ```python
    @qubes.ext.handler("domain-init", "domain-load")
    def on_domain_init_load(self, vm, event):
        if getattr(vm, "guivm", None):
            if "guivm-" + vm.guivm.name not in vm.tags:
                self.on_property_set(vm, event, name="guivm", newvalue=vm.guivm)
    ```
  - Two distinct failure modes allow stale `guivm-*` protected policy tags to survive:
    1. **Missing `clone-properties` synchronization** (known `QubesOS/qubes-issues#11371` / PR `#1014`, unfixed in `r43` and `r44`): a named or unnamed disposable whose template sets `guivm=dom0` or `guivm=None` while `app.default_guivm=sys-gui` inherits `guivm-sys-gui` on `domain-init` and keeps it after `clone_properties()`, granting `sys-gui` `@tag:guivm-sys-gui` policy access to disposables outside its scope.
    2. **Incomplete `domain-load` sanitization (new gap, not fixed by PR `#1014`)**:
       - If `vm.guivm` is `None` (e.g., headless qube, named disposable with `guivm=None` saved to `qubes.xml`, or VM loaded after `default_guivm=None`), `if getattr(vm, "guivm", None):` is `False`, so `on_property_set` is skipped and any stale `guivm-<old>` tag in `vm.tags` persists permanently across `qubesd` restarts and reboots.
       - If `vm.guivm` is `dom0` (or another GuiVM) and `vm.tags` contains **both** `guivm-dom0` and a stale `guivm-sys-gui` (for example, any named disposable created under case 3 of PR `#1014` before upgrading, or a VM saved with multiple `guivm-*` tags), `"guivm-" + vm.guivm.name not in vm.tags` is `False`, so `on_property_set` is never called and the rogue `guivm-sys-gui` tag survives `qubesd` restarts permanently.

- **Preconditions & unverified assumptions**:
  - Mode 1: opt-in `default_guivm=sys-gui` (or any `@tag:guivm-*` policy) with a disposable template whose `guivm` differs from `default_guivm` (e.g. `dom0` or `None`).
  - Mode 2: any qube saved in `qubes.xml` with `guivm=None` and a stale `guivm-*` tag, or with multiple `guivm-*` tags (directly produced by Mode 1 for named disposables or by `LEAD Q43-D-0059-01` when `default_guivm` was `None`).

- **Decisive verification observation**:
  - Create a named disposable from a template with `guivm=None` while `default_guivm=test-gui` (or set `vm.tags` to `{"guivm-dom0", "guivm-test-gui"}` on a qube with `guivm=dom0`), save `qubes.xml`, and reload `Qubes()` (`domain-load`). Observe that `guivm-test-gui` remains in `vm.tags` after `domain-load` completes and continues matching `@tag:guivm-test-gui` policy rules.

- **Duplicate check**:
  - **Partially duplicate / partially new**.
  - Mode 1 (`clone-properties` on disposables): **already reported** as `QubesOS/qubes-issues#11371`, `ADV:49`, and open PR `QubesOS/qubes-core-admin#1014` (unfixed in `r43` and `r44`).
  - Mode 2 (`on_domain_init_load` failing to strip stale `guivm-*` tags when `vm.guivm is None` or when multiple `guivm-*` tags coexist): **new** — verified in `/srv/lanes/qubeswave/ref/tracker/work/RESUBMIT-V3-core-admin-3/PR-1014/final-1014.patch` that PR `#1014` only adds `on_clone_properties` and does not modify `on_domain_init_load`.

- **Parity in `r44`**:
  - **Same vulnerable code in `r44`** at `qubes-core-admin/qubes/ext/gui.py:170-176` (`guivm = getattr(vm, "guivm", None); if not guivm: return; if "guivm-" + guivm.name not in vm.tags: ...`), and `r44` also lacks `on_clone_properties`.

- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/ext/gui.py:GUI.on_domain_init_load` and `qubesidx.py query --tree r43 "tags.add guivm- audiovm- relayvm- domain-init domain-load"`:
    - **Confirmed sibling variants**:
      - `qubes-core-admin/qubes/ext/audio.py:87-93` (`AUDIO.on_domain_init_load`, identical in `r43` and `r44`): skips cleanup when `vm.audiovm is None` or when `audiovm-<current>` coexists with an extra `audiovm-<other>` tag.
      - `qubes-core-admin/qubes/ext/relay.py:26-32` (`Relay.on_domain_init_load`, identical in `r43` and `r44`): skips cleanup when `vm.relayvm is None` or when `relayvm-<current>` coexists with an extra `relayvm-<other>` tag.

- **Confidence**:
  - **High**. Both failure paths are directly visible in lines 61–65 (`r43`) and 170–176 (`r44`), and PR `#1014`'s diff confirms Mode 2 was not addressed.

---

## LEAD Q43-D-0059-03 | qubes-core-admin/qubes/ext/gui.py:238 | Unprotected set-created-guivm feature bypasses guivm policy, mutates running preloaded disposables, and leaks ghost VMs on invalid domain

- **Trust boundary & call chain**:
  - Boundary: `GuiVM / delegated management VM -> dom0 / another GuiVM`.
  - Call chain 1 (policy bypass & ghost VM): creator VM calls `admin.vm.feature.Set+set-created-guivm` on itself (`qubes/api/admin.py:1176-1193`; `qubes/ext/admin.py:62-74` checks `PROHIBITED_FEATURES`, which omits `set-created-guivm`) -> creator VM calls `admin.vm.Create.<Class>` (`qubes/api/admin.py:1310-1319`) -> `vm = self.app.add_new_vm(...)` -> `vm.tags.add("created-by-" + str(self.src))` (`admin.py:1312`, outside `try/except`) -> `GUI.set_guivm_on_created_by` (`qubes/ext/gui.py:238-247`) -> `guivm = vm.app.domains[created_by.features["set-created-guivm"]]` -> `vm.guivm = guivm`.
  - Call chain 2 (running preloaded disposable mutation): creator VM calls `admin.vm.CreateDisposable` (`qubes/api/admin.py:1322-1355`) -> `dispvm = await DispVM.from_appvm(appvm)` (`admin.py:1349`, returns an already-running preloaded disposable) -> `dispvm.tags.add("created-by-" + str(self.src))` (`admin.py:1351`) -> `GUI.set_guivm_on_created_by` (`gui.py:247`) sets `dispvm.guivm = guivm` on the running disposable without updating QubesDB `/qubes-gui-domain-xid`.

- **Attacker control, vulnerable code, and failure mechanism**:
  - Vulnerable code (`qubes-core-admin/qubes/ext/gui.py:238-247`):
    ```python
    @qubes.ext.handler("domain-tag-add:created-by-*")
    def set_guivm_on_created_by(self, vm, event, tag, **kwargs):
        """Set GuiVM based on 'tag-created-vm-with' and 'set-created-guivm'
        features
        """
        # pylint: disable=unused-argument
        created_by = vm.app.domains[tag.partition("created-by-")[2]]
        if created_by.features.get("set-created-guivm", None):
            guivm = vm.app.domains[created_by.features["set-created-guivm"]]
            vm.guivm = guivm
    ```
  - `qubes/ext/admin.py:30-35` defines `PROHIBITED_FEATURES = ["deferred-netvm-original", "preload-dispvm", "preload-dispvm-completed", "preload-dispvm-in-progress"]` and `PROTECTED_TAG_PREFIXES = ("created-by-", "guivm-", "audiovm-", "relayvm-")` (`ext/admin.py:48`). Neither `set-created-guivm` nor `tag-created-vm-with` is in `PROHIBITED_FEATURES`.
  - In shipped GuiVM setups (`qubes-mgmt-salt-dom0-virtual-machines/qvm/template-gui.jinja`, documented in `ADV:92`), `admin-local-rwx` (which includes `admin.vm.feature.Set` and `admin.vm.feature.Remove`) is granted to `sys-gui` for **itself** as well as its displayed qubes. Any creator VM granted `admin.vm.feature.Set` on itself (or whose `set-created-guivm` feature is editable by a GuiVM managing it) plus `admin.vm.Create.*` or `admin.vm.CreateDisposable` can overwrite or remove its own `set-created-guivm` feature (e.g., setting `set-created-guivm = dom0` or another GuiVM `sys-gui-2`).
  - Because `set_guivm_on_created_by` assigns `vm.guivm = guivm` directly inside dom0 with no `admin-permission:admin.vm.property.Set` evaluation, newly created VMs or disposables are assigned to `dom0` (or another GuiVM) with tag `guivm-dom0` even when qrexec policy forbids the creator from calling `admin.vm.property.Set+guivm` or dom0 pinned `set-created-guivm` to confine that creator to its own GuiVM.
  - Second, if `created_by` sets `set-created-guivm` to a nonexistent VM name (or a VM creating a `guivm` loop), `gui.py:246-247` raises an uncaught `KeyError` / `QubesValueError` during `admin.py:1312` before the `try/except` rollback at `admin.py:1314-1319`, leaving an uninitialized ghost VM in `app.domains` without disk volumes.
  - Third, when `admin.vm.CreateDisposable` returns an already-running preloaded disposable (`admin.py:1349`), `set_guivm_on_created_by` mutates `dispvm.guivm` and swaps its `guivm-*` tag in memory while the running disposable's GUI agent and `/qubes-gui-domain-xid` remain bound to the original GuiVM.

- **Preconditions & unverified assumptions**:
  - Policy bypass requires an opt-in multi-GuiVM or delegated management VM setup where the creator VM has `admin.vm.feature.Set` on itself AND `admin.vm.Create.*` or `admin.vm.CreateDisposable`, while being restricted from assigning VMs to `dom0` / another GuiVM via `admin.vm.property.Set+guivm`. (Under the default `sys-gui` Salt pillar `admin-global-permissions: rwx`, `sys-gui` already has full global admin rights by design; the boundary matters in restricted/delegated GuiVM or management-VM policies.)
  - Ghost-VM leak requires `admin.vm.Create.*` plus an invalid or deleted domain name in `set-created-guivm`.
  - Preloaded-disposable mismatch requires `preload-dispvm-max > 0` on a disposable template whose `guivm` differs from the caller's `set-created-guivm`.

- **Decisive verification observation**:
  - Configure a creator VM `mgmt` with `mgmt.features["set-created-guivm"] = "sys-gui"`, policy allowing `admin.vm.feature.Set` on `mgmt` itself and `admin.vm.Create.AppVM` on `dom0`, and policy denying `admin.vm.property.Set+guivm`. From `mgmt`, call `admin.vm.feature.Set+set-created-guivm` targeting `mgmt` with payload `dom0`, then call `admin.vm.Create.AppVM`. Observe the new VM has `guivm == dom0` and tag `guivm-dom0` despite `admin.vm.property.Set+guivm` being denied. Repeat with payload `nonexistent` and observe `KeyError` leaving the new VM name registered in `app.domains` without disk volumes.

- **Duplicate check**:
  - **New** for `set-created-guivm` missing from `PROHIBITED_FEATURES`, `guivm` policy bypass, and running preloaded-disposable mutation (verified absent from `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`).
  - Note: the `admin.py:1312` `try/except` rollback ordering was previously patched in tracker `patches/qubes-core-admin.patch` (not yet upstreamed into `r43` or `r44`).

- **Parity in `r44`**:
  - **Same vulnerable code in `r44`**: `qubes-core-admin/qubes/ext/gui.py:210-218` (`set_guivm_on_created_by`), `qubes-core-admin/qubes/ext/admin.py:30-35` (`PROHIBITED_FEATURES` still omits `set-created-guivm`), and `qubes-core-admin/qubes/api/admin.py:1734,1782` (`created-by-` still outside `try/except` and after `DispVM.from_appvm`).

- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/ext/gui.py:GUI.set_guivm_on_created_by` and `qubesidx.py query --tree r43 "domain-tag-add created-by feature tag-created-vm-with set-created-guivm"`:
    - **Confirmed sibling variant**: `qubes-core-admin/qubes/ext/admin.py:194-201` (`r44`: `227-234`, `AdminExtension.on_tag_add`) reads `created_by.features.get("tag-created-vm-with", "")` (also omitted from `PROHIBITED_FEATURES`) and calls `vm.tags.add(tag_with_single)` directly without enforcing `PROTECTED_TAG_PREFIXES` (`created-by-`, `guivm-`, `audiovm-`, `relayvm-`), enabling injection of arbitrary protected tags onto created VMs/disposables.

- **Confidence**:
  - **Medium**. Code path and missing `PROHIBITED_FEATURES` guard are 100% verified in `r43` and `r44`, while exploitation as a privilege boundary break requires an opt-in restricted/delegated creator policy where `admin.vm.feature.Set` is granted on the creator alongside `admin.vm.Create.*`/`CreateDisposable` without `admin.vm.property.Set+guivm`.

---

## LEAD Q43-D-0059-04 | qubes-core-admin/qubes/ext/gui.py:132 | Dotted GuiVM name passes property-pre-set:guivm then fails Tags.add in on_property_set and crashes qubesd on reload

- **Trust boundary & call chain**:
  - Boundary: `paranoid backup-restore VM (@tag:backup-restore-mgmt under shipped 85-admin-backup-restore.policy) or limited GuiVM (admin-local-rwx) -> dom0 qubesd` (persistent denial of service preventing `qubesd` startup).
  - Call chain: caller creates VM with dotted name (e.g. `gui.1`, allowed by `validate_name` at `qubes-core-admin/qubes/vm/__init__.py:79`: `\A[a-zA-Z][a-zA-Z0-9_.-]*\Z`) -> calls `admin.vm.property.Set+guivm` (`qubes/api/admin.py:297-319`) -> `property.__set__` (`qubes/__init__.py:280-310`) fires `property-pre-set:guivm` -> `GUI.on_property_pre_set` (`gui.py:84-90`) checks only `displays_itself` and passes -> `instance._property_init(self, value)` (`qubes/__init__.py:296`) mutates `vm.guivm = gui.1` in memory -> fires `property-set:guivm` -> `GUI.on_property_set` (`gui.py:132-143`) calls `subject.tags.add("guivm-gui.1")` -> `Tags.add` (`qubes/vm/__init__.py:178-182`, allows only `[A-Za-z0-9_-]`) raises `ValueError("Invalid character in tag")`.
  - Reload crash chain: any subsequent `self.app.save()` persists `vm.guivm = gui.1` to `qubes.xml` without the tag -> next `qubesd` startup fires `domain-load` -> `GUI.on_domain_init_load` (`gui.py:61-65`) -> `GUI.on_property_set` (`gui.py:143`) -> `ValueError` aborts `qubesd` startup.

- **Attacker control, vulnerable code, and failure mechanism**:
  - Vulnerable code (`qubes-core-admin/qubes/ext/gui.py:84-90,132-143`):
    ```python
    @qubes.ext.handler("property-pre-set:guivm")
    def on_property_pre_set(
        self, subject, event, name, newvalue, oldvalue=None
    ):
        # pylint: disable=unused-argument
        if self.displays_itself(subject, newvalue, subject.app.default_guivm):
            raise qubes.exc.QubesValueError("Loops in guivm are unsupported")
    ```
    ```python
    @qubes.ext.handler("property-set:guivm")
    def on_property_set(self, subject, event, name, newvalue, oldvalue=None):
        # Clean other 'guivm-XXX' tags.
        # gui-daemon can connect to only one domain
        tags_list = list(subject.tags)
        for tag in tags_list:
            if tag.startswith("guivm-"):
                subject.tags.remove(tag)

        if newvalue:
            guivm = "guivm-" + newvalue.name
            subject.tags.add(guivm)
    ```
  - Under shipped `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:5,17` (paranoid backup restore), `@tag:backup-restore-mgmt` is allowed `admin.vm.Create.AppVM` and `admin.vm.property.Set` on `@tag:backup-restore-in-progress`. Similarly, a limited GuiVM with `admin-local-rwx` can call `admin.vm.property.Set+guivm` on displayed qubes.
  - Because `on_property_pre_set` does not reject VM names containing `.`, `property.__set__` mutates `vm.guivm` in memory before `on_property_set` fails in `Tags.add` (`vm/__init__.py:182`). The failed RPC skips `admin.py:319 self.app.save()`, but the mutated `vm.guivm` remains in memory and is written to `qubes.xml` on the very next `app.save()` (such as the next restored property or tag). On the next `qubesd` restart, `on_domain_init_load` calls `on_property_set` and crashes `qubesd` during XML load until `qubes.xml` is repaired by hand.

- **Preconditions & unverified assumptions**:
  - Requires either a compromised paranoid backup-restore VM (`--paranoid-mode`, using default `85-admin-backup-restore.policy`), a limited GuiVM with `admin-local-rwx` (when a dotted-name VM exists), or a dom0 user setting a dotted-name VM as `guivm` / `default_guivm`, followed by any `app.save()` and a `qubesd` restart.

- **Decisive verification observation**:
  - Create VM `gui.1` and VM `client`, set `client.guivm = gui.1` (observe `ValueError: Invalid character in tag` while `client.guivm` remains `gui.1` in memory), invoke `app.save()`, then instantiate `qubes.Qubes()` to reload `qubes.xml`. Observe `Qubes()` startup fails with `ValueError: Invalid character in tag` inside `GUI.on_domain_init_load` -> `GUI.on_property_set`.

- **Duplicate check**:
  - **Already reported in tracker (unfixed upstream)**: exact duplicate of `ADV:11-LOW` (`ref/tracker/advisories/02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md`), patched locally in `ref/tracker/patches/qubes-core-admin.patch` (not yet submitted or merged upstream into `r43` or `r44`).

- **Parity in `r44`**:
  - **Same vulnerable code in `r44`**: `qubes-core-admin/qubes/ext/gui.py:66-72` (`on_property_pre_set` still lacks tag-charset check) and `114-130` (`on_property_set` still calls `subject.tags.add(guivm)` without catching `ValueError`).

- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/ext/gui.py:GUI.on_property_set` and `qubesidx.py query --tree r43 "subject.tags.add guivm- audiovm- relayvm- property-set"`:
    - **Confirmed sibling variants** (also covered by `ADV:11-LOW`):
      - `qubes-core-admin/qubes/ext/audio.py:56-66` (`AUDIO.set_tag_and_qubesdb_entry`, identical in `r43`/`r44`): calls `subject.tags.add("audiovm-" + newvalue.name)` with no `property-pre-set:audiovm` check.
      - `qubes-core-admin/qubes/ext/relay.py:49-60` (`Relay.on_property_set`, identical in `r43`/`r44`): calls `subject.tags.add("relayvm-" + newvalue.name)` with no `property-pre-set:relayvm` check.

- **Confidence**:
  - **High** for the bug mechanism (verified end-to-end across `validate_name`, `Tags.add`, `property.__set__`, and `on_domain_init_load`, and already confirmed by `ADV:11-LOW` unit tests); **low** for real-world security severity (requires paranoid backup restore or limited GuiVM + dotted VM name + subsequent save + restart; denial of service only).
