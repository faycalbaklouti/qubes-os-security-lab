# Security Audit Findings — Q44-G-0108

Chunk: `Q44-G-0108` (`r44`, class `G`, 578 lines, 35 functions)

---

## LEAD Q44-G-0108-01 | qubes-core-admin/qubes/ext/admin.py:81 | Non-AdminVM Admin API callers can set `tag-created-vm-with` and `set-created-guivm` features to escalate privileges on newly created VMs

- **Trust boundary:** Compromised paranoid backup-restore DispVM (or limited GUI/management qube with local `admin.vm.feature.Set` + `admin.vm.Create.*`/`CreateDisposable`) -> `dom0` (`qubesd` policy & GUI domain boundary).
- **Exact call chain:**
  1. Untrusted caller invokes `admin.vm.feature.Set+tag-created-vm-with` or `admin.vm.feature.Set+set-created-guivm` on itself or a restored qube (`qubes-core-admin/qubes/api/admin.py:1534-1561`).
  2. `QubesAdminAPI.vm_feature_set()` calls `self.fire_event_for_permission(value=value)` (`qubes-core-admin/qubes/api/admin.py:1559`), firing `admin-permission:admin.vm.feature.Set` on `self.src`.
  3. `AdminExtension.on_feature_set_or_remove()` (`qubes-core-admin/qubes/ext/admin.py:81-93`) checks only `arg in PROHIBITED_FEATURES` (`ext/admin.py:30-35`) and allows the call.
  4. When that qube later creates a VM (`admin.vm.Create.*` at `api/admin.py:1734` or `admin.vm.CreateDisposable` at `api/admin.py:1782`), `qubesd` adds `created-by-<creator>`.
  5. `AdminExtension.on_tag_add()` (`qubes-core-admin/qubes/ext/admin.py:227-234`) reads `created_by.features.get("tag-created-vm-with", "")` and adds every whitespace-separated token directly to `vm.tags`, bypassing `on_tag_set_or_remove` and `PROTECTED_TAG_PREFIXES`.
  6. `GUI.set_guivm_on_created_by()` (`qubes-core-admin/qubes/ext/gui.py:210-218`) reads `created_by.features.get("set-created-guivm", None)` and sets `vm.guivm = vm.app.domains[created_guivm]`, bypassing any policy restriction on `admin.vm.property.Set+guivm` (and automatically stamping `guivm-<target>` on `vm`).
- **Attacker-controlled data & vulnerable code:**
  The attacker controls the feature name `arg` (`tag-created-vm-with` or `set-created-guivm`) and its string payload.
  ```python
  # qubes-core-admin/qubes/ext/admin.py:30-35
  PROHIBITED_FEATURES = [
      "deferred-netvm-original",
      "preload-dispvm",
      "preload-dispvm-completed",
      "preload-dispvm-in-progress",
  ]
  ```
  ```python
  # qubes-core-admin/qubes/ext/admin.py:81-93
  @qubes.ext.handler(
      "admin-permission:admin.vm.feature.Set",
      "admin-permission:admin.vm.feature.Remove",
  )
  def on_feature_set_or_remove(self, vm, event, arg, **kwargs):
      """Forbid changing specific features"""
      # pylint: disable=unused-argument
      if arg in PROHIBITED_FEATURES:
          raise qubes.exc.PermissionDenied(
              "changing this feature is prohibited by {}.{}".format(
                  __name__, type(self).__name__
              )
          )
  ```
  Because neither `tag-created-vm-with` nor `set-created-guivm` is restricted to `AdminVM` (dom0), any non-dom0 caller permitted `admin.vm.feature.Set` can plant both features. A limited management or GUI qube permitted to set features on itself and create VMs can force its created VMs to carry arbitrary protected tags (`created-by-dom0`, `guivm-dom0`, `audiovm-dom0`, `backup-restore-mgmt`) or bind their `guivm` to an arbitrary domain (including itself or `dom0`) without holding `admin.vm.property.Set+guivm` or `admin.vm.tag.Set`. During `--paranoid-mode` restore (`85-admin-backup-restore.policy:18`), a malicious backup archive can likewise plant `tag-created-vm-with` and `set-created-guivm` on restored qubes so any subsequent VM/disposable created by that restored qube inherits forged protected tags or a redirected `guivm`.
- **Preconditions & unverified assumptions:**
  Requires either (a) a non-default qrexec policy granting a non-dom0 qube `admin.vm.feature.Set` (e.g., limited GUI domain or management qube) plus VM/disposable creation rights, or (b) restoring an untrusted backup in `--paranoid-mode` (`85-admin-backup-restore.policy:18`, shipped by default in `qubes-core-admin`) where the restored qube is later granted VM/disposable creation rights. Under default Qubes OS policies, ordinary AppVMs have no `admin.vm.feature.Set` access.
- **Decisive verification observation:**
  Invoke `admin.vm.feature.Set+tag-created-vm-with` (payload `created-by-dom0`) and `admin.vm.feature.Set+set-created-guivm` (payload `dom0`) from a non-AdminVM source allowed `admin.vm.feature.Set`, then create a VM/disposable from that source (or verify `on_feature_set_or_remove` does not raise `PermissionDenied`). Pre-fix: both `feature.Set` calls succeed and the created VM receives `created-by-dom0` and `guivm=dom0`. Post-fix: non-AdminVM callers receive `PermissionDenied` on `tag-created-vm-with` and `set-created-guivm` while `AdminVM` (dom0) remains allowed.
- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **Partially reported / unfixed.** `tag-created-vm-with` planting during paranoid backup restore was noted in `RETRACTED-03` / `ADV:02` / `QubesOS/qubes-issues#11317` (and `QubesOS/qubes-core-admin#1010`, closed unmerged), though no open PR restricts `tag-created-vm-with` in `on_feature_set_or_remove`. The `set-created-guivm` privilege-escalation vector through `on_feature_set_or_remove` -> `ext/gui.py:set_guivm_on_created_by` is **new** (not in `history.tsv` or `ref/tracker/advisories/`).
- **`r43` parity:**
  **Present in `r43`** with identical vulnerable code (`r43:qubes-core-admin/qubes/ext/admin.py:30-35,66-78`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/ext/admin.py:AdminExtension.on_feature_set_or_remove`: top hits `qubes/api/admin.py:vm_feature_set`, `qubes/ext/admin.py:on_property_set_or_remove`, `qubes/api/admin.py:vm_feature_remove`, `qubes/ext/admin.py:on_property_set_or_reset`, `qubes/ext/supported_features.py:supported_features`.
  - `qubesidx.py query "prohibited feature set remove admin permission tag-created-vm-with set-created-guivm"`: top hits `qubes/ext/admin.py:on_tag_set_or_remove`, `qubes/ext/gui.py:GUI.set_guivm_on_created_by` (210-218 — exact consumer of `set-created-guivm` without dom0-origin check), `qubes/ext/admin.py:on_feature_set_or_remove`, `qubes/api/admin.py:vm_feature_checkwithadminvm`.
- **Confidence:** **high** — directly verified from `ext/admin.py:30-35,81-93,227-234`, `ext/gui.py:210-218`, `api/admin.py:1534-1561,1734,1782`, and `85-admin-backup-restore.policy:18`.

---

## LEAD Q44-G-0108-02 | qubes-core-admin/qubes/ext/admin.py:109 | `PROTECTED_TAG_PREFIXES` omits `backup-restore-` and `disp-created-by-`, enabling policy escalation via `admin.vm.tag.Set` / `Remove`

- **Trust boundary:** Untrusted backup archive restored via `qvm-backup-restore --paranoid-mode` (compromised restore DispVM) or limited GUI/management qube with local `admin.vm.tag.Set`/`Remove` -> `dom0` (`qubesd` global Admin API policy boundary).
- **Exact call chain:**
  1. Under the default shipped `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:21` (`admin.vm.tag.Set * @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0`), the untrusted restore DispVM parses a crafted backup and calls `admin.vm.tag.Set+backup-restore-mgmt` on a restored qube (or a limited GUI/mgmt domain with local `admin-local-rwx` calls `admin.vm.tag.Set+backup-restore-mgmt` on itself or a managed qube).
  2. `QubesAdminAPI.vm_tag_set()` (`qubes-core-admin/qubes/api/admin.py:826-840`) validates characters and calls `self.fire_event_for_permission()` (`api/admin.py:837`).
  3. `AdminExtension.on_tag_set_or_remove()` (`qubes-core-admin/qubes/ext/admin.py:109-123`) checks `arg.startswith(PROTECTED_TAG_PREFIXES)` where `PROTECTED_TAG_PREFIXES = ("created-by-", "guivm-", "audiovm-", "relayvm-")` (`ext/admin.py:53`).
  4. Because `backup-restore-` (and `disp-created-by-`) are absent from `PROTECTED_TAG_PREFIXES`, `qubesd` adds `backup-restore-mgmt` to the target qube and saves `qubes.xml`.
  5. After restore completes, the restored qube retains `backup-restore-mgmt` and matches all rules in `85-admin-backup-restore.policy:5-29` (`admin.vm.List`, `admin.vm.Create.*`, `admin.vm.CreateInPool.*`, `admin.vm.property.Get +provides_network/+template_for_dispvms`, and full `feature.Set`/`firewall.Set`/`property.Set`/`tag.Set`/`volume.Import` against any future `@tag:backup-restore-in-progress` qube, plus `qubes.RestoreById` against `@tag:backup-restore-storage`).
  6. Similarly, a non-dom0 caller with `admin.vm.tag.Remove` on a domain being restored can remove `backup-restore-in-progress`, defeating `BackupRestoreExtension.on_domain_pre_start()` (`qubes/ext/backup_restore.py:33-40`), and can forge or strip `disp-created-by-<src>` tags stamped by `create_disposable()` (`api/admin.py:1783`).
- **Attacker-controlled data & vulnerable code:**
  The attacker controls the tag string `arg` supplied to `admin.vm.tag.Set+<arg>` or `admin.vm.tag.Remove+<arg>`.
  ```python
  # qubes-core-admin/qubes/ext/admin.py:53
  PROTECTED_TAG_PREFIXES = ("created-by-", "guivm-", "audiovm-", "relayvm-")
  ```
  ```python
  # qubes-core-admin/qubes/ext/admin.py:109-123
  @qubes.ext.handler(
      "admin-permission:admin.vm.tag.Set",
      "admin-permission:admin.vm.tag.Remove",
  )
  def on_tag_set_or_remove(self, vm, event, arg, **kwargs):
      """Forbid changing specific tags"""
      # pylint: disable=unused-argument
      if arg.startswith(PROTECTED_TAG_PREFIXES) and not isinstance(
          vm, qubes.vm.adminvm.AdminVM
      ):
          raise qubes.exc.PermissionDenied(
              "changing this tag is prohibited by {}.{}".format(
                  __name__, type(self).__name__
              )
          )
  ```
- **Preconditions & unverified assumptions:**
  For paranoid backup restore: uses the default shipped `85-admin-backup-restore.policy` whenever the user runs `qvm-backup-restore --paranoid-mode` on an untrusted backup. For limited GUI/mgmt domain escalation: requires an opt-in limited `sys-gui` or management qube with local `admin.vm.tag.Set`/`Remove` policy but restricted global rights. `disp-created-by-` has no default qrexec policy consumer shipped in `r44`, though custom user policies matching `@tag:disp-created-by-*` can be spoofed.
- **Decisive verification observation:**
  Call `admin.vm.tag.Set+backup-restore-mgmt`, `admin.vm.tag.Remove+backup-restore-in-progress`, and `admin.vm.tag.Set+disp-created-by-dom0` from a non-AdminVM source allowed `admin.vm.tag.Set`/`Remove` (e.g., a paranoid-restore DispVM or limited GUI domain). Pre-fix: `on_tag_set_or_remove` allows all three, and a qube tagged `backup-restore-mgmt` succeeds on `admin.vm.List` and `admin.vm.Create.AppVM` against `dom0`. Post-fix: `on_tag_set_or_remove` raises `PermissionDenied` for non-AdminVM callers while still permitting `AdminVM` (dom0).
- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **Already reported (still unfixed in `r44` and `r43`) for `backup-restore-*`:** tracked in `ADV:02`, `QubesOS/qubes-issues#11358`, and open PR `QubesOS/qubes-core-admin#1032` (`sec:low`). The omission of `disp-created-by-` from `PROTECTED_TAG_PREFIXES` is **new** (not in `history.tsv` or `ref/tracker/advisories/`).
- **`r43` parity:**
  **Present in `r43`** with identical vulnerable code (`r43:qubes-core-admin/qubes/ext/admin.py:48,80-94`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/ext/admin.py:AdminExtension.on_tag_set_or_remove`: top hits `qubes/api/admin.py:vm_tag_set` (826-840), `qubes/api/admin.py:vm_tag_remove` (842-859), `qubes/ext/admin.py:on_property_set_or_remove`, `qubes/api/admin.py:vm_tag_get`, `qubes/vm/__init__.py:Tags.remove`.
  - `qubesidx.py query "protected tag prefixes backup-restore-mgmt disp-created-by admin tag Set Remove"`: top hits `qubes/ext/admin.py:on_tag_set_or_remove`, `qubes/api/admin.py:vm_tag_set`, `qubes/api/admin.py:vm_tag_get`, `qubes/vm/__init__.py:Tags.discard`, `qubes/vm/__init__.py:Tags.remove`.
- **Confidence:** **high** — directly verified in `ext/admin.py:53,109-123`, `api/admin.py:826-859,1783`, and `85-admin-backup-restore.policy:5-29`.

---

## LEAD Q44-G-0108-03 | qubes-core-admin/qubes/ext/admin.py:160 | `admin_events.filter_events` evaluates `domain-delete` after domain removal, rewriting target to `@default` and bypassing target-specific `deny` rules

- **Trust boundary:** Limited non-dom0 `admin.Events` subscriber (e.g., restricted GUI/monitoring/management qube) -> `dom0` (`qubesd` event confidentiality & policy enforcement boundary).
- **Exact call chain:**
  1. A non-AdminVM qube subscribes to `admin.Events` targeting `dom0` (`qubes-core-admin/qubes/api/admin.py:1349-1393`), installing `AdminExtension.admin_events.filter_events` (`qubes-core-admin/qubes/ext/admin.py:160-173`) in `QubesMgmtEventsDispatcher` (`api/admin.py:66-92`).
  2. When a domain `secret-vm` is deleted (`VMCollection.__delitem__`, `qubes-core-admin/qubes/app.py:837-848`), `del self._dict[vm.qid]` executes at `app.py:844` **before** `self.app.fire_event("domain-delete", vm=vm)` at `app.py:845`.
  3. `SystemInfoCache.on_domain_delete` (`qubes-core-admin/qubes/api/internal.py:80-84`) invalidates `SystemInfoCache.cache = None` (or cache is cold/already invalidated by `domain-pre-delete` / other events).
  4. `QubesMgmtEventsDispatcher.app_handler` (`api/admin.py:88-92`) runs `filter_events((app, "domain-delete", {"vm": vm}))`.
  5. `filter_events` extracts `dest = kwargs["vm"].name` (`"secret-vm"`, `ext/admin.py:166`) and calls `self.policy_allows(vm, "admin.Events", "+domain-delete", "secret-vm")` (`ext/admin.py:170-172`).
  6. `policy_allows()` (`ext/admin.py:192-217`) calls `SystemInfoCache.get_system_info(source.app)` (`api/internal.py:111-171`), which rebuilds `system_info["domains"]` from `app.domains` — where `secret-vm` **no longer exists**.
  7. `parser.Request(...)` (`qubes-core-qrexec/qrexec/policy/parser.py:1040`) runs `IntendedTarget("secret-vm").verify(system_info=system_info)`. Because `"secret-vm" not in system_info["domains"]` (`parser.py:453-460`), `verify()` silently replaces `request.target` with `DefaultVM("@default")`.
  8. Policy evaluation then runs against `request.target == "@default"`:
     - **Deny-rule bypass (information leak):** If the policy excludes `secret-vm` using a target-specific deny rule before a broader allow-with-redirect rule (standard Admin API form), e.g.:
       ```
       admin.Events * monitor secret-vm deny
       admin.Events * monitor @anyvm allow target=dom0
       ```
       the deny rule fails to match `@default` (since `secret-vm != "@default"` and `@tag:*`/`@type:*` also fail on `@default`), evaluation falls through to `@anyvm` (`AnyVM.match("@default")` returns `not is_dom0("@default")` -> `True` at `parser.py:530`), and `Allow.evaluate()` (`parser.py:1218-1221`) resolves `self.actual_target("@default")` to `self.target` (`dom0`), returning `AllowResolution`! `filter_events` returns `True` and leaks `domain-delete vm=secret-vm` to `monitor`, bypassing the explicit `deny` rule.
     - **Allowlist failure (consistency defect):** Conversely, when a limited GUI domain uses an allowlist (`admin.Events * sys-gui @tag:guivm-sys-gui allow target=dom0`), `@tag:guivm-sys-gui` does not match `@default`, silently dropping `domain-delete` events for domains `sys-gui` IS authorized to observe (if `SystemInfoCache` was invalidated before `app_handler` runs).
- **Attacker-controlled data & vulnerable code:**
  The subscriber controls its `admin.Events` subscription and receives the leaked `domain-delete` event carrying the excluded VM's name.
  ```python
  # qubes-core-admin/qubes/ext/admin.py:160-173
  def filter_events(event):
      subject, event, kwargs = event
      try:
          dest = subject.name
      except AttributeError:
          # domain-add and similar events fired on the Qubes() object
          if "vm" in kwargs:
              dest = kwargs["vm"].name
          else:
              dest = "@adminvm"

      return self.policy_allows(
          vm, "admin.Events", "+" + event.replace(":", "_"), dest
      )
  ```
  Paired with `qubes/app.py:844-845`:
  ```python
  del self._dict[vm.qid]
  self.app.fire_event("domain-delete", vm=vm)
  ```
  and `qubes-core-qrexec/qrexec/policy/parser.py:453-460`:
  ```python
  if self not in system_info["domains"]:
      logging.warning(
          "qrexec: target %r does not exist, using @default instead",
          str(self),
      )
      return DefaultVM(
          "@default", filepath=self.filepath, lineno=self.lineno
      )
  ```
- **Preconditions & unverified assumptions:**
  Requires a non-default policy granting a non-dom0 qube `admin.Events` with a target-specific `deny` (by VM name, `@tag:...`, or `@type:...`) preceding an `@anyvm allow target=dom0` fallback rule (and `SystemInfoCache.cache` being `None` when `filter_events` runs, which happens whenever `SystemInfoCache.on_domain_delete` runs before `QubesMgmtEventsDispatcher.app_handler` or whenever cache is cold). The relative execution order of two handlers in `app.__handlers__` (`"domain-delete"` vs `"*"`) depends on dict insertion order in `app.__handlers__`: if `SystemInfoCache.register_events(app)` ran before `admin.Events` was subscribed (the normal case after any prior policy check in `qubesd`), `"domain-delete"` was registered first, so `SystemInfoCache.on_domain_delete` runs **first** and deterministically invalidates the cache before `app_handler` calls `filter_events`.
- **Decisive verification observation:**
  With policy `admin.Events * monitor dom0 allow target=dom0`, `admin.Events * monitor secret-vm deny`, `admin.Events * monitor @anyvm allow target=dom0`, prime `SystemInfoCache.get_system_info(app)` (so `SystemInfoCache.on_domain_delete` is registered before `app_handler`), subscribe `monitor` to `admin.Events` on `dom0`, and delete `secret-vm`. Pre-fix: `filter_events` evaluates `request.target == "@default"`, bypasses `deny`, returns `True`, and delivers `domain-delete` for `secret-vm` to `monitor`. Post-fix: `domain-delete` evaluates against the deleted domain's metadata (or `policy_allows` fails closed / preserves the domain's tags/name in `system_info` for `domain-delete`) and respects both explicit `deny` and `@tag:*` allowlist rules.
- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **New.** Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`. (Distinct from `ADV:89`, which covered unfiltered `admin.vm.Stats` on R4.3 and `admin.pool.volume.List`.)
- **`r43` parity:**
  **Present in `r43`** with identical logic (`r43:qubes-core-admin/qubes/ext/admin.py:147-180`, calling `SystemInfoCache.get_system_info(vm.app)` and `parser.Request(..., dest, ...)` on `domain-delete`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/ext/admin.py:AdminExtension.admin_events.filter_events`: checked `admin_events`, `QubesMgmtEventsDispatcher.vm_handler`, `QubesAdminAPI.events`, `AbstractQubesAPI.fire_event_for_filter`, `admin_vm_list.filter_vms`.
  - `qubesidx.py query "filter_events policy_allows domain-delete IntendedTarget default target"`: checked `QubesMgmtEventsDispatcher.on_domain_delete`, `Qubes.on_domain_deleted`, `SystemInfoCache.on_domain_delete` (`qubes/api/internal.py:80-84`). Also checked `admin_vm_stats.filter_stats` (`ext/admin.py:187-188`): if Xen `host.get_vm_stats()` briefly returns a transient/dying domain name absent from `app.domains`, the same `@default` rewrite occurs in `policy_allows(vm, "admin.vm.Stats", "+", dest)` (lower likelihood since `admin.vm.Stats` still requires a `deny` + `@anyvm allow target=dom0` policy).
- **Confidence:** **high** — exact line-by-line execution path verified across `qubes/app.py:844-845`, `qubes/api/internal.py:80-84,111-171`, `qubes/ext/admin.py:160-173,192-217`, and `qrexec/policy/parser.py:453-460,523-530,1040,1218-1227`.

---

## LEAD Q44-G-0108-04 | qubes-core-admin/qubes/ext/admin.py:227 | `AdminExtension.on_tag_add` applies `tag-created-vm-with` without enforcing `PROTECTED_TAG_PREFIXES` (and aborts `Create*` post-registration on bad tokens/deleted creator)

- **Trust boundary:** Compromised paranoid backup-restore DispVM or non-dom0 VM creator with `admin.vm.feature.Set` -> `dom0` (`qubesd` protected-tag and qrexec/Admin API policy boundary).
- **Exact call chain:**
  1. A creator qube holds `tag-created-vm-with` containing protected tags (e.g., `created-by-dom0`, `guivm-dom0`, `audiovm-dom0`, `backup-restore-mgmt`), set via `admin.vm.feature.Set` (see `LEAD Q44-G-0108-01`).
  2. When that creator calls `admin.vm.Create.*` (`qubes-core-admin/qubes/api/admin.py:1732-1734`) or `admin.vm.CreateDisposable` (`api/admin.py:1780-1782`), `qubesd` executes `vm.tags.add("created-by-" + str(self.src))`.
  3. `Tags.add()` (`qubes-core-admin/qubes/vm/__init__.py:209-217`) fires `domain-tag-add:created-by-<src>`.
  4. `AdminExtension.on_tag_add()` (`qubes-core-admin/qubes/ext/admin.py:227-234`) splits `tag-created-vm-with` on whitespace and directly calls `vm.tags.add(tag_with_single)` for every token without checking `PROTECTED_TAG_PREFIXES` (or restricting protected tags to dom0-authored creators), bypassing `on_tag_set_or_remove()` (`ext/admin.py:109-123`).
  5. Additionally, in `on_tag_add()` line 231, `vm.app.domains[tag.partition("created-by-")[2]]` raises unhandled `KeyError` if the named creator no longer exists, and line 234 raises unhandled `ValueError` if `tag-created-vm-with` contains disallowed tag characters (in `api/admin.py:1734`, this runs after `app.add_new_vm()` and outside the `try/except` rollback at lines 1736-1741, leaving an uncreated VM registered in `app.domains`).
- **Attacker-controlled data & vulnerable code:**
  The attacker controls the string value of `created_by.features["tag-created-vm-with"]`.
  ```python
  # qubes-core-admin/qubes/ext/admin.py:227-234
  @qubes.ext.handler("domain-tag-add:created-by-*")
  def on_tag_add(self, vm, event, tag, **kwargs):
      """Add extra tags based on creators 'tag-created-vm-with' feature"""
      # pylint: disable=unused-argument
      created_by = vm.app.domains[tag.partition("created-by-")[2]]
      tag_with = created_by.features.get("tag-created-vm-with", "")
      for tag_with_single in tag_with.split():
          vm.tags.add(tag_with_single)
  ```
- **Preconditions & unverified assumptions:**
  Requires the attacker to be able to set `tag-created-vm-with` on a qube (via `LEAD Q44-G-0108-01`) and then trigger VM or disposable creation by that qube. Note that during legitimate `--paranoid-mode` restore, dom0 sets `tag-created-vm-with="backup-restore-in-progress"` on the restore DispVM itself, so any fix in `on_tag_add` must NOT strip `backup-restore-in-progress` set by dom0 (this was why earlier PR `qubes-core-admin#1010` was closed when combined with `#1032`, as documented in `ADV:02`). Instead, restricting who can set `tag-created-vm-with` in `on_feature_set_or_remove` (`LEAD Q44-G-0108-01`) AND blocking `PROTECTED_TAG_PREFIXES` in `on_tag_add` (excluding legitimate dom0-assigned restore tags) closes both sides cleanly.
- **Decisive verification observation:**
  Set `tag-created-vm-with="created-by-dom0 guivm-dom0"` on a non-dom0 creator VM and trigger `admin.vm.Create.AppVM` or `admin.vm.CreateDisposable` from that creator. Pre-fix: the newly created VM receives `created-by-dom0` and `guivm-dom0` in `vm.tags`. Setting `tag-created-vm-with="bad!tag"` causes `admin.vm.Create.AppVM` to raise `ValueError` after `app.add_new_vm()`, leaving an orphan domain in `app.domains` without on-disk volumes. Post-fix: protected tags from `tag-created-vm-with` are rejected/skipped appropriately and invalid characters / missing creator domains do not crash `Create*`.
- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **Already reported (still unfixed in `r44` and `r43`).** The protected-tag bypass in `on_tag_add` was reported in `RETRACTED-03` / `ADV:02` / `QubesOS/qubes-issues#11317` and `QubesOS/qubes-core-admin#1010` (closed unmerged on 2026-12-16 due to conflict with `#1032`). The `KeyError` on deleted creator is tracked in open PR `QubesOS/qubes-core-admin#1025`. The orphan-domain-on-`ValueError` side effect in `api/admin.py:1734` is an additional unfixed detail.
- **`r43` parity:**
  **Present in `r43`** with identical vulnerable code (`r43:qubes-core-admin/qubes/ext/admin.py:195-202`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/ext/admin.py:AdminExtension.on_tag_add`: top hit `qubes/ext/gui.py:GUI.set_guivm_on_created_by` (210-218), which has the exact same `domain-tag-add:created-by-*` trust-amplification pattern reading `set-created-guivm` (and the same unguarded `vm.app.domains[...]` lookup).
  - `qubesidx.py query "domain-tag-add created-by tag-created-vm-with set-created-guivm"`: confirms `ext/admin.py:on_tag_add` and `ext/gui.py:set_guivm_on_created_by` are the only two handlers for `domain-tag-add:created-by-*`.
- **Confidence:** **high** — verified directly in `ext/admin.py:227-234`, `api/admin.py:1732-1742,1780-1783`, and `vm/__init__.py:209-217`.

---

## LEAD Q44-G-0108-05 | qubes-core-admin/qubes/ext/audio.py:87 | Disposables with `audiovm=None` or non-default `audiovm` keep stale `audiovm-*` policy tags across creation and `qubesd` restart

- **Trust boundary:** Compromised `sys-audio` (AudioVM) -> `dom0` / isolated disposables (`audiovm=None` or another AudioVM) via `@tag:audiovm-sys-audio` qrexec / Admin API policies.
- **Exact call chain:**
  1. On a system with `default_audiovm=sys-audio` (or any non-`None` default), a disposable template `dvm-tpl` is configured with `audiovm=None` (or a different `audiovm=sys-audio-2`) to isolate its disposables from `sys-audio`.
  2. When a `DispVM` is created (`qubes-core-admin/qubes/vm/dispvm.py:420-451`), `super().__init__()` fires `domain-init`.
  3. `AUDIO.on_domain_init_load()` (`qubes-core-admin/qubes/ext/audio.py:87-93`) sees the initial default `vm.audiovm == sys-audio` and calls `self.on_property_set(...)`, adding protected tag `audiovm-sys-audio` to the new disposable.
  4. Next, `DispVM.__init__()` runs `self.clone_properties(template, ...)` (`dispvm.py:437-439`), which sets `_audiovm = None` (or `sys-audio-2`) directly via `_property_init()` (`qubes/__init__.py:785`) and fires only `clone-properties` (`qubes/__init__.py:789`), **not** `property-set:audiovm`. Then `self.tags.update(template.tags)` (`dispvm.py:451`) copies any `audiovm-sys-audio-2` tag from the template without removing `audiovm-sys-audio`.
  5. Because `AUDIO` has no `clone-properties` handler, the disposable keeps the stale `audiovm-sys-audio` tag (either alone when `audiovm=None`, or alongside `audiovm-sys-audio-2`).
  6. Even across a `qubesd` restart (for named disposables or saved XML), `AUDIO.on_domain_init_load()` (`ext/audio.py:87-93`) **still** fails to heal the stale tag:
     - When `vm.audiovm` is `None`, `if getattr(vm, "audiovm", None):` (line 89) is `False`, so stale `audiovm-sys-audio` is never removed.
     - When `vm.audiovm` is `sys-audio-2` and `vm.tags` contains both `audiovm-sys-audio` and `audiovm-sys-audio-2`, `if "audiovm-" + vm.audiovm.name not in vm.tags:` (line 90) is `False`, so the extra stale `audiovm-sys-audio` tag is never removed.
  7. Consequently, `sys-audio` matches `@tag:audiovm-sys-audio` policy rules (`admin.Events`, `admin.vm.List`, `admin.vm.CurrentState`, `admin.vm.property.Get +xid/+stubdom_xid/+audiovm`, etc.) against disposables explicitly configured with `audiovm=None` or another AudioVM.
- **Attacker-controlled data & vulnerable code:**
  A compromised `sys-audio` exploits the stale protected tag in `SystemInfoCache["domains"][disp]["tags"]` to pass qrexec policy checks on VMs that should not grant it access.
  ```python
  # qubes-core-admin/qubes/ext/audio.py:87-93
  @qubes.ext.handler("domain-init", "domain-load")
  def on_domain_init_load(self, vm, event):
      if getattr(vm, "audiovm", None):
          if "audiovm-" + vm.audiovm.name not in vm.tags:
              self.on_property_set(
                  vm, event, name="audiovm", newvalue=vm.audiovm
              )
  ```
- **Preconditions & unverified assumptions:**
  Requires an opt-in AudioVM setup (`default_audiovm=sys-audio` with policy rules matching `@tag:audiovm-sys-audio`, such as the standard `sys-audio` policy shown in `qubes/tests/integ/audio.py:137-146`) and a disposable template whose `audiovm` differs from `default_audiovm` (e.g., `audiovm=None` for an audio-isolated disposable). Under default Qubes OS (`default_audiovm=dom0`), the stale tag is `audiovm-dom0` which grants no non-dom0 qube extra access.
- **Decisive verification observation:**
  Configure `default_audiovm=sys-audio` and a disposable template with `audiovm=None` (and another with `audiovm=sys-audio-2`), create a `DispVM` from each, and inspect `disp.tags` both immediately and after reloading XML (`domain-load`). Pre-fix: `audiovm-sys-audio` is present in `disp.tags` in both cases and remains after `domain-load`, allowing `sys-audio` to pass `@tag:audiovm-sys-audio` policy evaluation for that disposable. Post-fix: `clone-properties` and `domain-load` strip stale `audiovm-*` tags whenever `vm.audiovm is None` or extra `audiovm-*` tags exist.
- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **Already reported (still unfixed in `r44` and `r43`).** Tracked in `ADV:49`, `QubesOS/qubes-issues#11371`, and open PR `QubesOS/qubes-core-admin#1014` (`sec:low`, covering missing `clone-properties` sync in `ext/audio.py` and `ext/gui.py`). The additional `on_domain_init_load` persistence gap on `domain-load` (when `audiovm is None` or two `audiovm-*` tags coexist) reinforces the need to fix `on_domain_init_load` alongside adding a `clone-properties` handler.
- **`r43` parity:**
  **Present in `r43`** with identical vulnerable code (`r43:qubes-core-admin/qubes/ext/audio.py:87-93`; file is byte-identical to `r44`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/ext/audio.py:AUDIO.on_domain_init_load`: checked `MicDeviceExtension.on_domain_init_load` (clean — checks `vm.audiovm` property directly), `AUDIO.on_property_set_default_audiovm`.
  - `qubesidx.py query "domain-init domain-load clone-properties audiovm guivm stale tag"`: hits `qubes/ext/gui.py:GUI.on_domain_init_load` (170-176 — **identical sibling defect** for `guivm-*` tags, skipping when `not guivm` or when an extra `guivm-*` tag coexists, and missing `clone-properties`) and `qubes/ext/relay.py:Relay.on_domain_init_load` (26-32 — same `if getattr(vm, "relayvm", None) and "relayvm-" + ... not in vm.tags:` pattern).
- **Confidence:** **high** — directly verified across `ext/audio.py:87-93`, `dispvm.py:420-451`, and `qubes/__init__.py:764-790`.

---

## LEAD Q44-G-0108-06 | qubes-core-admin/qubes/ext/audio.py:147 | `AUDIO.on_property_set_default_audiovm` omits `property-reset:default_audiovm`, leaving stale `audiovm-sys-audio` policy tags on all VMs after resetting `default_audiovm`

- **Trust boundary:** Compromised / decommissioned `sys-audio` (AudioVM) -> `dom0` / all default-AudioVM qubes via stale `@tag:audiovm-sys-audio` qrexec / Admin API policies.
- **Exact call chain:**
  1. On a system using an AudioVM (`qubes-prefs default_audiovm sys-audio`), every VM inheriting the default `audiovm` receives protected tag `audiovm-sys-audio` (via `on_property_set_default_audiovm` at `ext/audio.py:147-158`) and `/qubes-audio-domain-xid=<sys-audio xid>` in QubesDB.
  2. An administrator revokes `sys-audio` as the system default by resetting `default_audiovm` back to its default (`dom0`) via `qubes-prefs -D default_audiovm` or `admin.property.Reset+default_audiovm` (`qubes/api/admin.py:431-450`).
  3. `QubesAdminAPI._property_reset()` executes `delattr(self.app, "default_audiovm")` (`api/admin.py:449`).
  4. `property.__delete__()` (`qubes-core-admin/qubes/__init__.py:283-321`) fires `property-pre-reset:default_audiovm` and `property-reset:default_audiovm` (and deprecated `property-del:default_audiovm`), **never** `property-set:default_audiovm`.
  5. `AUDIO.on_property_set_default_audiovm()` (`qubes-core-admin/qubes/ext/audio.py:147-158`) listens **only** to `"property-set:default_audiovm"`, so the handler does not run at all (contrast with `Qubes.on_property_set_default_netvm` at `qubes/app.py:2037` and `Qubes.on_property_set_default_dispvm` at `qubes/app.py:2070`, which both subscribe to `"property-set:..."` AND `"property-reset:..."`).
  6. Every VM with default `audiovm` now reports `vm.audiovm == dom0`, yet still retains:
     - the protected policy tag `audiovm-sys-audio` (and lacks `audiovm-dom0`), persisted in `qubes.xml` and served live by `SystemInfoCache` (because no `domain-tag-delete`/`domain-tag-add` event fired);
     - stale `/qubes-audio-domain-xid` pointing to `sys-audio`'s Xen domid in running VMs (and stale stubdom audio target in HVM stubdoms).
  7. Until `qubesd` is restarted (or each VM's `audiovm` property is manually touched), the decommissioned/untrusted `sys-audio` continues to match `@tag:audiovm-sys-audio` qrexec/Admin API rules (`admin.Events`, `admin.vm.List`, `admin.vm.CurrentState`, `admin.vm.property.Get`, etc.) for every VM on the system, and running qubes/stubdoms keep routing audio to `sys-audio`.
- **Attacker-controlled data & vulnerable code:**
  A compromised `sys-audio` uses the retained `audiovm-sys-audio` tags in `SystemInfoCache` to continue exercising `@tag:audiovm-sys-audio` Admin API/qrexec permissions and receiving audio from running qubes after the user reset `default_audiovm`.
  ```python
  # qubes-core-admin/qubes/ext/audio.py:147-158
  @qubes.ext.handler("property-set:default_audiovm", system=True)
  def on_property_set_default_audiovm(
      self, app, event, name, newvalue, oldvalue=None
  ):
      for vm in app.domains:
          if hasattr(vm, "audiovm") and vm.property_is_default("audiovm"):
              vm.fire_event(
                  "property-set:audiovm",
                  name="audiovm",
                  newvalue=newvalue,
                  oldvalue=oldvalue,
              )
  ```
- **Preconditions & unverified assumptions:**
  Requires an opt-in `sys-audio` deployment where `default_audiovm` was set to `sys-audio` and subsequently reset with `qubes-prefs -D default_audiovm` / `admin.property.Reset+default_audiovm` (rather than explicitly set via `qubes-prefs default_audiovm dom0`). Also note: when `property-reset:default_audiovm` is handled, `newvalue` is not passed by `property.__delete__`, so the handler must resolve `newvalue = app.default_audiovm` (or fire `property-reset:audiovm` like `on_property_set_default_netvm` at `app.py:2047`).
- **Decisive verification observation:**
  Set `app.default_audiovm = sys_audio` (confirming `vm.tags` contains `audiovm-sys-audio`), then reset via `del app.default_audiovm` / `admin.property.Reset+default_audiovm`. Pre-fix: `vm.audiovm` becomes `dom0`, but `vm.tags` still contains `audiovm-sys-audio` (not `audiovm-dom0`), `SystemInfoCache` still advertises `audiovm-sys-audio` for `vm`, and running VMs keep `/qubes-audio-domain-xid=<sys-audio xid>`. Post-fix: handling `property-reset:default_audiovm` replaces `audiovm-sys-audio` with `audiovm-dom0`, updates `/qubes-audio-domain-xid`, and notifies running HVM stubdoms.
- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **New.** Zero hits for `property-reset:default_audiovm` or `property-reset:default_guivm` in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
- **`r43` parity:**
  **Present in `r43`** with identical vulnerable code (`r43:qubes-core-admin/qubes/ext/audio.py:147-158`; file is byte-identical to `r44`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/ext/audio.py:AUDIO.on_property_set_default_audiovm`: rank 5 hit `qubes-core-admin/qubes/ext/gui.py:GUI.on_property_set_default_guivm` (132-143) has the **exact same sibling bug** (handles only `"property-set:default_guivm"`, omitting `"property-reset:default_guivm"` — leaving stale `guivm-sys-gui` policy tags on all VMs when `default_guivm` is reset to `dom0` via `qubes-prefs -D default_guivm`). Rank 6 hit `qubes-core-admin/qubes/app.py:Qubes.on_property_set_default_dispvm` (2069-2135) correctly handles both `property-set` and `property-reset`.
  - `qubesidx.py query "property-set default_audiovm default_guivm property-reset tag sync"`: confirmed `ext/audio.py:147` and `ext/gui.py:132` are the two affected handlers.
- **Confidence:** **high** — verified end-to-end across `api/admin.py:431-450`, `qubes/__init__.py:283-321`, `app.py:1162-1176,2036-2075`, `ext/audio.py:147-158`, and `ext/gui.py:132-143`.
