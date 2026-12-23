# Findings: Q43-D-0053 (`qubes-core-admin/qubes/api/admin.py:1-889`, r43)

## LEAD Q43-D-0053-01 | qubes-core-admin/qubes/api/admin.py:68 | Unfiltered `features-request` event forwarded to `admin.Events` listeners crashes dom0 `qvm-start-daemon`

- **Trust boundary & call chain:** `guest -> dom0` (any untrusted AppVM/DispVM/TemplateVM -> dom0 `qubesd` -> dom0 `qvm-start-daemon` and any `admin.Events` subscriber).
  1. Untrusted guest writes keys/values under `/features-request/` in its own QubesDB and invokes default-allowed `qubes.FeaturesRequest` (`qubes-core-admin/qubes-rpc-policy/90-default.policy:24`).
  2. `QubesMiscAPI.qubes_features_request` (`qubes-core-admin/qubes/api/misc.py:52-66`) reads all `/features-request/*` entries without a total size limit and fires `await self.src.fire_event_async("features-request", untrusted_features=untrusted_features)`.
  3. `Emitter._fire_event` (`qubes-core-admin/qubes/events.py:169`) invokes `QubesMgmtEventsDispatcher.vm_handler` (`qubes-core-admin/qubes/api/admin.py:68-85`), registered for every domain by `QubesAdminAPI.events` (`admin.py:1048-1055`).
  4. `vm_handler` does not exclude `features-request` and forwards `untrusted_features` to `QubesDaemonProtocol.send_event` (`qubes-core-admin/qubes/api/__init__.py:421-433`), which serializes `f"{k}\0{v}\0".encode("ascii")` over the `admin.Events` stream to dom0's `qvm-start-daemon` (and any GuiVM/manager listener).
- **Attacker control, vulnerable code, and failure mode:**
  Any unprivileged guest controls the number, names, and ASCII values of `/features-request/*` keys in its QubesDB.

  ```python
  # qubes-core-admin/qubes/api/admin.py:68-85
      def vm_handler(self, subject, event, **kwargs):
          # do not send internal events
          if event.startswith("admin-permission:"):
              return
          if event.startswith("device-get:"):
              return
          if event.startswith("device-list:"):
              return
          if event.startswith("device-list-attached:"):
              return
          if event in ("domain-is-fully-usable",):
              return

          if not list(
              qubes.api.apply_filters([(subject, event, kwargs)], self.filters)
          ):
              return
          self.send_event(subject, event, **kwargs)
  ```

  Because `features-request` is an internal request-dispatch event not excluded by `vm_handler`, the entire stringified `untrusted_features` dictionary is emitted as a single NUL-delimited event record on `admin.Events`. When its serialized size exceeds asyncio's default 64 KiB `StreamReader` limit, dom0's `qvm-start-daemon` (and other `qubesadmin` event listeners) terminates with `asyncio.LimitOverrunError`, causing newly started qubes to lack GUI daemons (persistent cross-boundary DoS in dom0). Additionally, `send_event` calls `.encode("ascii")` without catching `UnicodeEncodeError`, so non-ASCII characters in event kwargs (e.g. non-ASCII `/features-request/` keys or UTF-8 feature values in `domain-feature-set:*`) raise `UnicodeEncodeError` inside `Emitter._fire_event`.
- **Preconditions & unverified assumptions:** Default Qubes OS 4.3 installation: `qubes.FeaturesRequest * @anyvm dom0 allow` is enabled by default and `qvm-start-daemon` listens on `admin.Events` as dom0 by default. No non-default configuration is required.
- **Decisive verification observation:** With `qvm-start-daemon` (or an `asyncio.StreamReader`-based `admin.Events` client) connected, trigger `qubes.FeaturesRequest` from an unprivileged guest whose `/features-request/` QubesDB subtree serializes past 64 KiB; observe the `features-request` event emitted on `admin.Events` and the listener exiting with `LimitOverrunError`, whereas excluding `features-request` in `vm_handler` keeps the listener alive while `qubesd` still processes the request.
- **Duplicate check:** **Already reported (open PR)** in `QubesOS/qubes-core-admin#1022` (`api/admin: do not send features-request on admin.Events`, listed in `history.tsv` and `ref/tracker/docs/uncovered-territories-coverage-2026-12-12.md:38`, `ref/tracker/docs/submissions.md:27`). Still unfixed in `r43`.
- **Status in `r44`:** Same vulnerable code at `r44/qubes-core-admin/qubes/api/admin.py:70-87` (and `r44/qubes-core-admin/qubes/api/__init__.py:563-577`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `similar r43:qubes-core-admin/qubes/api/admin.py:QubesMgmtEventsDispatcher.vm_handler:68`: checked `QubesMgmtEventsDispatcher.app_handler` (`admin.py:87-92`, clean: no guest-controlled unbounded event fires directly on `app`), `QubesAdminAPI.events` (`admin.py:1035-1076`), `AdminExtension.admin_events` / `filter_events` (`ext/admin.py:135-184`, passes `features-request` through for dom0 subscribers and for any non-dom0 subscriber with wildcard `admin.Events`).
  - `query --tree r43 "event dispatcher forward internal VM event features-request send_event filter"`: top hits were `vm_handler`, `AdminExtension.admin_events.filter_events`, `QubesMgmtEventsDispatcher.__init__`, `AbstractQubesAPI.fire_event_for_filter`, `QubesAdminAPI.events`, and `app_handler`; no other event forwarder exists outside `QubesMgmtEventsDispatcher`.
- **Confidence:** `high` — default-reachable by any guest with verified call chain and confirmed open upstream PR `#1022`.

---

## LEAD Q43-D-0053-02 | qubes-core-admin/qubes/api/admin.py:309 | `admin.vm.property.Set`/`Reset` bypass `PROTECTED_TAG_PREFIXES` (`guivm-*`/`audiovm-*`/`relayvm-*`), allow out-of-scope TemplateVM root reads, and expose a hidden-qube oracle

- **Trust boundary & call chain:** `backup-restore-mgmt / scoped GuiVM / scoped MgmtVM -> dom0` (and `scoped GuiVM -> out-of-scope TemplateVM`).
  1. Caller with `admin.vm.property.Set` (granted to `@tag:backup-restore-mgmt` on `@tag:backup-restore-in-progress` by default in `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:17`, or to a scoped GuiVM/MgmtVM via `admin-local-rwx` on `@tag:guivm-<gui>` / `@tag:created-by-<mgmt>`) or `admin.vm.property.Reset` (`admin-local-rwx`) calls `admin.vm.property.Set+<prop>` or `admin.vm.property.Reset+<prop>` targeting a VM `dest` in its scope.
  2. `QubesAdminAPI.vm_property_set` (`admin.py:296-301`) -> `QubesAdminAPI._property_set` (`admin.py:309-319`), or `QubesAdminAPI.vm_property_reset` (`admin.py:349-354`) -> `QubesAdminAPI._property_reset` (`admin.py:364-371`).
  3. `_property_set` calls `property_def.sanitize(untrusted_newvalue=untrusted_payload)` (`qubes/vm/__init__.py:733-743` for `VMProperty`), calls `self.fire_event_for_permission(newvalue=newvalue)` (which has **zero** handlers in `r43` `qubes/ext/admin.py`), and executes `setattr(dest, self.arg, newvalue)`.
  4. `VMProperty.__set__` (`qubes/vm/__init__.py:710-731`) resolves `app.domains[value]` globally across all qubes in dom0 with no check that `self.src` is permitted to reference or attach `vm`.
  5. For `guivm`, `audiovm`, and `relayvm`, `property-set:*` / `property-reset:*` handlers in `qubes/ext/gui.py:128-147`, `qubes/ext/audio.py:55-68,94-97`, and `qubes/ext/relay.py:41-65` strip the existing `guivm-*`/`audiovm-*`/`relayvm-*` tag and add `guivm-<newvalue.name>` / `audiovm-<newvalue.name>` / `relayvm-<newvalue.name>`, directly mutating tags that `AdminExtension.on_tag_set_or_remove` (`qubes/ext/admin.py:47,76-89`) explicitly forbids non-dom0 callers from changing.
  6. For `template`, `AppVM.on_property_pre_set_template` (`qubes/vm/appvm.py:131-139`) checks only `self.is_halted()`, and `on_property_set_template` (`appvm.py:141-147`) switches `dest`'s `root` volume source to the newly referenced TemplateVM; `AppVM.on_property_pre_reset_template` (`appvm.py:119-129`) returns `app.default_template.name` in its error text.
- **Attacker control, vulnerable code, and failure mode:**
  The caller controls `self.arg` (any VM property name) and `untrusted_payload` (any existing qube name or empty string).

  ```python
  # qubes-core-admin/qubes/api/admin.py:309-319
      def _property_set(self, dest, untrusted_payload):
          if self.arg not in dest.property_list():
              raise qubes.exc.QubesNoSuchPropertyError(dest, self.arg)

          property_def = dest.property_get_def(self.arg)
          newvalue = property_def.sanitize(untrusted_newvalue=untrusted_payload)

          self.fire_event_for_permission(newvalue=newvalue)

          setattr(dest, self.arg, newvalue)
          self.app.save()
  ```

  ```python
  # qubes-core-admin/qubes/api/admin.py:364-371
      def _property_reset(self, dest):
          if self.arg not in dest.property_list():
              raise qubes.exc.QubesNoSuchPropertyError(dest, self.arg)

          self.fire_event_for_permission()

          delattr(dest, self.arg)
          self.app.save()
  ```

  Three distinct cross-boundary impacts result:
  1. **Protected tag bypass and GuiVM/AudioVM escape onto `dom0`:** Although `AdminExtension.on_tag_set_or_remove` blocks non-dom0 callers from adding/removing `guivm-*`, `audiovm-*`, and `relayvm-*` tags via `admin.vm.tag.Set`/`Remove`, calling `admin.vm.property.Set+guivm` with `dom0` (or `admin.vm.property.Reset+guivm` when `default_guivm` is `dom0`, and analogously for `audiovm`) immediately replaces the protected tag with `guivm-dom0` / `audiovm-dom0`. Under default `85-admin-backup-restore.policy`, a compromised paranoid-restore DispVM can force restored untrusted VMs onto `dom0`'s GUI/audio stack even on a `sys-gui`/`sys-audio` system. A scoped GuiVM (`sys-gui` with `admin-local-rwx` on `@tag:guivm-sys-gui`) can reassign a compromised VM it controls onto `dom0`'s Xorg/gui-daemon (crossing from `sys-gui` into `dom0`'s GUI stack).
  2. **Out-of-scope TemplateVM root filesystem read:** A scoped GuiVM/MgmtVM with `admin-local-rwx` on an AppVM `work` (and no access to an out-of-scope `sensitive-template`) can call `admin.vm.property.Set+template` on halted `work` with `sensitive-template`, then start `work` (`admin.vm.Start` in `admin-local-rwx`); `work` boots with `sensitive-template`'s root volume mounted, exposing that template's entire root filesystem to the scoped caller.
  3. **Hidden qube existence and VM-class oracle:** Calling `admin.vm.property.Set+template` (or `+netvm`, `+guivm`) with candidate names returns `QubesPropertyValueError("Can't set template to non-existing qube <X>")` vs `QubesPropertyValueError("wrong VM class: domains['<X>'] is of type <Class> and not TemplateVM")` (`qubes/vm/__init__.py:713-729`), disclosing existence and exact class of every qube hidden from `admin.vm.List`. Calling `admin.vm.property.Reset+template` on an AppVM leaks `app.default_template.name` (`qubes/vm/appvm.py:124-127`).
- **Preconditions & unverified assumptions:**
  - Paranoid backup restore path: default `85-admin-backup-restore.policy` (requires user restoring an untrusted backup in paranoid mode; `guivm`/`audiovm` redirect matters when `default_guivm` or `default_audiovm` is non-dom0).
  - Scoped GuiVM / MgmtVM path: opt-in limited `sys-gui` (with `admin-local-rwx` on `@tag:guivm-sys-gui` and restricted global permissions) or custom MgmtVM with `admin-local-rwx` on `@tag:created-by-<mgmt>`.
  - Assumption not live-tested: whether `qubes-core-admin` maintainers view cross-scope `template` and `guivm=dom0` reassignment from a limited GuiVM as an authorization bug (distinct from `default_dispvm` in paranoid backup restore).
- **Decisive verification observation:** From a scoped non-dom0 caller granted `admin-local-rwx` only on `work` (and denied `admin.vm.List` on `dom0` and `other-template`): (1) verify `admin.vm.tag.Set+guivm-dom0` on `work` is denied by `AdminExtension`, whereas `admin.vm.property.Set+guivm` with `dom0` (or `Reset+guivm`) succeeds and adds `guivm-dom0` to `work.tags`; (2) verify `admin.vm.property.Set+template` with `other-template` succeeds on halted `work` and starting `work` exposes `other-template`'s root files; (3) verify `admin.vm.property.Set+template` with an existing out-of-scope AppVM returns its exact class name in the exception message.
- **Duplicate check:** **New** for `PROTECTED_TAG_PREFIXES` (`guivm-*`/`audiovm-*`/`relayvm-*`) bypass via `property.Set`/`Reset`, out-of-scope `template` root read, and VM-class oracle. Related prior items in `history.tsv` / `ref/tracker/`: `QubesOS/qubes-issues#11414` (closed as intended) covered only `default_dispvm` in paranoid backup restore; `ref/tracker/docs/audits/dom0-core-and-xen-notes-2026-12-13.md:77` noted that `VMProperty` targets are not policy-checked in passing but did not identify the `guivm`/`audiovm`/`relayvm` protected-tag bypass, out-of-scope `template` root read, or VM-class oracle.
- **Status in `r44`:** Same vulnerable code at `r44/qubes-core-admin/qubes/api/admin.py:370-380` (`_property_set`) and `443-450` (`_property_reset`). `r44/qubes-core-admin/qubes/ext/admin.py:35-38,67-105` added `PROHIBITED_PROPERTIES = ["allowed_reboots_counter", "active_template"]` only; `guivm`, `audiovm`, `relayvm`, `template`, and `VMProperty` target authorization remain unchecked.
- **Cross-repo variant check (`qubesidx.py`):**
  - `similar r43:qubes-core-admin/qubes/api/admin.py:QubesAdminAPI._property_set:309` and `_property_reset:364`: checked `vm_property_set`, `property_set`, `vm_property_reset`, `property_reset`, `property.__set__` (`qubes/__init__.py:259-310`), `property.__delete__` (`qubes/__init__.py:312-369`). All local property mutations funnel through `_property_set` and `_property_reset`.
  - `query --tree r43 "admin API set or reset VMProperty guivm audiovm template without target permission or protected tag check"`: checked `AppVM.on_property_pre_set_template` (`appvm.py:131-139`), `AppVM.on_property_pre_reset_template` (`appvm.py:119-129`, leaks `default_template.name`), `DispVM.on_property_pre_reset_template` (`dispvm.py:707-720`), `DispVM.on_property_pre_set_template` (`dispvm.py:722-740`, same halted-only check), `vm_property_reset`, `vm_property_set`.
- **Confidence:** `high` — complete, unambiguous bypass of `PROTECTED_TAG_PREFIXES` and scope isolation verified directly from `admin.py`, `ext/admin.py`, `ext/gui.py`, `ext/audio.py`, `ext/relay.py`, `vm/__init__.py`, and `vm/appvm.py`.

---

## LEAD Q43-D-0053-03 | qubes-core-admin/qubes/api/admin.py:309 | `_property_set` persists XML-invalid control chars (`\x0b`/`\x0c`) in memory before `app.save()` fails, wedging all subsequent `qubesd` saves (plus `kernel=".."` path traversal)

- **Trust boundary & call chain:** `backup-restore-mgmt / scoped GuiVM / scoped MgmtVM -> dom0`.
  1. Caller with `admin.vm.property.Set` (including `@tag:backup-restore-mgmt` under default `85-admin-backup-restore.policy:17`) calls `admin.vm.property.Set+kernelopts` (or `+kernel`) with payload containing `\x0b` (vertical tab) or `\x0c` (form feed).
  2. `QubesAdminAPI._property_set` (`admin.py:309-319`) calls `property_def.sanitize(untrusted_newvalue=untrusted_payload)` (`qubes/__init__.py:409-436`).
  3. For `type=str` properties, `property.sanitize()` checks `all(x in string.printable for x in untrusted_newvalue)` (`qubes/__init__.py:432`), which accepts `\x0b` and `\x0c`.
  4. `_setter_kernelopts` (`qubes/vm/qubesvm.py:84-98`) checks only `len(value) <= 512`, and `_setter_kernel` (`qubesvm.py:69-81`) checks only `"/" not in value` (which also accepts `".."`).
  5. `_property_set` executes `setattr(dest, self.arg, newvalue)` (`admin.py:318`), storing the XML-illegal string in live `qubesd` memory, and then calls `self.app.save()` (`admin.py:319`), which fails in `lxml.etree` with `ValueError: All strings must be XML compatible`. Because `setattr` is not rolled back, every subsequent `self.app.save()` in dom0 `qubesd` fails until `qubesd` restarts or the property is cleared.
- **Attacker control, vulnerable code, and failure mode:**
  Caller controls `self.arg` and `untrusted_payload` bytes.

  ```python
  # qubes-core-admin/qubes/api/admin.py:309-319
      def _property_set(self, dest, untrusted_payload):
          if self.arg not in dest.property_list():
              raise qubes.exc.QubesNoSuchPropertyError(dest, self.arg)

          property_def = dest.property_get_def(self.arg)
          newvalue = property_def.sanitize(untrusted_newvalue=untrusted_payload)

          self.fire_event_for_permission(newvalue=newvalue)

          setattr(dest, self.arg, newvalue)
          self.app.save()
  ```

  Any `str` property whose setter does not strip/reject `\x0b`/`\x0c` (such as `kernelopts` and `kernel`) wedges `qubes.xml` persistence globally across dom0 after a single `admin.vm.property.Set` call. Separately, setting `kernel` to `".."` bypasses `_setter_kernel`'s `"/" in value` check (`qubesvm.py:76`) so `LinuxModules.kernels_dir` (`qubes/storage/kernels.py:59`) resolves to `/var/lib/qubes/vm-kernels/..` (`/var/lib/qubes`).
- **Preconditions & unverified assumptions:** Reachable under default `85-admin-backup-restore.policy` during paranoid backup restore (`@tag:backup-restore-mgmt`), or from any non-dom0 VM granted `admin.vm.property.Set` (e.g. GuiVM/MgmtVM).
- **Decisive verification observation:** Call `admin.vm.property.Set+kernelopts` on a permitted VM with payload `b"\x0b"`; observe `lxml.etree` `ValueError` in `qubesd` logs, `dest.kernelopts == "\x0b"` remaining in memory, and an unrelated subsequent save (e.g., setting a tag on another VM) failing to persist to `qubes.xml`.
- **Duplicate check:** Control-character `app.save()` DoS is **already documented in tracker** `ADV:11-LOW-dom0-qubesd-startup-and-save-failures` (`history.tsv`, `ref/tracker/advisories/02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md`), not submitted upstream and still unfixed in `r43`. Companion `kernel=".."` traversal is **new** (low severity, as dom0 only looks for `vmlinuz`/`initramfs`/`modules.img` inside the parent directory).
- **Status in `r44`:** Same vulnerable code in `r44/qubes-core-admin/qubes/api/admin.py:370-380`, `r44/qubes-core-admin/qubes/__init__.py` (`string.printable` unchanged in diff), and `r44/qubes-core-admin/qubes/vm/qubesvm.py`.
- **Cross-repo variant check (`qubesidx.py`):**
  - `similar r43:qubes-core-admin/qubes/api/admin.py:QubesAdminAPI._property_set:309`: checked `property.__set__` (`qubes/__init__.py:259-310`), `property_set`, `vm_property_set`; sibling XML-save poisoning exists in `pool_add` (`admin.py:755-802`, covered in LEAD Q43-D-0053-06).
  - `query --tree r43 "admin API set or reset VMProperty guivm audiovm template without target permission or protected tag check"` (and `property.sanitize` grep across `qubes/`): no other `property.sanitize` override exists besides `VMProperty.sanitize`.
- **Confidence:** `high` — directly verified in `admin.py:314-319`, `qubes/__init__.py:432`, and `qubesvm.py:69-98`, and already reproduced via pytest in `ADV:11`.

---

## LEAD Q43-D-0053-04 | qubes-core-admin/qubes/api/admin.py:460 | `vm_volume_clone_from`/`vm_volume_clone_to` allow unbounded dom0 `qubesd` memory growth and cross-caller clone token redemption

- **Trust boundary & call chain:** `scoped GuiVM / MgmtVM -> dom0` (and `colluding qube A + qube B -> dom0`).
  1. A non-dom0 caller granted `admin.vm.volume.CloneFrom` (`admin-local-rwx`) on even a single VM calls `admin.vm.volume.CloneFrom+<vol>` repeatedly without calling `CloneTo`.
  2. `QubesAdminAPI.vm_volume_clone_from` (`admin.py:460-479`) generates a 32-char token and inserts `self.app.api_admin_pending_clone[token] = volume` (`admin.py:478`) with no maximum dict size, no TTL/cleanup timer, and no `self.src` caller record.
  3. On redemption, `QubesAdminAPI.vm_volume_clone_to` (`admin.py:481-509`) pops `src_volume = self.app.api_admin_pending_clone[token]` (`admin.py:494-495`) without checking that `self.src` matches the caller that created `token`.
- **Attacker control, vulnerable code, and failure mode:**
  Caller controls invocation count of `admin.vm.volume.CloneFrom` and the `untrusted_payload` token passed to `admin.vm.volume.CloneTo`.

  ```python
  # qubes-core-admin/qubes/api/admin.py:470-479
          token = qubes.utils.random_string(32)
          # save token on self.app, as self is not persistent
          if not hasattr(self.app, "api_admin_pending_clone"):
              self.app.api_admin_pending_clone = {}
          # don't handle collisions any better - if someone is so much out of
          # luck, can try again anyway
          self.enforce(token not in self.app.api_admin_pending_clone)

          self.app.api_admin_pending_clone[token] = volume
          return token
  ```

  ```python
  # qubes-core-admin/qubes/api/admin.py:481-503
      @qubes.api.method("admin.vm.volume.CloneTo", scope="local", write=True)
      async def vm_volume_clone_to(self, untrusted_payload):
          self.enforce(self.arg in self.dest.volumes.keys())
          untrusted_token = untrusted_payload.decode("ascii").strip()
          del untrusted_payload
          self.enforce(
              untrusted_token in getattr(self.app, "api_admin_pending_clone", {})
          )
          token = untrusted_token
          del untrusted_token

          src_volume = self.app.api_admin_pending_clone[token]
          del self.app.api_admin_pending_clone[token]

          # make sure the volume still exists, but invalidate token anyway
          self.enforce(str(src_volume.pool) in self.app.pools)
          self.enforce(src_volume in self.app.pools[str(src_volume.pool)].volumes)

          dst_volume = self.dest.volumes[self.arg]

          self.fire_event_for_permission(
              src_volume=src_volume, dst_volume=dst_volume
          )
  ```

  Two defects arise:
  1. **Unbounded dom0 `qubesd` memory leak / OOM DoS:** `api_admin_pending_clone` grows forever while `qubesd` runs and pins strong references to `Volume` objects (even after the owning VM is deleted). A single scoped qube with `CloneFrom` on one VM can steadily exhaust dom0 `qubesd` RAM.
  2. **Missing caller binding (`self.src`):** Tokens are bearer tokens shared globally on `self.app` rather than scoped to `self.src`. If qube A is granted `CloneFrom` on VM X (without `CloneTo` on any VM it controls) and qube B is granted `CloneTo` on VM Y (without `CloneFrom` on VM X), A can pass the token to B (or an inadvertent token leak allows B) to clone VM X's volume into VM Y despite qrexec policy denying both A and B from performing that transfer alone. (Token generation itself uses `secrets.choice` in `qubes/utils.py:199-201`, so brute-forcing a dom0 token is infeasible.)
- **Preconditions & unverified assumptions:** Requires a non-default policy granting `admin.vm.volume.CloneFrom` (and for cross-caller transfer, disjoint `CloneFrom`/`CloneTo` policies on two qubes), such as an opt-in GuiVM or MgmtVM (`admin-local-rwx`). Not reachable under default policies (`85-admin-backup-restore.policy` does not grant `CloneFrom` or `CloneTo`).
- **Decisive verification observation:** (1) Invoke `admin.vm.volume.CloneFrom+private` N times from a permitted non-dom0 caller without calling `CloneTo`; observe `len(app.api_admin_pending_clone)` growing monotonically by N and retaining `Volume` references after VM removal. (2) Issue a token via `CloneFrom` from caller A and redeem it via `CloneTo` from distinct caller B; observe `CloneTo` succeeding instead of rejecting mismatched `self.src`.
- **Duplicate check:** **New** as a reported finding. `ref/tracker/docs/audits/dom0-core-and-xen-notes-2026-12-13.md:75` mentioned in one clause that "the tokens never expire while qubesd runs" under "Checked and found clean", but neither the unbounded memory DoS nor the missing `self.src` caller binding was filed or tracked in `history.tsv`.
- **Status in `r44`:** Same vulnerable code at `r44/qubes-core-admin/qubes/api/admin.py:587-656`.
- **Cross-repo variant check (`qubesidx.py`):**
  - `similar r43:qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.vm_volume_clone_from:460` and `vm_volume_clone_to:481`: checked `Storage.clone_volume` (`storage/__init__.py:726-742`), `Storage.clone` (`storage/__init__.py:744-752`), `ZFSVolume._wipe_and_clone_from` (`storage/zfs.py:2007-2075`), `ZFSVolume._clone_volume_2phase` (`storage/zfs.py:2135-2168`). None maintain a global pending-token dict.
  - `query --tree r43 "pending clone token dict without expiration TTL size cap or caller verification"`: top hits were `vm_volume_clone_from` and `vm_volume_clone_to`; no other Admin API method stores unexpiring bearer tokens on `self.app`.
- **Confidence:** `medium` — defect is indisputable in source, rated medium because it requires opt-in `admin-local-rwx` (`CloneFrom`/`CloneTo`) rather than default AppVM policy.

---

## LEAD Q43-D-0053-05 | qubes-core-admin/qubes/api/admin.py:622 | `vm_tag_set`/`vm_tag_remove` allow non-dom0 callers to set or strip unprotected `backup-restore-*` policy tags (and accept empty tag `""` in `r43`)

- **Trust boundary & call chain:** `backup-restore-mgmt / scoped GuiVM / scoped MgmtVM -> dom0`.
  1. Caller with `admin.vm.tag.Set` (granted to `@tag:backup-restore-mgmt` on `@tag:backup-restore-in-progress` under default `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:18`, or to a scoped GuiVM/MgmtVM via `admin-local-rwx`) or `admin.vm.tag.Remove` (`admin-local-rwx`) invokes `admin.vm.tag.Set+backup-restore-mgmt` (or `admin.vm.tag.Remove+backup-restore-in-progress`).
  2. `QubesAdminAPI.vm_tag_set` (`admin.py:622-631`) / `QubesAdminAPI.vm_tag_remove` (`admin.py:633-645`) call `qubes.vm.Tags.validate_tag(self.arg)` (`qubes/vm/__init__.py:198-201`) and `self.fire_event_for_permission()`.
  3. `AdminExtension.on_tag_set_or_remove` (`qubes/ext/admin.py:47,76-89`) checks `arg.startswith(("created-by-", "guivm-", "audiovm-", "relayvm-"))`, which does **not** include `backup-restore-` tags.
  4. `self.dest.tags.add(self.arg)` / `self.dest.tags.remove(self.arg)` mutates the VM's policy tags and persists via `self.app.save()`.
- **Attacker control, vulnerable code, and failure mode:**
  Caller controls `self.arg` (tag name) on `self.dest`.

  ```python
  # qubes-core-admin/qubes/api/admin.py:622-645
      @qubes.api.method(
          "admin.vm.tag.Set", no_payload=True, scope="local", write=True
      )
      async def vm_tag_set(self):
          qubes.vm.Tags.validate_tag(self.arg)

          self.fire_event_for_permission()

          self.dest.tags.add(self.arg)
          self.app.save()

      @qubes.api.method(
          "admin.vm.tag.Remove", no_payload=True, scope="local", write=True
      )
      async def vm_tag_remove(self):
          qubes.vm.Tags.validate_tag(self.arg)

          self.fire_event_for_permission()

          try:
              self.dest.tags.remove(self.arg)
          except KeyError:
              raise qubes.exc.QubesTagNotFoundError(self.dest, self.arg)
          self.app.save()
  ```

  1. **Privilege escalation via `backup-restore-*` tags:** In paranoid backup restore (default `85-admin-backup-restore.policy`), a compromised `@tag:backup-restore-mgmt` DispVM can add `backup-restore-mgmt` to a restored VM; after restore finishes, dom0 only removes `backup-restore-in-progress`, leaving the restored VM with persistent `backup-restore-mgmt` Admin API rights (`admin.vm.List` on `dom0`/`@anyvm`, `admin.vm.Create.*`, `admin.vm.property.Get+{provides_network,template_for_dispvms}` on `@anyvm`, plus full write access to any future `@tag:backup-restore-in-progress` VM). Likewise, a limited GuiVM/MgmtVM with `admin.vm.tag.Set`/`Remove` on its managed VMs can grant `backup-restore-mgmt` to escalate out of its scope, or remove `backup-restore-in-progress` to bypass `BackupRestoreExtension.on_domain_pre_start` (`qubes/ext/backup_restore.py:34`).
  2. **Empty tag `""` accepted in `r43`:** `Tags.validate_tag("")` (`qubes/vm/__init__.py:198-201`) evaluates `all(x in safe_set for x in "")` -> `True`, allowing `admin.vm.tag.Set` with empty arg to store `<tag name=""/>` in `qubes.xml`.
- **Preconditions & unverified assumptions:** Paranoid restore path uses default `85-admin-backup-restore.policy` (precondition: user runs paranoid backup restore on an untrusted backup). Scoped GuiVM/MgmtVM path requires opt-in limited `admin-local-rwx` policy.
- **Decisive verification observation:** From a non-dom0 VM allowed `admin.vm.tag.Set` on target `V`, call `admin.vm.tag.Set+backup-restore-mgmt` on `V`; observe `backup-restore-mgmt` persisted on `V` and `V` subsequently succeeding on `admin.vm.List` against `dom0` (and `admin.vm.tag.Remove+backup-restore-in-progress` succeeding and unblocking `admin.vm.Start`).
- **Duplicate check:** `backup-restore-*` tag escalation is **already reported (open PR/issue)** in `QubesOS/qubes-core-admin#1032` / `QubesOS/qubes-issues#11358` and `ADV:02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation` (`history.tsv`). Still unfixed in `r43`. Companion empty-tag acceptance in `r43` is new/minor.
- **Status in `r44`:** `backup-restore-*` omission is STILL present in `r44/qubes-core-admin/qubes/api/admin.py:834-858` and `r44/qubes-core-admin/qubes/ext/admin.py:53,109-121`. Empty tag `""` is fixed in `r44` by `wants_arg=True` on `vm_tag_{get,set,remove}`.
- **Cross-repo variant check (`qubesidx.py`):**
  - `similar r43:qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.vm_tag_set:622` and `vm_tag_remove:633`: checked `AdminExtension.on_tag_set_or_remove` (`ext/admin.py:76-90`), `Tags.add` (`vm/__init__.py:178-186`), `Tags.remove` (`vm/__init__.py:188-191`), `Tags.clear` (`vm/__init__.py:144-147`).
  - `query --tree r43 "admin vm tag set remove protected tag prefixes backup-restore policy escalation"`: checked `AdminExtension.on_tag_set_or_remove`, `TagVM.expand` (`qrexec/policy/parser.py:581-588`), and `qubes-rpc-policy` `@tag:` usages (`anon-vm`, `whonix-updatevm`, `backup-restore-*`).
- **Confidence:** `high` — default policy reachability in paranoid restore and live confirmation already documented in `ADV:02` / `#1032`.

---

## LEAD Q43-D-0053-06 | qubes-core-admin/qubes/api/admin.py:747 | `pool_add` passes unvalidated driver option values and pool names into dom0 root storage setup (dom0 dir listing, arbitrary mkdir/writes, ZFS flag injection/dataset takeover, XML save DoS)

- **Trust boundary & call chain:** `global-rwx GuiVM / MgmtVM -> dom0` (crossing from Admin API management into arbitrary dom0 root filesystem inspection/modification, root `zfs` CLI option injection, and `qubesd` persistence DoS).
  1. A non-dom0 caller granted `admin.pool.Add` (`admin-global-rwx`, which shipped `sys-gui`/`sys-gui-gpu`/`sys-gui-vnc` and full MgmtVMs receive) calls `admin.pool.Add+<driver>` on `dom0` with `untrusted_payload` containing `name=...` and driver options (`dir_path=...`, `container=...`, `conf_id=...`, etc.).
  2. `QubesAdminAPI.pool_add` (`admin.py:747-802`) checks only `self.arg in qubes.storage.pool_drivers()`, pool name character set (`[a-zA-Z0-9-_.]`, allowing `""`, `"."`, `".."`, and leading `"-"`), and option *keys* against `driver_parameters(self.arg)` — performing **zero validation** on option *values* (`pool_config = untrusted_pool_config`, `admin.py:797`).
  3. `await self.app.add_pool(name=pool_name, driver=self.arg, **pool_config)` (`admin.py:801` -> `qubes/app.py:1468-1481`) instantiates the driver, runs `await pool.setup()` as root in dom0, inserts `self.pools[name] = pool`, and returns to `self.app.save()` (`admin.py:802`).
- **Attacker control, vulnerable code, and failure mode:**
  Caller controls `self.arg` (any installed storage driver: `linux-kernel`, `file`, `file-reflink`, `zfs`, `lvm_thin`, `callback`), `pool_name`, and every option value in `pool_config`.

  ```python
  # qubes-core-admin/qubes/api/admin.py:755-802
          untrusted_pool_config = untrusted_payload.decode("ascii").splitlines()
          del untrusted_payload
          ...
          untrusted_pool_name = untrusted_pool_config.pop("name")
          allowed_chars = string.ascii_letters + string.digits + "-_."
          self.enforce(all(c in allowed_chars for c in untrusted_pool_name))
          pool_name = untrusted_pool_name
          self.enforce(pool_name not in self.app.pools)
          ...
          pool_config = untrusted_pool_config

          self.fire_event_for_permission(name=pool_name, pool_config=pool_config)

          await self.app.add_pool(name=pool_name, driver=self.arg, **pool_config)
          self.app.save()
  ```

  Four concrete dom0-boundary failures follow from passing unvalidated `pool_config` values and unanchored `pool_name`:
  1. **Arbitrary dom0 root directory listing (`linux-kernel`):** Calling `admin.pool.Add+linux-kernel` with `name=probe\ndir_path=/root` (or `/etc`, `/var/lib/qubes/...`) succeeds (`LinuxKernel.setup()` in `qubes/storage/kernels.py:203-204` is a no-op), and calling `admin.pool.volume.List+probe` runs `os.listdir(self.dir_path)` (`kernels.py:234`) as root in dom0, returning every entry in any dom0 directory.
  2. **Arbitrary dom0 root directory creation and file writes (`file`, `file-reflink`):** Calling `admin.pool.Add+file` or `admin.pool.Add+file-reflink` with arbitrary `dir_path` runs `os.mkdir`/`_create_dir` as root on `dir_path`, `<dir_path>/appvms`, and `<dir_path>/vm-templates` (`qubes/storage/file.py:183-188`, `qubes/storage/reflink.py:92-104`), and subsequently writes/deletes `.img` files under arbitrary dom0 directories when VMs are created on that pool.
  3. **Root `zfs` CLI option injection and arbitrary dom0 ZFS dataset takeover/destruction (`zfs`):** `ZFSPool.__init_container` (`qubes/storage/zfs.py:613-653`) passes unvalidated `self.container` directly to `zfs list -H -o name,org.qubes-os:part-of-qvm-pool <container>`, `zfs set org.qubes-os:part-of-qvm-pool=true volmode=dev <container>`, and `zfs create -o ... -p <container>` with **no `--` option terminator** (`zfs.py:327-337`). A leading `-` injects flags into root `zfs`, and naming an existing non-Qubes dom0 ZFS dataset modifies its ZFS properties (and `destroy()` runs `zfs destroy -r <container>` on any dataset containing `/`, `zfs.py:675-680`). (By contrast, `lvm_thin` verifies `volume_group/thin_pool` exists in `size_cache` in `qubes/storage/lvm.py:147-158`, blocking LVM option injection.)
  4. **Unconstrained `pool_name` and XML-save DoS:** `pool_name` accepts `""`, `"."`, `".."`, and leading `"-"`. Furthermore, `.decode("ascii").splitlines()` preserves XML-1.0-illegal ASCII control chars (`\x01`-`\x08`, `\x0e`-`\x1f`, `\x7f`) in `pool_config` values (e.g. `linux-kernel` `dir_path=/tmp/\x01`), which `add_pool()` stores in `self.app.pools[pool_name]` before `self.app.save()` fails in `lxml.etree`, wedging all subsequent `qubesd` saves.
- **Preconditions & unverified assumptions:** Requires a non-dom0 VM in `admin-global-rwx` (not granted to ordinary AppVMs or `backup-restore-mgmt`, but granted by default to opt-in `sys-gui` / `sys-gui-gpu` / `sys-gui-vnc` per `ADV:84`, and to full management VMs). ZFS path additionally requires ZFS installed in dom0.
- **Decisive verification observation:** From a non-dom0 caller granted `admin.pool.Add` and `admin.pool.volume.List`: (1) call `admin.pool.Add+linux-kernel` with `name=probe\ndir_path=/root\n` followed by `admin.pool.volume.List+probe`, observing dom0 `/root` entries returned verbatim; (2) call `admin.pool.Add+linux-kernel` with `name=bad\ndir_path=/tmp/\x01\n`, observing `app.save()` failing with `lxml.etree` `ValueError` while `bad` remains in `app.pools`; (3) with ZFS present, pass `container=-V` or an existing non-Qubes dataset and observe unescaped invocation of `zfs`.
- **Duplicate check:** **New** — zero hits for `pool_add` / `admin.pool.Add` in `history.tsv` and `ref/tracker/`.
- **Status in `r44`:** Same vulnerable code at `r44/qubes-core-admin/qubes/api/admin.py:984-1056` (`r44` only converts some exceptions to `ProtocolError`/`QubesPoolInUseError`; `pool_config` values remain completely unvalidated and `pool_name` still accepts `""`, `".."`, and leading `"-"`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `similar r43:qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.pool_add:747`: checked `Qubes.add_pool` (`app.py:1468-1481`), `Qubes._get_pool` (`app.py:1521-1545`), `Qubes.remove_pool` (`app.py:1483-1510`), `vm_create_in_pool` (`admin.py:1211-1225`), `pool_listdrivers` (`admin.py:675-689`). None validate driver option values.
  - `query --tree r43 "admin pool add unvalidated driver option values dir_path container option injection"`: checked `pool_add`, `pool_listdrivers`, `FilePool.target_dir` (`storage/file.py:204-222`), `ZFSPool.__init_container` (`storage/zfs.py:613-653`), `DirectoryThinPool._init` (`storage/__init__.py:1214-1263`).
- **Confidence:** `medium` — mechanics are high-confidence from direct code trace, rated medium overall because callers require `admin-global-rwx` (opt-in `sys-gui`/MgmtVM rather than default AppVMs), where maintainers may consider `admin-global-rwx` near-dom0-equivalent except for arbitrary dom0 filesystem/CLI boundaries.

---

## LEAD Q43-D-0053-07 | qubes-core-admin/qubes/api/admin.py:816 | `pool_volume_list` omits per-qube scope filtering, leaking all out-of-scope qube names to read-only scoped GUI domains

- **Trust boundary & call chain:** `read-only scoped GuiVM -> dom0` (confidentiality / metadata leak of out-of-scope qubes).
  1. A GUI domain configured with `admin-global-permissions: ro` is added to `admin-global-ro`, which includes `admin.pool.volume.List` (`scope="global", read=True`, `admin.py:816-818`).
  2. Calling `admin.pool.volume.List+<pool>` on `dom0` invokes `QubesAdminAPI.pool_volume_list` (`admin.py:816-826`).
  3. Line 825 calls `self.fire_event_for_filter(pool.volumes.keys())`, firing `admin-permission:admin.pool.volume.List`, for which `AdminExtension` (`qubes/ext/admin.py`) registers **no** handler.
  4. All volume IDs in the pool (e.g., `qubes_dom0/vm-vault-private`, `qubes_dom0/vm-personal-private`) are returned verbatim, disclosing the names and volume layout of every qube on the system outside the GUI domain's scope.
- **Attacker control, vulnerable code, and failure mode:**
  Caller controls `self.arg` (any existing pool name, discoverable via `admin.pool.List`).

  ```python
  # qubes-core-admin/qubes/api/admin.py:816-826
      @qubes.api.method(
          "admin.pool.volume.List", no_payload=True, scope="global", read=True
      )
      async def pool_volume_list(self):
          self.enforce(self.dest.name == "dom0")
          self.enforce(self.arg in self.app.pools.keys())

          pool = self.app.pools[self.arg]

          volume_names = self.fire_event_for_filter(pool.volumes.keys())
          return "".join("{}\n".format(name) for name in volume_names)
  ```

  Unlike `admin.vm.List` (`ext/admin.py:95-133`) and `admin.Events` (`ext/admin.py:135-184`) (and `admin.vm.Stats` in `r44`, `ext/admin.py:177`), `admin.pool.volume.List` has no filter handler in `AdminExtension`, so a scoped read-only GUI domain bypasses its domain-listing restriction and discovers all qubes on the host.
- **Preconditions & unverified assumptions:** Opt-in GUI domain configured with `admin-global-permissions: ro` (default GUI pillar grants `admin-global-rwx` per `ADV:84`). Discloses qube/volume names only; does not expose volume contents.
- **Decisive verification observation:** From a `sys-gui` domain restricted to `admin-global-ro` and a subset of managed VMs, run `admin.pool.volume.List+vm-pool` against `dom0`; observe volume identifiers containing names of unmanaged qubes (e.g. `vault`) returned in stdout even though `admin.vm.List` hides those qubes.
- **Duplicate check:** **Already documented in tracker** `ADV:89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes` (`history.tsv`, `ref/tracker/advisories/02-outside-threat-model-worth-fixing/89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes.md`), not reported upstream and still unfixed in `r43`.
- **Status in `r44`:** Same vulnerable code at `r44/qubes-core-admin/qubes/api/admin.py:1082-1090` (still no `admin-permission:admin.pool.volume.List` handler in `r44/qubes-core-admin/qubes/ext/admin.py`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `similar r43:qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.pool_volume_list:816`: checked `vm_volume_list` (`admin.py:373-384`, local scope gated by qrexec policy on `self.dest`), `pool_list` (`admin.py:664-673`, aggregate pool names only), `Pool.list_volumes`, `FilePool.list_volumes`, `ThinPool.list_volumes`.
  - `query --tree r43 "admin pool volume list unfiltered global read leaks out-of-scope domain names"`: top hits were `pool_volume_list`, `ThinPool.list_volumes`, `vm_volume_list`, `Pool.list_volumes`, `pool_list`, `ReflinkPool.list_volumes`. (Note: sibling unfiltered global read `admin.vm.Stats` at `admin.py:2101` is outside this chunk's 1-889 range and was fixed in `r44`.)
- **Confidence:** `high` — already verified live in `ADV:89` and confirmed unfixed in both `r43` and `r44`.
