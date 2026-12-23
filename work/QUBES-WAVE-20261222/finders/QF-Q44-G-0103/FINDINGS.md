# Security Audit Findings — Chunk Q44-G-0103

## LEAD Q44-G-0103-01 | qubes-core-admin/qubes/api/admin.py:370 | Unchecked VMProperty assignment/reset bypasses PROTECTED_TAG_PREFIXES (guivm/audiovm/relayvm), breaks GUI/Audio/Relay isolation, and leaks hidden VM existence/class

- **Trust boundary & exact call chain:**
  - **Boundary 1 (default policy):** Compromised paranoid backup-restore DispVM (`@tag:backup-restore-mgmt`, parsing an untrusted backup archive) -> `dom0` (`qubesd` Admin API) via default `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:20` (`admin.vm.property.Set * @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0`).
  - **Boundary 2 (opt-in scoped GUI / management domain):** Compromised scoped GUI domain (`sys-gui` / `sys-gui-gpu` / `sys-gui-vnc` with `admin-local-rwx` on `@tag:guivm-<name>`) or delegated management VM (`admin-local-rwx` on `@tag:created-by-<name>`) -> `dom0` (`qubesd`, `qubes-guid`, `pacat-simple-vchan`) and out-of-scope qubes (`vault`, hidden TemplateVMs/NetVMs, other GUI domains).
  - **Call chain:**
    - `QubesDaemonProtocol.respond` (`qubes-core-admin/qubes/api/__init__.py:514-522`) -> `AbstractQubesAPI.execute` (`qubes/api/__init__.py:287-315`) ->
    - `QubesAdminAPI.vm_property_set` (`qubes/api/admin.py:344-356`) -> `QubesAdminAPI._property_set` (`qubes/api/admin.py:370-380`) -> `VMProperty.__set__` (`qubes/vm/__init__.py:725-765`) ->
    - `GUI.on_property_set` (`qubes/ext/gui.py:114-129`), `AUDIO.on_property_set` (`qubes/ext/audio.py:55-68,120-141`), `Relay.on_property_set` (`qubes/ext/relay.py:49-65`), and `MicDeviceExtension.on_property_set` (`qubes-gui-daemon/qubesguidaemon/mic.py:205-242`).
    - Parallel reset path: `QubesAdminAPI.vm_property_reset` (`qubes/api/admin.py:419-429`) -> `QubesAdminAPI._property_reset` (`qubes/api/admin.py:443-450`) -> `GUI.on_property_reset` (`qubes/ext/gui.py:109-112`), `AUDIO.on_property_reset` (`qubes/ext/audio.py:95-98`), `Relay.on_property_reset` (`qubes/ext/relay.py:44-47`).

- **Attacker-controlled inputs, vulnerable code, and failure mode:**
  - The caller controls `self.arg` (any property name on `self.dest`, including `guivm`, `audiovm`, `relayvm`, `template`, `netvm`, `default_dispvm`, `management_dispvm`) and `untrusted_payload` (any syntactically valid VM name).
  - Vulnerable code (`qubes-core-admin/qubes/api/admin.py:370-380` and `443-450`):
    ```python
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
    def _property_reset(self, dest):
        if self.arg not in dest.property_list():
            raise qubes.exc.QubesNoSuchPropertyError(dest, self.arg)

        self.fire_event_for_permission()

        delattr(dest, self.arg)
        self.app.save()
    ```
  - Meanwhile `AdminExtension` (`qubes-core-admin/qubes/ext/admin.py:37-40,52,68-78,108-121`) explicitly forbids non-dom0 callers from adding or removing `PROTECTED_TAG_PREFIXES = ("created-by-", "guivm-", "audiovm-", "relayvm-")` via `admin.vm.tag.Set`/`Remove`, yet `PROHIBITED_PROPERTIES` only lists `["allowed_reboots_counter", "active_template"]` and imposes **no check** on `guivm`, `audiovm`, `relayvm`, or target-VM authorization for any `VMProperty`.
  - **What goes wrong:**
    1. **Direct bypass of `PROTECTED_TAG_PREFIXES` and GUI/Audio/Relay isolation:** Calling `admin.vm.property.Set+guivm` with payload `b"dom0"` (or another GUI domain) — or `admin.vm.property.Reset+guivm` when `app.default_guivm` is `dom0` — triggers `GUI.on_property_set` (`qubes/ext/gui.py:114-129`), which strips `guivm-<old>` and adds the protected tag `guivm-dom0` (or `guivm-<other>`). Starting the qube then connects it directly to dom0's GUI daemon / Xorg (exposing dom0 GUI attack surface from a compromised GUI domain or an untrusted paranoid-restored backup, or injecting the qube into another GUI domain's `@tag:guivm-<other>` scope). Identically, `Set+audiovm` / `Reset+audiovm` stamps `audiovm-dom0` / `audiovm-<any>` and re-points `/qubes-audio-domain-xid`, and on a `RemoteVM`, `Set+relayvm` stamps `relayvm-<any>` and changes which local qube may impersonate the `RemoteVM` as `requested_source` in `qrexec/policy/parser.py:456-477`.
    2. **Cross-component composition to hijack dom0/sys-audio microphone access (`qubes-gui-daemon/qubesguidaemon/mic.py:205-242`):** Because `Set+audiovm` lets a scoped GUI/admin domain temporarily set a running qube's `audiovm` to itself (the attacker's VM), write `/audio-input-config/<vm> = "1"` in its own QubesDB, and then call `Set+audiovm` -> `dom0` (or `sys-audio`), `MicDeviceExtension.on_property_set` copies `"1"` straight into `dom0`/`sys-audio`'s QubesDB without `admin.vm.device.mic.Attach` permission or `devices_denied` enforcement.
    3. **Out-of-scope TemplateVM / NetVM attachment & hidden-VM existence/class oracle:** A scoped caller denied `admin.vm.List` on hidden qubes can set `dest.template = <hidden TemplateVM>` (reading that template's root volume by booting `dest`) or `dest.netvm = <hidden NetVM>`. Even when assignment fails due to class mismatch, `VMProperty.__set__` (`qubes/vm/__init__.py:745-764`) returns distinct `QubesPropertyValueError` messages (`"Can't set ... to non-existing qube X"` vs `"wrong VM class: domains['X'] is of type AppVM and not TemplateVM"`), enumerating the existence and exact class of every hidden qube on the system.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Under Qubes OS defaults, `85-admin-backup-restore.policy:20` grants `admin.vm.property.Set *` to `@tag:backup-restore-mgmt` on `@tag:backup-restore-in-progress` whenever a user runs `qvm-backup-restore --paranoid-mode`. Setting `guivm=dom0`/`audiovm=dom0` impacts users running a non-dom0 GUI or Audio domain (opt-in) who restore an untrusted backup in paranoid mode; setting `guivm=<other-vm>` or `audiovm=<other-vm>` works on every system.
  - The GUI-domain isolation breakout, `MicDeviceExtension` bounce, cross-scope `template`/`netvm` attach, and existence/class oracle apply to opt-in scoped GUI domains (`sys-gui` with `admin-local-rwx` and restricted global permissions) or delegated management qubes (`admin-local-rwx` on `@tag:created-by-*`). Note that the shipped Salt pillar for `sys-gui` currently grants global `rwx` by default (`ADV:84`), so the privilege-escalation boundary applies when the user restricts `sys-gui` to local scope or sets up a scoped management VM.
  - Assumption not verified live (source review only): whether `qvm-backup-restore` client post-restore steps reset `guivm`/`audiovm` (in paranoid mode the restore runs inside the untrusted DispVM itself, so dom0 does not reset properties after the DispVM finishes).

- **Decisive verification observation:**
  - From a non-dom0 caller granted only `admin.vm.property.Set` and `admin.vm.property.Reset` on a single qube `work` (and explicitly denied `admin.vm.tag.Set` on `guivm-*`/`audiovm-*` and denied `admin.vm.List` on `vault` and `dom0`):
    1. Calling `admin.vm.tag.Set+guivm-dom0` on `work` fails with `PermissionDenied`, whereas calling `admin.vm.property.Set+guivm` with payload `dom0` (or `admin.vm.property.Reset+guivm` when `default_guivm=dom0`) succeeds, changes `work.guivm` to `dom0`, and leaves `guivm-dom0` present in `work.tags`.
    2. Calling `admin.vm.property.Set+template` on `work` with a non-existent name returns `"Can't set template to non-existing qube ..."`, while calling it with an existing hidden `AppVM` name (`vault`) returns `"wrong VM class: domains['vault'] is of type AppVM and not TemplateVM"`.
    3. On a running qube `work`, bouncing `work.audiovm` to the attacker's running VM (with `/audio-input-config/work` set to `1` in the attacker's QubesDB) and then to `dom0` (or `sys-audio`) writes `b'1'` to `/audio-input-config/work` in `dom0`'s (or `sys-audio`'s) QubesDB.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **New.** Checked `history.tsv`, `ADV:02`, `ADV:11`, `ADV:23`, `ADV:89`, `ADV:92`, `WORKAROUNDS.md:563-570`, and `docs/audits/dom0-core-and-xen-notes-2026-12-13.md`.
  - `qubes-issues#11414` / `qubes-core-admin#1033` only concerned setting `default_dispvm` during paranoid backup restore (closed as intended behavior) and did not involve `PROTECTED_TAG_PREFIXES` (`guivm`/`audiovm`/`relayvm`), GUI/Audio/Relay isolation breakout, `MicDeviceExtension` QubesDB injection, or the existence/class oracle.
  - `ADV:23` documented `MicDeviceExtension.on_property_set` trusting `oldvalue.untrusted_qdb` but assumed `sys-audio` was already compromised AND a dom0 admin manually switched `audiovm`; it did not identify the `admin.vm.property.Set+audiovm` self-bounce from a non-`sys-audio` caller.
  - `WORKAROUNDS.md:563-570` hardens `85-admin-backup-restore.policy` against `autostart`, `installed_by_rpm`, `ip`, `ip6`, `virt_mode`, `kernel`, `provides_network` — it does **not** block `guivm`, `audiovm`, `relayvm`, `template`, `netvm`, or `management_dispvm`.
  - `docs/audits/dom0-core-and-xen-notes-2026-12-13.md:77` stated in passing that `VMProperty` targets are not policy-checked in `admin.vm.property.Set` and treated it as clean/by-design without noticing the protected-tag bypass, GUI/Audio breakout, or class oracle.

- **Comparison with `r43`:**
  - **Same vulnerable code in `r43`:** `qubes-core-admin/qubes/api/admin.py:309-319` (`_property_set`) and `364-371` (`_property_reset`), with `qubes/ext/admin.py:48,80-90` protecting `("created-by-", "guivm-", "audiovm-", "relayvm-")` on tags only (and `r43` does not even have `PROHIBITED_PROPERTIES` yet).

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 8 r44:qubes-core-admin/qubes/api/admin.py:QubesAdminAPI._property_set`: checked `property_set` (`358-368`, global-rwx only), `vm_property_set` (`344-356`, covered here), `_property_reset` (`443-450`, covered here), `_property_get` (`219-225`, read-only), `qubes/__init__.py:property.__set__` (`230-281`), and `qubes/ext/admin.py:AdminExtension.on_property_set_or_reset` (`67-79`) / `on_property_set_or_remove` (`95-107`, duplicate handler in `ext/admin.py` only checking `PROHIBITED_PROPERTIES`).
  - `qubesidx.py query --tree r44 -k 8 "setattr property_def sanitize fire_event_for_permission VMProperty guivm audiovm"`: checked `AUDIO.on_property_set_default_audiovm` (`ext/audio.py:147-158`), `GUI.on_property_set_default_guivm` (`ext/gui.py:132-143`), `AUDIO.on_property_reset` (`ext/audio.py:95-98`), `AUDIO.on_property_set` (`ext/audio.py:120-141`), `GUI.on_property_pre_set_default_guivm` (`ext/gui.py:81-93`), and **`qubes-gui-daemon/qubesguidaemon/mic.py:MicDeviceExtension.on_property_set` (`205-242`)**, which confirmed the cross-repo microphone QubesDB injection composition above. Also checked `QubesAdminAPI._vm_create` (`admin.py:1710-1731`), which explicitly defers existence errors until after `fire_event_for_permission` (`# Avoids leaking qube existence before admin-permission.`), confirming the inconsistency with `_property_set`.

- **Confidence:** `high` — every step of the call chain, tag mutation (`ext/gui.py`, `ext/audio.py`, `ext/relay.py`), policy rule (`85-admin-backup-restore.policy:20`, `admin-local-rwx`), missing `AdminExtension` guard (`ext/admin.py:37-40,52,68-121`), `VMProperty.__set__` error messages (`vm/__init__.py:745-764`), and `MicDeviceExtension` QubesDB copy (`mic.py:205-242`) was verified directly in the `r44` and `r43` source trees.

---

## LEAD Q44-G-0103-02 | qubes-core-admin/qubes/api/admin.py:599 | Unbounded api_admin_pending_clone token table in vm_volume_clone_from leaks qubesd memory

- **Trust boundary & exact call chain:**
  - **Boundary:** Compromised scoped GUI domain or delegated management VM (`admin-local-rwx` on at least one VM) -> `dom0` (`qubesd` persistent memory exhaustion / OOM DoS).
  - **Call chain:** `QubesDaemonProtocol.respond` (`qubes/api/__init__.py:514-522`) -> `AbstractQubesAPI.execute` (`qubes/api/__init__.py:287-315`) -> `QubesAdminAPI.vm_volume_clone_from` (`qubes-core-admin/qubes/api/admin.py:579-609`).

- **Attacker-controlled inputs, vulnerable code, and failure mode:**
  - A caller permitted `admin.vm.volume.CloneFrom` on any single VM (even its own VM or a displayed VM under `admin-local-rwx`) can invoke `admin.vm.volume.CloneFrom+<vol>` repeatedly without ever invoking `admin.vm.volume.CloneTo`.
  - Vulnerable code (`qubes-core-admin/qubes/api/admin.py:596-609`):
    ```python
        token = qubes.utils.random_string(32)
        # save token on self.app, as self is not persistent
        if not hasattr(self.app, "api_admin_pending_clone"):
            self.app.api_admin_pending_clone = {}
        # don't handle collisions any better - if someone is so much out of
        # luck, can try again anyway
        if token in self.app.api_admin_pending_clone:
            raise qubes.exc.QubesVolumeCopyInUseError(
                vm=self.dest, volume=self.arg
            )

        self.app.api_admin_pending_clone[token] = volume
        return token
    ```
  - `self.app.api_admin_pending_clone` is **only** pruned when a valid token is redeemed in `vm_volume_clone_to` (`admin.py:639`). There is no maximum entry count, no per-caller/per-volume limit, no expiration TTL, and no `domain-delete` cleanup handler. Repeated calls permanently grow `self.app.api_admin_pending_clone` (and pin deleted `Volume` objects against garbage collection) inside the long-running `qubesd` process in `dom0` until `qubesd` is killed by OOM, disrupting management of all qubes on the system.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires a non-dom0 caller granted `admin.vm.volume.CloneFrom` on at least one VM (e.g., an opt-in scoped GUI domain or delegated management VM in `admin-local-rwx`). Not reachable from ordinary `@anyvm` AppVMs or `@tag:backup-restore-mgmt` under Qubes OS defaults.
  - Note: token predictability itself is NOT an issue because `qubes.utils.random_string(32)` (`qubes/utils.py`) uses `secrets.choice` (~190 bits entropy).

- **Decisive verification observation:**
  - Calling `admin.vm.volume.CloneFrom+private` `N` times from a permitted non-dom0 caller without calling `CloneTo` leaves `len(app.api_admin_pending_clone) == N` indefinitely across subsequent requests and even after the target VM is deleted, with monotonically increasing `qubesd` RSS.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **Partially observed / unfiled.** `ref/tracker/docs/audits/dom0-core-and-xen-notes-2026-12-13.md:75` briefly remarked `"the tokens never expire while qubesd runs"` under "Checked and found clean", but no advisory, issue, or PR exists in `history.tsv` or `ref/tracker/advisories/` assessing or fixing the unbounded memory-exhaustion DoS in `qubesd`.

- **Comparison with `r43`:**
  - **Same vulnerable code in `r43`:** `qubes-core-admin/qubes/api/admin.py:463-479` stores `self.app.api_admin_pending_clone[token] = volume` with no cap, TTL, or cleanup.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 8 r44:qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.vm_volume_clone_from`: checked `vm_volume_clone_to` (`admin.py:611-657`, only pops entries), `Storage.clone_volume` (`storage/__init__.py:731-747`), `Storage.clone` (`749-757`), `ZFSVolume._wipe_and_clone_from` (`storage/zfs.py:2005-2069`), `QubesVM.clone_disk_files` (`vm/qubesvm.py:2764-2803`). None maintain a token dict.
  - `qubesidx.py query --tree r44 -k 8 "unbounded dictionary pending token cache never expired memory leak on app"`: checked `qubes-gui-daemon/window-icon-updater/icon-receiver:IconReceiver.cache_icon` (`335-344`, properly bounded to 5 entries via `self.icon_cache[:5]`), `SystemInfoCache.event_handler` (`qubes/api/internal.py:68-72`, single cached dict cleared on events), and `lvm.py` / `zfs.py` property caches (bounded by existing volumes). No sibling unbounded token cache found.

- **Confidence:** `medium` — the unbounded heap growth in `qubesd` is indisputable from the code (`grep` confirms only one insertion site and one redemption-only deletion site across the entire repo), rated `medium` because reaching `CloneFrom` requires an opt-in `admin-local-rwx` caller and exhausting dom0 memory requires a high volume of qrexec calls.

---

## LEAD Q44-G-0103-03 | qubes-core-admin/qubes/api/admin.py:826 | Unprotected policy-relevant tags (backup-restore-*, anon-vm) remain modifiable via admin.vm.tag.Set/Remove

- **Trust boundary & exact call chain:**
  - **Boundary 1 (default policy):** Compromised paranoid backup-restore DispVM (`@tag:backup-restore-mgmt`, parsing an untrusted backup) -> `dom0` (`qubesd` Admin API) via default `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:21` (`admin.vm.tag.Set * @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0`).
  - **Boundary 2 (opt-in scoped GUI / management domain):** Scoped GUI/management domain with `admin-local-rwx` -> `dom0` (`qubesd`), escalating to `@tag:backup-restore-mgmt` global `admin.vm.List`/`admin.vm.Create.*` rights, removing `@tag:backup-restore-in-progress` to allow premature start of a restoring VM, or removing `@tag:anon-vm` to bypass the `qubes.GetDate` deny rule in `90-default.policy:34`.
  - **Call chain:** `QubesDaemonProtocol.respond` (`qubes/api/__init__.py:514-522`) -> `AbstractQubesAPI.execute` (`qubes/api/__init__.py:287-315`) -> `QubesAdminAPI.vm_tag_set` (`qubes/api/admin.py:826-840`) / `QubesAdminAPI.vm_tag_remove` (`qubes/api/admin.py:842-859`) -> `AdminExtension.on_tag_set_or_remove` (`qubes/ext/admin.py:108-121`).

- **Attacker-controlled inputs, vulnerable code, and failure mode:**
  - The caller controls `self.arg` (any `[a-zA-Z0-9-_]+` tag string).
  - Vulnerable code (`qubes-core-admin/qubes/api/admin.py:826-859`, paired with `qubes/ext/admin.py:52,108-121`):
    ```python
    async def vm_tag_set(self):
        qubes.vm.Tags.validate_tag(self.arg)

        self.fire_event_for_permission()

        self.dest.tags.add(self.arg)
        self.app.save()
    ```
    ```python
    async def vm_tag_remove(self):
        qubes.vm.Tags.validate_tag(self.arg)

        self.fire_event_for_permission()

        try:
            self.dest.tags.remove(self.arg)
        except KeyError:
            raise qubes.exc.QubesTagNotFoundError(self.dest, self.arg)
        self.app.save()
    ```
    ```python
    # qubes-core-admin/qubes/ext/admin.py:52,108-121
    PROTECTED_TAG_PREFIXES = ("created-by-", "guivm-", "audiovm-", "relayvm-")
    ```
  - `PROTECTED_TAG_PREFIXES` still omits `"backup-restore-"` in the `r44` (and `r43`) tree. Consequently:
    1. `@tag:backup-restore-mgmt` can stamp `backup-restore-mgmt` (or `backup-restore-storage` / `whonix-updatevm`) onto a restored qube via `admin.vm.tag.Set`, giving that restored qube persistent restore-policy Admin API privileges (`admin.vm.List` across all qubes and `admin.vm.Create.*` on `dom0`, plus `qubes.RestoreById` access while a restore runs).
    2. Any non-dom0 `admin-local-rwx` caller (such as a scoped GUI domain) can stamp `backup-restore-mgmt` onto itself via `vm_tag_set`, remove `backup-restore-in-progress` via `vm_tag_remove` (bypassing `BackupRestoreExtension.on_domain_pre_start` at `qubes/ext/backup_restore.py:34-41`), or remove `anon-vm` via `vm_tag_remove` (bypassing `qubes.GetDate * @tag:anon-vm @anyvm deny` in `90-default.policy:34`).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - `backup-restore-mgmt` self-persistence reaches `vm_tag_set` under default Qubes OS policy (`85-admin-backup-restore.policy:21`) when a user runs `qvm-backup-restore --paranoid-mode` on an untrusted backup.
  - `vm_tag_remove` (`backup-restore-in-progress`, `anon-vm`) and `vm_tag_set` from a GUI domain require an opt-in scoped GUI/management domain with `admin-local-rwx`.

- **Decisive verification observation:**
  - From a non-dom0 caller permitted `admin.vm.tag.Set` (e.g., `@tag:backup-restore-mgmt` targeting a `@tag:backup-restore-in-progress` VM, or a scoped `admin-local-rwx` caller targeting its own VM), calling `admin.vm.tag.Set+backup-restore-mgmt` succeeds instead of raising `PermissionDenied`, and the tagged VM can then invoke `admin.vm.List` on `dom0`. For `vm_tag_remove`, calling `admin.vm.tag.Remove+anon-vm` or `+backup-restore-in-progress` from a non-dom0 `admin-local-rwx` caller removes the tag without raising `PermissionDenied`.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **Already reported / open PR (unfixed in `r44` and `r43`)** for `backup-restore-*`: tracked in `ADV:02` (`02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md`), `qubes-issues#11358`, and open PR `qubes-core-admin#1032` (and client-side PR `qubes-core-admin-client#543`).
  - **Incremental note (not in `#1032`):** `anon-vm` (negative policy restriction tag in `90-default.policy:34`) is also removable by non-dom0 `admin-local-rwx` callers via `vm_tag_remove`, and `whonix-updatevm` (`90-default.policy:74-76`) is settable via `vm_tag_set`.

- **Comparison with `r43`:**
  - **Same vulnerable code in `r43`:** `qubes-core-admin/qubes/api/admin.py:625-645` (`vm_tag_set`, `vm_tag_remove`) and `qubes/ext/admin.py:48,80-90` (`PROTECTED_TAG_PREFIXES = ("created-by-", "guivm-", "audiovm-", "relayvm-")`).

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 8 r44:qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.vm_tag_set`: checked `AdminExtension.on_tag_set_or_remove` (`qubes/ext/admin.py:109-123`), `vm_tag_remove` (`admin.py:842-859`), `vm_tag_get` (`811-824`), `vm_tag_list` (`796-809`), and `Tags.add`/`update`/`__init__` (`qubes/vm/__init__.py:170-217`).
  - `qubesidx.py query --tree r44 -k 8 "validate_tag tags add remove protected tag prefix permission denied"`: confirmed `AdminExtension.on_tag_set_or_remove` is the sole enforcement point for protected tags across `r44` (and `AdminExtension.on_tag_add` at `ext/admin.py:224-232` is the previously known `tag-created-vm-with` path from `#1010`).

- **Confidence:** `high` — `backup-restore-*` absence from `PROTECTED_TAG_PREFIXES` is directly confirmed in `r44` and `r43` (and previously proven live in `ADV:02` / `#1032`); `anon-vm` and `whonix-updatevm` policy dependence is directly confirmed in `90-default.policy:34,74-76`.
