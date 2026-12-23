# Security Leads: Q43-D-0057 (`qubes-core-admin/qubes/ext/admin.py:1-232`, tree `r43`)

## LEAD Q43-D-0057-01 | qubes-core-admin/qubes/ext/admin.py:48 | `PROTECTED_TAG_PREFIXES` omits `backup-restore-*` (and `disp-created-by-*`), enabling tag-based Admin API privilege escalation

- **Trust boundary & call chain:**
  - `untrusted backup / paranoid-restore DispVM (or limited GuiVM) -> dom0 (qubesd Admin API)`
  - `qubes-rpc-policy/85-admin-backup-restore.policy:18` allows `@tag:backup-restore-mgmt` to call `admin.vm.tag.Set *` against `@tag:backup-restore-in-progress` (target `dom0`).
  - `QubesAdminAPI.vm_tag_set` (`qubes-core-admin/qubes/api/admin.py:625-631`) -> `self.fire_event_for_permission()` (`qubes/api/__init__.py:231-237`) -> `AdminExtension.on_tag_set_or_remove` (`qubes-core-admin/qubes/ext/admin.py:80-90`) -> `self.dest.tags.add(self.arg)` (`qubes/api/admin.py:630`).
- **Attacker control, vulnerable code, and failure mode:**
  - Any non-`AdminVM` caller permitted `admin.vm.tag.Set` (for example a paranoid-restore disposable processing an untrusted backup, or a GUI domain with restricted global Admin API permissions) controls `arg` (the tag name).
  - Vulnerable code (`qubes-core-admin/qubes/ext/admin.py:48, 76-90`):
    ```python
    PROTECTED_TAG_PREFIXES = ("created-by-", "guivm-", "audiovm-", "relayvm-")
    ...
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
  - Because `"backup-restore-"` is missing from `PROTECTED_TAG_PREFIXES`, `on_tag_set_or_remove` permits a non-dom0 caller to set `backup-restore-mgmt`, `backup-restore-storage`, or remove `backup-restore-in-progress` (which blocks VM startup in `qubes/ext/backup_restore.py:37`). Under `85-admin-backup-restore.policy:5-26`, any qube tagged `backup-restore-mgmt` gains permanent permission to call `admin.vm.List` on all qubes, `admin.vm.Create.{AppVM,StandaloneVM,TemplateVM}`, `admin.vm.property.Get` for `provides_network`/`template_for_dispvms` on `@anyvm`, and full configuration/volume-import rights over any qube being restored in future paranoid restores.
  - Additionally, `"disp-created-by-"` (stamped by `qubes/api/admin.py:1352` alongside `"created-by-"`) is omitted from `PROTECTED_TAG_PREFIXES` (defense-in-depth: not matched in shipped default policies, but forgeable by any caller with `admin.vm.tag.Set` if a user/admin policy relies on `@tag:disp-created-by-*`).
- **Preconditions under Qubes OS defaults:**
  - Under default Qubes OS 4.3 policy, `85-admin-backup-restore.policy` is installed and active whenever a user runs `qvm-backup-restore --paranoid-mode` (a compromised restore disposable or crafted archive sets `backup-restore-mgmt` on a restored qube; once the restore finishes and `backup-restore-in-progress` is removed, the restored qube retains `backup-restore-mgmt`).
  - Separately, a non-default GUI domain configured with narrowed global permissions (`admin-global-permissions: ro`) and `admin-local-rwx` on itself can add `backup-restore-mgmt` to itself.
- **Decisive verification observation:**
  - Invoke `admin.vm.tag.Set+backup-restore-mgmt` from a non-dom0 qube allowed `admin.vm.tag.Set` (e.g., a qube tagged `backup-restore-mgmt` targeting a qube tagged `backup-restore-in-progress`, or a scoped management qube targeting itself). Observe `AdminExtension.on_tag_set_or_remove` returning without raising `PermissionDenied`, `backup-restore-mgmt` persisting on the target qube, and the target qube subsequently succeeding on `admin.vm.List` against `dom0`.
- **Duplicate check:**
  - **Already reported** in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: `ADV:02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation`, `QubesOS/qubes-issues#11358`, and open PR `QubesOS/qubes-core-admin#1032` (`[sec:low] Let only dom0 change backup-restore-* tags`). Note that `disp-created-by-` is not listed in `#1032`.
- **`r44` parity:**
  - **Present identically in `r44`:** `r44/qubes-core-admin/qubes/ext/admin.py:53, 109-123` has the exact same `PROTECTED_TAG_PREFIXES = ("created-by-", "guivm-", "audiovm-", "relayvm-")` and `on_tag_set_or_remove` logic.
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/ext/admin.py:AdminExtension.on_tag_set_or_remove` and `qubesidx.py query "PROTECTED_TAG_PREFIXES backup-restore-mgmt tag.Set PermissionDenied"` checked:
    - `qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.vm_tag_set` (622-631) and `vm_tag_remove` (633-645): delegate all tag-authorization restrictions to `fire_event_for_permission()`.
    - `qubes-core-admin/qubes/ext/backup_restore.py:BackupRestoreExtension.on_domain_pre_start` (33-40): relies on `backup-restore-in-progress` tag integrity.
    - `qubes-core-admin/qubes/ext/admin.py:AdminExtension.on_tag_add` (194-201): sibling bypass via `tag-created-vm-with` (see `LEAD Q43-D-0057-04`).
- **Confidence:** `high` — directly visible in `admin.py:48,83` and `85-admin-backup-restore.policy:5-26`, and previously verified live in tracker advisory 02.

---

## LEAD Q43-D-0057-02 | qubes-core-admin/qubes/ext/admin.py:167 | `filter_events` evaluates `domain-delete` after domain removal, rewriting missing target to `@default` and bypassing per-VM/`@tag`/`@type` deny rules

- **Trust boundary & call chain:**
  - `scoped admin.Events subscriber (e.g. limited GuiVM or management qube) -> dom0 (qubesd event stream, metadata/activity confidentiality boundary)`
  - Any domain deletion calls `VMCollection.__delitem__` (`qubes-core-admin/qubes/app.py:560-570`): line 567 executes `del self._dict[vm.qid]`, then line 568 calls `self.app.fire_event("domain-delete", vm=vm)`.
  - `SystemInfoCache.on_domain_delete` (`qubes-core-admin/qubes/api/internal.py:81-84`) invalidates `SystemInfoCache.cache = None`.
  - `QubesMgmtEventsDispatcher.app_handler` (`qubes-core-admin/qubes/api/admin.py:87-92`) invokes `AdminExtension.admin_events.filter_events` (`qubes-core-admin/qubes/ext/admin.py:147-182`) with `(self.app, "domain-delete", {"vm": vm})`.
  - `filter_events` extracts `dest = kwargs["vm"].name` (`admin.py:154`), fetches refreshed `system_info` (`admin.py:164-166`) which **no longer contains `dest`**, and creates `parser.Request("admin.Events", "+domain-delete", vm.name, dest, system_info=system_info, ...)` (`admin.py:167-175`).
  - `parser.Request.__init__` (`qubes-core-qrexec/qrexec/policy/parser.py:1013`) calls `IntendedTarget(dest).verify(system_info=system_info)` (`parser.py:442-449`), which sees `dest not in system_info["domains"]` and silently replaces `request.target` with `DefaultVM("@default")`.
- **Attacker control, vulnerable code, and failure mode:**
  - A compromised management/GUI qube with an active `admin.Events` stream to `dom0` receives `domain-delete` events (leaking the deleted qube's exact name and deletion timing) for qubes that the policy explicitly denies.
  - Vulnerable code (`qubes-core-admin/qubes/ext/admin.py:147-182`):
    ```python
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

            if not hasattr(vm, "app"):
                # process cleanup, do not send events anymore
                return False

            policy = self.policy_cache.get_policy()
            # TODO: cache system_info (based on last qubes.xml write time?)
            system_info = qubes.api.internal.SystemInfoCache.get_system_info(
                vm.app
            )
            request = parser.Request(
                "admin.Events",
                "+" + event.replace(":", "_"),
                vm.name,
                dest,
                system_info=system_info,
                ask_resolution_type=JustEvaluateAskResolution,
                allow_resolution_type=JustEvaluateAllowResolution,
            )
            try:
                resolution = policy.evaluate(request)
                # do not consider 'ask' as allow here,
                # this needs to be not interactive
                return isinstance(resolution, parser.AllowResolution)
            except parser.AccessDenied:
                return False
    ```
  - Verified against `r43`'s `qrexec.policy.parser`: once `request.target` becomes `DefaultVM("@default")`:
    - Explicit deny rules targeting the deleted qube by name (`vault`), tag (`@tag:secret`), or type (`@type:AppVM`) all return `False` on `match(DefaultVM("@default"))` (`parser.py:361, 555, 579`).
    - A subsequent catch-all rule `admin.Events * <caller> @anyvm allow target=dom0` (or `*`) matches `DefaultVM("@default")` because `AnyVM.match` returns `not is_dom0(other)` (`parser.py:519`, which is `True` for `"@default"`), and `Allow.evaluate` redirects `actual_target` to `dom0` (`parser.py:1188, 1212-1213`), returning `AllowResolution`!
    - Thus `filter_events` returns `True` and sends `domain-delete` (with `vm=<deleted_name>`) to the subscriber despite explicit deny rules blocking that qube.
    - Conversely, for allowlist policies (such as a scoped `sys-gui` with `admin.Events * sys-gui @tag:guivm-sys-gui allow target=dom0`), `TagVM.match(DefaultVM("@default"))` is `False`, so `sys-gui` never receives `domain-delete` events for its own deleted qubes (reliability/stale-UI bug).
    - Note also that handler order in `Emitter._fire_event` (`qubes/events.py:159-169`) is unordered across `SystemInfoCache.on_domain_delete` and `QubesMgmtEventsDispatcher.app_handler` (both added via `app.add_handler`), making the stale-vs-invalidated cache behavior nondeterministic when `SystemInfoCache.cache` happened to be populated before `domain-delete`; whenever `SystemInfoCache.on_domain_delete` runs first (or cache was already `None`), the deleted VM is guaranteed absent from `system_info`.
- **Preconditions under Qubes OS defaults:**
  - Requires a non-dom0 qube authorized to subscribe to `admin.Events` on `dom0` (opt-in: e.g., a management qube or GUI domain with a deny-list policy like `admin.Events * mgmt vault deny` followed by `admin.Events * mgmt @anyvm allow target=dom0`, as standard in `include/admin-global-ro` / `include/admin-local-ro` with `target=dom0`). Not reachable by ordinary default AppVMs (which are denied `admin.Events`).
- **Decisive verification observation:**
  - Configure a policy with `admin.Events * <sub_vm> dom0 allow target=dom0`, `admin.Events * <sub_vm> <hidden_vm> deny`, and `admin.Events * <sub_vm> @anyvm allow target=dom0`. Subscribe `<sub_vm>` to `admin.Events` targeting `dom0`, ensure `SystemInfoCache` is invalidated (normal on `domain-delete`), and delete `<hidden_vm>`. Observe `<sub_vm>` receiving the `domain-delete` event carrying `vm=<hidden_vm>` even though all other events for `<hidden_vm>` are denied.
- **Duplicate check:**
  - **New** — zero hits in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
- **`r44` parity:**
  - **Present identically in `r44`:** `r44/qubes-core-admin/qubes/ext/admin.py:160-173` delegates to `policy_allows()` (`admin.py:192-217`), which still calls `SystemInfoCache.get_system_info(source.app)` and `parser.Request(...)`, while `r44/qubes-core-admin/qubes/app.py:844-845` still removes the VM before firing `domain-delete` and `r44/qubes-core-qrexec/qrexec/policy/parser.py:454-461` still rewrites unknown targets to `DefaultVM("@default")`.
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/ext/admin.py:AdminExtension.admin_events.filter_events` and `qubesidx.py query "Request policy evaluate DefaultVM deleted domain system_info"` checked:
    - `r44/qubes-core-admin/qubes/ext/admin.py:AdminExtension.admin_vm_stats` (177-190) -> `filter_stats` -> `policy_allows(vm, "admin.vm.Stats", "+", dest)`: in `QubesAdminAPI._send_stats_single` (`qubes/api/admin.py:2072-2088`), `id_to_name_map` caches `vm_id -> name` for a domain that may have just been deleted from `app.domains` while Xen/libvirt briefly still returns stats, which would hit the same `IntendedTarget.verify -> @default` rewrite in `r44`'s `policy_allows`!
    - `qubes-core-admin/qubes/ext/admin.py:AdminExtension.admin_vm_list.filter_vms` (115-131): iterates `self.app.domains` with a synchronized `system_info` snapshot, so `dest_vm.name` is present in `system_info["domains"]`.
- **Confidence:** `high` — verified directly by executing `r43`'s `qrexec.policy.parser.StringPolicy.evaluate` against `Request("admin.Events", "+domain-delete", "mgmt-vm", "vault", system_info=...)` after removing `vault` from `system_info["domains"]`.

---

## LEAD Q43-D-0057-03 | qubes-core-admin/qubes/ext/admin.py:118 | `admin_vm_list` forwards `admin.backup.Info`'s profile-name argument into the `admin.vm.List` policy check (`"+" + arg`), bypassing `+`-specific deny rules

- **Trust boundary & call chain:**
  - `scoped management / GUI qube allowed admin.backup.Info -> dom0 (qubesd Admin API, VM-list disclosure boundary)`
  - `QubesAdminAPI.backup_info` (`qubes-core-admin/qubes/api/admin.py:2033-2050`) enforces `self.dest.name == "dom0"` and non-empty `self.arg` (the backup profile name, e.g., `myprofile`), then calls `domains = self.fire_event_for_filter(self.app.domains)` (`admin.py:2038`).
  - `AdminExtension.admin_vm_list` (`qubes-core-admin/qubes/ext/admin.py:94-133`) handles both `"admin-permission:admin.vm.List"` and `"admin-permission:admin.backup.Info"` and passes `arg` directly into `filter_vms` (`admin.py:115-131`).
  - `filter_vms` evaluates `parser.Request("admin.vm.List", "+" + arg, vm.name, dest_vm.name, ...)` (`admin.py:116-124`), and `backup.get_backup_summary(filtered_domains=domains)` (`qubes-core-admin/qubes/backup.py:573-580`) prints all matching VM names under `"VMs not selected for backup:"`.
- **Attacker control, vulnerable code, and failure mode:**
  - The caller invokes `admin.backup.Info+<profile>` on `dom0`; `arg` is `<profile>` (non-empty), whereas `admin.vm.List` itself strictly enforces `not self.arg` (`qubes/api/admin.py:133`), so valid `admin.vm.List` calls only ever have argument `"+"`.
  - Vulnerable code (`qubes-core-admin/qubes/ext/admin.py:94-133`):
    ```python
        @qubes.ext.handler(
            "admin-permission:admin.vm.List",
            "admin-permission:admin.backup.Info",
        )
        def admin_vm_list(self, vm, event, arg, **kwargs):
            ...
            def filter_vms(dest_vm):
                request = parser.Request(
                    "admin.vm.List",
                    "+" + arg,
                    vm.name,
                    dest_vm.name,
                    system_info=system_info,
                    ask_resolution_type=JustEvaluateAskResolution,
                    allow_resolution_type=JustEvaluateAllowResolution,
                )
    ```
  - When `admin_vm_list` runs for `admin.backup.Info+<profile>`, `filter_vms` queries the policy for service `"admin.vm.List"` with argument `"+<profile>"` instead of `"+"`:
    1. **Policy bypass (confidentiality leak):** If an administrator restricts a management/GUI qube using an exact empty-argument deny rule `admin.vm.List + <src> <secret_vm> deny` (the canonical syntax for no-arg services in qrexec policy, matching actual `admin.vm.List` calls) ahead of a wildcard allow rule `admin.vm.List * <src> @anyvm allow target=dom0` (as generated by `generate-admin-policy` line 64 using `!include-service admin.vm.List * ...`), the deny rule fails to match `argument="+<profile>"`, falls through to the wildcard allow rule, and discloses `<secret_vm>` in `admin.backup.Info`'s `"VMs not selected for backup:"` section. (Note also that `backup.get_backup_summary` lines 513-550 always prints all VMs inside `self._files_to_backup` without filtering them by `filtered_domains`, though that sits outside this chunk in `qubes/backup.py`.)
    2. **False denial (functional bug):** Conversely, if a policy uses `admin.vm.List + <src> @tag:guivm-<src> allow target=dom0` (using `+` instead of `*` because `admin.vm.List` takes no argument), `admin.backup.Info+<profile>` fails to match and hides every unselected VM.
- **Preconditions under Qubes OS defaults:**
  - Requires a non-dom0 qube authorized to call `admin.backup.Info+<profile>` on `dom0` (opt-in management/GUI qube) and an `admin.vm.List` policy that specifies `+` on a deny rule above a `*` allow rule. Ordinary default AppVMs cannot call `admin.backup.Info`.
- **Decisive verification observation:**
  - Configure a policy with `admin.vm.List + <src> <hidden_vm> deny` and `admin.vm.List * <src> @anyvm allow target=dom0` (plus `admin.backup.Info +testprofile <src> dom0 allow target=dom0`). Observe that `admin.vm.List` from `<src>` omits `<hidden_vm>`, whereas `admin.backup.Info+testprofile` includes `<hidden_vm>` in `"VMs not selected for backup:"`.
- **Duplicate check:**
  - **New** — zero hits in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (merged upstream PR `QubesOS/qubes-core-admin#872` specifically decided `filter_vms` should evaluate `admin.vm.List` because `admin.backup.Info`'s argument is the backup profile name, but overlooked that `"+" + arg` still forwarded `admin.backup.Info`'s profile-name argument into the `admin.vm.List` request).
- **`r44` parity:**
  - **Present identically in `r44`:** `r44/qubes-core-admin/qubes/ext/admin.py:127-146` still calls `self.policy_allows(vm, "admin.vm.List", "+" + arg, dest_vm.name)`.
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/ext/admin.py:AdminExtension.admin_vm_list.filter_vms` and `qubesidx.py query "admin.vm.List admin.backup.Info filter_vms argument"` checked:
    - `r44/qubes-core-admin/qubes/ext/admin.py:AdminExtension.admin_vm_stats` (177-190): correctly passes literal `"+"` (`self.policy_allows(vm, "admin.vm.Stats", "+", dest)`), not `"+" + arg`.
    - No other `admin-permission:*` handler reuses one service's `arg` when evaluating another service.
- **Confidence:** `high` — verified directly with `r43`'s `qrexec.policy.parser.StringPolicy.evaluate` (`arg=""` denied, `arg="myprofile"` allowed).

---

## LEAD Q43-D-0057-04 | qubes-core-admin/qubes/ext/admin.py:194 | `on_tag_add` stamps arbitrary `tag-created-vm-with` tokens without checking `PROTECTED_TAG_PREFIXES` and crashes with `KeyError` on deleted creators

- **Trust boundary & call chain:**
  - `untrusted backup / paranoid-restore DispVM or scoped management qube -> dom0 (qubesd tag & VM-creation logic)`
  - Path A (protected-tag bypass): A non-dom0 actor with `admin.vm.feature.Set` on a qube `C` (e.g., paranoid-restore disposable via `85-admin-backup-restore.policy:15` on a restored qube, or a scoped management qube) sets `C.features["tag-created-vm-with"] = "created-by-dom0 guivm-sys-gui backup-restore-mgmt ..."` (`on_feature_set_or_remove` does not block `tag-created-vm-with`). When `C` later creates a VM (`QubesAdminAPI.vm_create` at `qubes/api/admin.py:1312` or `create_disposable` at `admin.py:1351`), or when a DispVM inherits `created-by-<C>` from a template (`qubes/vm/dispvm.py:405`), `Tags.add("created-by-<C>")` (`qubes/vm/__init__.py:186`) fires `domain-tag-add:created-by-<C>` -> `AdminExtension.on_tag_add` (`qubes-core-admin/qubes/ext/admin.py:194-201`) -> `vm.tags.add(tag_with_single)` directly, bypassing `on_tag_set_or_remove`.
  - Path B (deleted-creator crash / partial VM creation): If `C` was deleted after creating a template `T` (which still carries `created-by-<C>`), creating a DispVM from `T` runs `self.tags.update(template.tags)` (`qubes/vm/dispvm.py:405`), firing `domain-tag-add:created-by-<C>` -> `on_tag_add` line 198 `vm.app.domains[tag.partition("created-by-")[2]]` -> unhandled `KeyError`. Similarly, if `tag-created-vm-with` contains characters rejected by `Tags.add` (`qubes/vm/__init__.py:180-182`), `vm.tags.add` raises `ValueError` at `qubes/api/admin.py:1312` **before** the `try/except` rollback block at lines 1314-1319, leaving an orphaned VM entry in `app.domains` without disk volumes.
- **Attacker control, vulnerable code, and failure mode:**
  - Vulnerable code (`qubes-core-admin/qubes/ext/admin.py:194-201`):
    ```python
        @qubes.ext.handler("domain-tag-add:created-by-*")
        def on_tag_add(self, vm, event, tag, **kwargs):
            """Add extra tags based on creators 'tag-created-vm-with' feature"""
            # pylint: disable=unused-argument
            created_by = vm.app.domains[tag.partition("created-by-")[2]]
            tag_with = created_by.features.get("tag-created-vm-with", "")
            for tag_with_single in tag_with.split():
                vm.tags.add(tag_with_single)
    ```
  - `on_tag_add` performs no check against `PROTECTED_TAG_PREFIXES` (nor `backup-restore-*`), no `KeyError` check for missing `created_by`, and no error isolation on invalid tag tokens. (Note: `qubes/ext/admin.py` also lacks recursion defense if a creator sets `tag-created-vm-with` to `"created-by-<other>"`, chaining another qube's `tag-created-vm-with` and `set-created-guivm` via `qubes/ext/gui.py:238-247`; Python's `if elem in self: return` at `qubes/vm/__init__.py:183` prevents infinite self-loops, but multi-hop chaining across other domains works!)
- **Preconditions under Qubes OS defaults:**
  - Path A requires an attacker who can set `tag-created-vm-with` on a qube that subsequently creates VMs (e.g., paranoid backup restore setting `tag-created-vm-with` on a restored qube that later gets VM-creation rights, or a limited GUI/management qube that has `admin.vm.feature.Set` on itself and `admin.vm.Create.*` / `CreateDisposable` rights). Note: in tracker `RETRACTED-03`, an unassisted full escalation chain via paranoid restore alone was retracted because restored qubes don't start with VM-creation privileges unless `backup-restore-mgmt` (Lead 01) is also forged, and PR `#1010` was closed because filtering protected tags inside `on_tag_add` conflicted with dom0 intentionally placing `backup-restore-in-progress` in `tag-created-vm-with` for paranoid restore.
  - Path B occurs whenever any disposable is spawned from a template whose original creator qube (`created-by-<X>`) no longer exists.
- **Decisive verification observation:**
  - Set `tag-created-vm-with="created-by-dom0 guivm-dom0"` on a non-dom0 management qube `M` (which itself is forbidden by `on_tag_set_or_remove` from setting those tags via `admin.vm.tag.Set`), then have `M` create a VM or DispVM via the Admin API; observe `on_tag_add` stamping `created-by-dom0` and `guivm-dom0` onto the created VM (and chaining `dom0`'s `tag-created-vm-with`/`set-created-guivm`). For Path B, add `created-by-deletedvm` to a disposable template and spawn a DispVM; observe unhandled `KeyError: 'deletedvm'`.
- **Duplicate check:**
  - **Already reported** in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
    - Protected-tag bypass in `on_tag_add`: `QubesOS/qubes-issues#11317` (closed), `ADV:RETRACTED-03` + `ADV:02-MEDIUM`, and closed PR `QubesOS/qubes-core-admin#1010` (closed 16 Dec because filtering inside `on_tag_add` broke legitimate dom0 use of `tag-created-vm-with` for `backup-restore-in-progress`; the proper fix boundary is restricting who can set `tag-created-vm-with` and `set-created-guivm` rather than stripping dom0-configured tags).
    - Deleted-creator `KeyError`: open PR `QubesOS/qubes-core-admin#1025` (`[open/bug:mid] Tolerate created-by-* tags naming removed qubes`).
- **`r44` parity:**
  - **Present identically in `r44`:** `r44/qubes-core-admin/qubes/ext/admin.py:227-234` is line-for-line identical.
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/ext/admin.py:AdminExtension.on_tag_add` and `qubesidx.py query "tag-created-vm-with domain-tag-add created-by- tags.add"` found exact sibling:
    - `qubes-core-admin/qubes/ext/gui.py:GUI.set_guivm_on_created_by` (r43 lines 238-247, r44 lines 210-218): also hooks `domain-tag-add:created-by-*`, performs `created_by = vm.app.domains[tag.partition("created-by-")[2]]` without `KeyError` guard, and sets `vm.guivm` from `created_by.features["set-created-guivm"]`.
- **Confidence:** `medium` — the code path and behavior are verified (`high` technically), rated `medium` overall because the protected-tag bypass requires `admin.vm.feature.Set` on a VM creator (and a naive filter in `on_tag_add` breaks legitimate dom0 `tag-created-vm-with` usage), and both sub-issues are already tracked upstream.

---

## LEAD Q43-D-0057-05 | qubes-core-admin/qubes/ext/admin.py:209 | `on_device_attach` `devices_denied` check bypassed by caller-controlled `mode != "manual"` payload and by uppercase/overlong/unknown `DeviceInterface` values from `sys-usb`

- **Trust boundary & call chain:**
  - Boundary 1 (`scoped management/GUI qube with admin.vm.device.*.Attach -> dom0`): `QubesAdminAPI.vm_device_attach` (`qubes-core-admin/qubes/api/admin.py:1653-1667`) deserializes `assignment = DeviceAssignment.deserialize(untrusted_payload, expected_device=dev)` (line 1656) and passes `mode=assignment.mode.value` (line 1661) into `self.fire_event_for_permission(...)` -> `AdminExtension.on_device_attach` (`qubes-core-admin/qubes/ext/admin.py:209-232`), then calls `await self.dest.devices[devclass].attach(assignment)` (`qubes/devices.py:181-231`), which never checks `assignment.mode` or `devices_denied`.
  - Boundary 2 (`compromised sys-usb -> dom0/target AppVM`): `sys-usb` writes `/qubes-usb-devices/<port>/interfaces` in its own QubesDB -> `USBDevice._load_interfaces_from_qubesdb` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:244-261`) constructs `DeviceInterface(self._sanitize(ifc, safe_chars=string.hexdigits), devclass="usb")` without lowercasing or bounding length to 6 chars (or returns `[DeviceInterface.unknown()]` i.e. `?******` when empty) -> `AdminExtension.on_device_attach` (`admin.py:227-232`) evaluates `pattern.matches(devint)` (`qubes/device_protocol.py:915-934`).
- **Attacker control, vulnerable code, and failure mode:**
  - Vulnerable code (`qubes-core-admin/qubes/ext/admin.py:209-232`):
    ```python
        def on_device_attach(self, vm, event, dest, arg, device, mode, **kwargs):
            # pylint: disable=unused-argument,too-many-positional-arguments
            # ignore auto-attachment
            if mode != "manual":
                return

            # check if any presented interface is on denied list
            denied = set(DeviceInterface.from_str_bulk(dest.devices_denied))
            if not denied:
                return

            if not isinstance(device, DeviceInfo):
                # failed to load full device info, so we cannot verify its
                # interfaces against the denied list -> reject.
                raise qubes.exc.PermissionDenied(
                    "Could not load interfaces to verify against denied list"
                )

            for pattern in denied:
                for devint in device.interfaces:
                    if pattern.matches(devint):
                        raise qubes.exc.PermissionDenied(
                            f"Device exposes a banned interface: {devint}"
                        )
    ```
  - Three weaknesses converge in `on_device_attach`:
    1. **Caller-controlled `mode` bypass (line 212):** `DeviceAssignment.deserialize` accepts `mode='auto-attach'`, `mode='required'`, or `mode='ask-to-attach'` from the caller's `untrusted_payload`, causing `mode != "manual"` to return immediately and skip `devices_denied` even though `DeviceCollection.attach` executes the live attachment regardless of `mode`.
    2. **Case-sensitive and length-sensitive interface matching (line 229):** `_setter_denied_list` (`qubes/vm/qubesvm.py:155`) restricts `dest.devices_denied` patterns to lowercase hex (`[bump*][0-9a-f*]{6}`), whereas `USBDevice._load_interfaces_from_qubesdb` allows uppercase `A-F` (`string.hexdigits`) and arbitrary token lengths (>6 chars; `DeviceInterface.__init__` only prints to `stderr` at `qubes/device_protocol.py:751-757`). `DeviceInterface.matches` (`device_protocol.py:925-934`) compares `len(pattern) != len(candidate)` and exact character equality (`patt != cand`), so `DeviceInterface("u03010a").matches(DeviceInterface("03010A", "usb"))` and `DeviceInterface("u03****").matches(DeviceInterface("03010100", "usb"))` both return `False`, silently bypassing `devices_denied`. Likewise, an empty `/interfaces` entry yields `DeviceInterface.unknown()` (`?******`), which does not match `u******` (only `*******` matches it).
    3. **`isinstance(device, DeviceInfo)` does not exclude `UnknownDevice` (line 220):** `UnknownDevice` inherits from `DeviceInfo` (`qubes/device_protocol.py:1252`), though `load_device_info` currently converts `UnknownDevice` to `VirtualDevice` (`qubes/api/admin.py:1603-1604`) and `DeviceCollection.attach` independently rejects `UnknownDevice` (`qubes/devices.py:207`).
- **Preconditions under Qubes OS defaults:**
  - `devices_denied` must be configured on `dest` (default is `""`, empty).
  - For mechanism (1), the caller must be authorized for `admin.vm.device.<bus>.Attach` on `dest`. Note that Qubes maintainer `@marmarek` closed `QubesOS/qubes-issues#11323` explaining that `devices_denied` is intended as a UI guard against accidental manual attachment rather than a hard security policy against authorized API callers or auto-attachments.
  - For mechanism (2), `sys-usb` must be compromised (and a compromised `sys-usb` can already lie about a USB device's advertised interface class in QubesDB regardless of casing/length, so this does not create a new trust-boundary violation by itself, though it undermines defense-in-depth / honest-sys-usb malformed-descriptor handling).
- **Decisive verification observation:**
  - Set `dest.devices_denied = "u03010a"` (or `"u03****"`). (1) Call `admin.vm.device.usb.Attach` with payload `b"mode='auto-attach'"` and observe `on_device_attach` returning without raising `PermissionDenied`. (2) With `mode='manual'`, expose a USB device whose QubesDB `/interfaces` holds `b":03010A:"` or `b":03010100:"` and observe `pattern.matches(devint)` returning `False` so `on_device_attach` permits attachment.
- **Duplicate check:**
  - **Already reported / retracted as non-security by maintainer:**
    - Mechanism (1) (`mode != "manual"`): reported in `QubesOS/qubes-issues#11323`, closed as intended behavior by `@marmarek`, retracted in `/srv/lanes/qubeswave/ref/tracker/advisories/retracted/RETRACTED-19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md`.
    - Mechanism (2) (uppercase/overlong USB `interfaces`): documented in `/srv/lanes/qubeswave/ref/tracker/work/EXP-U2/finding-01/report.md` and assessed in `docs/uncovered-territories-coverage-2026-12-12.md:127` as not a security boundary because the USB backend already controls what interfaces it reports.
- **`r44` parity:**
  - **Present identically in `r44`:** `r44/qubes-core-admin/qubes/ext/admin.py:236-265` and `r44/qubes-core-admin/qubes/device_protocol.py:748-786, 918-937` are unchanged.
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/ext/admin.py:AdminExtension.on_device_attach` and `qubesidx.py query "devices_denied DeviceInterface from_str_bulk matches"` checked:
    - `qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.vm_device_attach` (1644-1667): source of untrusted `mode` passed to `on_device_attach`.
    - `qubes-core-admin/qubes/devices.py:DeviceCollection.attach` (181-231): does not re-check `devices_denied` or `mode`.
    - `qubes-core-admin/qubes/device_protocol.py:DeviceInterface.__init__` (748-786) and `matches` (915-934): root cause of case-sensitivity and >6-char length mismatch.
- **Confidence:** `low` (as a security vulnerability, because maintainer clarified `devices_denied` is a UI manual-attach guard and a compromised `sys-usb` already controls reported interfaces; `high` as a code-level logic/matching bug).

---

## Context Note (r43-specific omission outside the 12 functions)

Comparing `r43` against `r44` (`r44/qubes-core-admin/qubes/ext/admin.py:177-190`) shows `r43/qubes-core-admin/qubes/ext/admin.py` lacks an `admin-permission:admin.vm.Stats` handler, so `QubesAdminAPI.vm_stats` (`qubes/api/admin.py:2111`) receives no per-qube filter on `r43` and streams CPU/memory stats of all running qubes to any caller allowed `admin.vm.Stats` on `dom0` (such as a GUI domain with `admin-global-permissions: ro`). This is already documented in `/srv/lanes/qubeswave/history.tsv` (`ADV:89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes`) and fixed in `r44`.
