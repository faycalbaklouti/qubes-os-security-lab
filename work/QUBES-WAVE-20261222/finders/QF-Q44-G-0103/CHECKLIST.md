# Whole-Chunk Security Checklist — Q44-G-0103

- **Chunk:** `Q44-G-0103` (`r44`, class `G`)
- **File:** `qubes-core-admin/qubes/api/admin.py:1-892` (48 functions)
- **Comparison tree:** `r43` (`qubes-core-admin/qubes/api/admin.py:1-665` covering the equivalent symbols)

## a. C Memory & Integer Safety
- **Checked:**
  - Lines 36 and 62 import `ctypes.CDLL, c_bool` and define `LIBQUBES_PURE = "libqubes-pure.so.0"`. Neither is invoked anywhere within lines `1-892` (used in later chunks of `admin.py`).
  - Integer parsing in `QubesAdminAPI.vm_volume_resize` (`admin.py:671-673`) and `QubesAdminAPI.vm_volume_set_revisions_to_keep` (`admin.py:733-735`): both delegate to `AbstractQubesAPI.validate_number` (`qubes/api/__init__.py:356-378`), which enforces ASCII decimal digits, rejects leading zeros, caps length at 19 digits (`< 10^19`), and rejects negative values unless `allow_negative=True`.
  - `vm_volume_set_revisions_to_keep` (`admin.py:733-737`) passes `allow_negative=True`; `Storage.set_revisions_to_keep` (`qubes/storage/__init__.py`) rejects `value < -1` and `Volume.snapshots_disabled` requires `revisions_to_keep == -1 and not snap_on_start and save_on_stop`. `FileVolume.revisions_to_keep.setter` rejects `> 1` or `< -1`; `LinuxModules.revisions_to_keep.setter` rejects any non-zero value.
  - `QubesAdminAPI._property_set` (`admin.py:374-375`) calls `property_def.sanitize(untrusted_newvalue=untrusted_payload)` (`qubes/__init__.py:380-412`), which parses `int` properties via `int(untrusted_newvalue)` up to Python's 4300-digit conversion limit (already tracked in `ADV:11` for unhandled long digit strings).
- **Found:** No C memory-safety defects in this chunk. Integer bounds are enforced on `vm_volume_resize` and `vm_volume_set_revisions_to_keep`; `property_def.sanitize` unbounded int digit count is a known low-severity item in `ADV:11`.

## b. Shared Memory & Double-Fetch (TOCTOU)
- **Checked:**
  - No direct Xen grant table, vchan ring, or X11 SHM reads exist in `admin.py:1-892`; all requests arrive framed over `/var/run/qubesd.sock` via `QubesDaemonProtocol` (`qubes/api/__init__.py:418-563`, 64 KiB cap).
  - `QubesAdminAPI.vm_volume_clone_to` (`admin.py:638-655`): pops the single-use token from `self.app.api_admin_pending_clone` synchronously at line `639` before any `await`, then re-verifies pool and volume existence (`642-645`), checks `self.dest.is_halted()` (`651`), and awaits `import_volume`.
  - `QubesAdminAPI.vm_volume_clear` (`admin.py:696-718`): checks `self.dest.is_halted()` (`696`), awaits `import_data`, touches the returned path (`707`), and awaits `import_data_end`. Storage drivers (`lvm.py`, `file.py`, `reflink.py`) guard concurrent operations via `is_dirty()`, `abort_if_import_in_progress()`, and `@Volume.locked`.
  - `QubesAdminAPI.vm_volume_set_rw` (`admin.py:763-767`): synchronous halted check followed immediately by attribute assignment and `app.save()` with no `await` window in between.
  - `QubesAdminAPI.vm_console` (`admin.py:872-878`): checks `self.dest.is_running()` and reads dom0 `libvirt_domain.XMLDesc()` synchronously.
- **Found:** No shared-memory double-fetch or exploitable TOCTOU races in `admin.py:1-892`.

## c. Path, Filename & Filesystem Safety
- **Checked:**
  - `_validate_feature_name` (`admin.py:105-114`): uses anchored regex `\A[a-zA-Z0-9_.+-]+\Z` (note `\Z`, not `$`, so trailing newlines are rejected; no `/`, NUL, or control chars).
  - `QubesAdminAPI.vm_volume_revert` (`admin.py:550-573`): restricts `untrusted_revision` to ASCII `[a-zA-Z0-9:-_.]` and requires exact membership in `volume.revisions` (`569-571`) before passing to `volume.revert(revision)`, blocking `..` or arbitrary path traversal.
  - `QubesAdminAPI.vm_volume_clear` (`admin.py:704-708`): `path` is returned by dom0's `storage.import_data(self.arg, size)` after `self.arg` is validated against `self.dest.volumes.keys()`.
  - `QubesAdminAPI.vm_tag_get/set/remove` (`admin.py:820,835,851`): validate `self.arg` via `qubes.vm.Tags.validate_tag` (`[a-zA-Z0-9-_]+`, non-empty).
  - `QubesAdminAPI.vm_console` (`admin.py:875-878`): `ttypath` comes from dom0 libvirt XML `/domain/devices/console/@tty`, not guest input.
- **Found:** No path traversal or symlink issues in `admin.py:1-892`.

## d. Protocol Framing & Escaping
- **Checked:**
  - `QubesMgmtEventsDispatcher.vm_handler` (`admin.py:70-87`) and `app_handler` (`admin.py:89-94`) -> `QubesDaemonProtocol.send_event` (`qubes/api/__init__.py:582-594`): `send_event` encodes `subject`, `event`, and `kwargs` as ASCII separated by `\0`. Audited all 351 `fire_event` / `fire_event_async` call sites across `qubes-core-admin/qubes/`, plus `qubes/api/misc.py` (`features-request`), `qubes/vm/__init__.py` (`domain-qdb-change:`), `qubes/ext/block.py` (`BlockDevice._sanitize`), and `qubes-core-qubesdb/daemon/db-cmds.c` (`verify_path`). Guest-influenced event inputs (QubesDB paths, `features-request` values, block/USB `port_id`/`device_id`) are ASCII-validated without NUL bytes before firing events.
  - `QubesAdminAPI._property_get_all` (`admin.py:276-289`): escapes `\` as `\\` and `\n` as `\n` (`285-287`) before joining lines, preventing line injection across property records.
  - `QubesAdminAPI._serialize_property` (`admin.py:227-250`) and `_property_get_default` (`admin.py:317-342`): single-record responses; type strings come from a closed set (`vm`, `int`, `bool`, `label`, `str`).
  - `QubesAdminAPI._property_set` (`admin.py:374-380`) -> `qubes.property.sanitize` (`qubes/__init__.py:406-411`): `allowed_set = string.printable` still permits `\x0b` (VT) and `\x0c` (FF), which XML 1.0 (`lxml.etree`) rejects during `self.app.save()`. Already documented in `ADV:11` (`11-LOW-dom0-qubesd-startup-and-save-failures.md`); notably also reachable by paranoid backup restore (`85-admin-backup-restore.policy:20`) and leaves the invalid value in memory because `setattr` precedes `self.app.save()`.
  - `QubesAdminAPI.vm_volume_info` (`admin.py:485-514`): reads a fixed allowlist of 11 volume attributes plus `is_outdated()`, all dom0-controlled single-line strings/ints/bools.
- **Found:** No new framing/escaping injection bugs; XML control-character save break in `property.sanitize` via `_property_set` is a duplicate of `ADV:11`.

## e. Command & Option Injection (Shell/C/Python)
- **Checked:**
  - No `subprocess`, `os.system`, `popen`, `eval`, or `exec` calls exist directly in `admin.py:1-892`.
  - Indirect command execution traced:
    - `vm_property_set` / `vm_property_reset` -> `QubesVM.on_property_pre_set_autostart` (`qubes/vm/qubesvm.py:1405-1449`) passes `self.name` (validated VM name) in an argument list (`subprocess.call([...])`, no `shell=True`).
    - `vm_volume_revert` / `vm_volume_resize` / `vm_volume_clear` / `vm_volume_clone_to` -> storage backends pass validated volume IDs, integer sizes, and existing snapshot names via argv lists.
    - `vm_console` (`admin.py:861-879`) -> returns libvirt `@tty` path to `/etc/qubes-rpc/admin.vm.Console`, which executes `socat - OPEN:"$path"`.
- **Found:** No command or option injection in `admin.py:1-892`.

## f. Policy, Authorization & State Machine
- **Checked:**
  - Every `@qubes.api.method` decorator in lines `128-892` checked for `wants_arg`, `wants_payload`, `dest_adminvm`, `scope`, `read`/`write`, `fire_event_for_permission` / `fire_event_for_filter`, and default qrexec policies (`85-admin-backup-restore.policy`, `90-admin-default.policy.header`, `91-admin-default-deny.policy`, `generate-admin-policy`, `qubes/ext/admin.py`).
  - `QubesMgmtEventsDispatcher.vm_handler` (`admin.py:70-87`) & `app_handler` (`admin.py:89-94`): suppress internal events (`admin-permission:`, `device-get:`, `device-list:`, `device-list-attached:`, `domain-is-fully-usable`) and enforce `AdminExtension.admin_events` filters.
  - `QubesAdminAPI.vm_list` (`admin.py:144-164`): filters domains via `AdminExtension.admin_vm_list` (`policy_allows` per domain).
  - **`QubesAdminAPI.vm_property_set` / `_property_set` (`admin.py:344-380`) and `vm_property_reset` / `_property_reset` (`admin.py:419-450`)**: **LEAD Q44-G-0103-01.** Neither `_property_set`/`_property_reset` nor `AdminExtension.on_property_set_or_reset` (`qubes/ext/admin.py:68-78`) restricts changing `guivm`, `audiovm`, or `relayvm` by non-dom0 callers or authorizes the target VM of any `VMProperty` (`guivm`, `audiovm`, `relayvm`, `template`, `netvm`, `default_dispvm`, `management_dispvm`). Setting or resetting `guivm`, `audiovm`, or `relayvm` triggers `GUI.on_property_set` (`qubes/ext/gui.py:114-129`), `AUDIO.on_property_set` (`qubes/ext/audio.py:55-68`), and `Relay.on_property_set` (`qubes/ext/relay.py:49-65`) to add/remove protected `guivm-*`, `audiovm-*`, and `relayvm-*` tags — directly bypassing `PROTECTED_TAG_PREFIXES` (`qubes/ext/admin.py:52,112-120`), breaking GUI/Audio/Relay domain isolation (including from default paranoid backup restore `85-admin-backup-restore.policy:20` and scoped GUI domains), composing with `MicDeviceExtension.on_property_set` (`qubes-gui-daemon/qubesguidaemon/mic.py:205-242`) to inject `/audio-input-config/<vm>=1` into `dom0`/`sys-audio` QubesDB, allowing out-of-scope TemplateVM/NetVM attachment, and exposing a hidden-VM existence and class oracle via `VMProperty.__set__` error messages (`qubes/vm/__init__.py:745-764`).
  - **`QubesAdminAPI.vm_tag_set` (`admin.py:826-840`) and `vm_tag_remove` (`admin.py:842-859`)**: **LEAD Q44-G-0103-03.** `PROTECTED_TAG_PREFIXES` in `qubes/ext/admin.py:52` still omits `backup-restore-` in both `r44` and `r43` (open issue `qubes-issues#11358` / PR `qubes-core-admin#1032`, `ADV:02`), and also omits policy-restricting/granting tags (`anon-vm` removal via `vm_tag_remove` bypasses `qubes.GetDate` deny; `whonix-updatevm` addition via `vm_tag_set` routes `qubes.UpdatesProxy` to `sys-whonix`).
  - `QubesAdminAPI.vm_volume_set_rw` (`admin.py:741-768`): verified `LinuxModules.rw.setter` (`qubes/storage/kernels.py:143-147`) blocks setting `rw=True` on shared kernel volumes, and `snap_on_start` volumes create per-VM COW snapshots rather than exposing the TemplateVM disk RW.
  - Non-security note: `vm_volume_info`, `vm_volume_listsnapshots`, `vm_volume_revert`, `vm_volume_clone_from/to`, `vm_volume_resize`, `vm_volume_clear`, `vm_volume_set_*`, and `vm_console` all declare `dest_adminvm=None` instead of `False`, so calling them with `dest=dom0` raises unhandled `AttributeError` (`AdminVM` lacks `.volumes`, `RemoteVM` lacks `.libvirt_domain`), caught and logged by `QubesDaemonProtocol.respond` without crashing `qubesd`.
- **Found:** Two authorization/policy leads (`LEAD Q44-G-0103-01` [new] and `LEAD Q44-G-0103-03` [known open PR for `backup-restore-*` + additional `anon-vm`/`whonix-updatevm` note]).

## g. Network & Firewall
- **Checked:**
  - Chunk `Q44-G-0103` contains no nftables/iptables or routing logic directly.
  - Checked network-relevant VM properties reachable through `_property_set` / `_property_reset` (`admin.py:344-380,419-450`): `netvm`, `ip`, `ip6`, `mac`, `provides_network`. Setting `netvm` to an out-of-scope NetVM (or resetting `netvm` to `app.default_netvm`) is covered under `LEAD Q44-G-0103-01`; duplicate `ip` assignment during restore is already tracked in `ADV:02` / `qubes-issues#11365` / `qubes-core-admin#1011`.
  - Checked `net-domain-connect` event in `QubesMgmtEventsDispatcher.vm_handler` (`admin.py:70-87`): fired on `netvm` (`qubes/vm/mix/net.py:652`), filtered by caller's `admin.Events` permission on that `netvm` (which already knows its connected clients).
- **Found:** Cross-scope `netvm` assignment/reset via `_property_set`/`_property_reset` folded into `LEAD Q44-G-0103-01`; no separate firewall/packet-filtering defects in this chunk.

## h. Error Paths & Resource Exhaustion
- **Checked:**
  - **`QubesAdminAPI.vm_volume_clone_from` (`admin.py:579-609`)**: **LEAD Q44-G-0103-02.** Appends `(token, volume)` to `self.app.api_admin_pending_clone` with no size cap, no expiration TTL, and no cleanup when a caller disconnects or a domain is deleted, allowing persistent heap exhaustion in dom0 `qubesd` by any caller with `CloneFrom` permission on a VM.
  - `QubesAdminAPI._property_set` (`admin.py:379-380`): calls `setattr(dest, self.arg, newvalue)` before `self.app.save()`; if `app.save()` fails (e.g. XML-incompatible `\x0b`/`\x0c` from `ADV:11`), in-memory state remains mutated and breaks all subsequent `app.save()` calls across dom0.
  - `QubesAdminAPI.vm_volume_clear` (`admin.py:704-718`): if `pathlib.Path(path).touch()` fails before entering the `try:` block at line `708`, `import_data_end(..., False)` and `domain-volume-import-end` are not called; low practical triggerability since `path` was just created by `import_data`.
  - `QubesAdminAPI.vm_volume_resize` (`admin.py:675-679`): `app.save()` runs in `finally` so disk resize metadata stays persisted even if guest `qubes.ResizeDisk` fails.
  - `QubesMgmtEventsDispatcher` (`admin.py:65-102`): handlers registered on `app` and all `vm` instances are cleaned up on cancellation in `events()` (`admin.py:1379-1389`) and on deletion in `on_domain_delete` (`admin.py:100-102`).
- **Found:** One resource-exhaustion lead (`LEAD Q44-G-0103-02`).

## i. Historical QSB & Duplicate Check
- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:**
  - `QSB-013` (Python API inconsistency), `QSB-038` (qube name validation / qrexec policy bypass), `QSB-066` (XML injection through libvirt config): fixes intact in `decode_vm`, `validate_name`, `Tags.validate_tag`, and `_validate_feature_name`.
  - `ADV:02` (`02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md`), `qubes-issues#11358`, `qubes-core-admin#1032` (open PR): covers unprotected `backup-restore-*` tags (`LEAD Q44-G-0103-03`, still unfixed in `r44` and `r43`). Note `qubes-issues#11414` / `qubes-core-admin#1033` (setting `default_dispvm` during paranoid restore) was closed as intended behavior, whereas `LEAD Q44-G-0103-01` targets the **distinct** `PROTECTED_TAG_PREFIXES` bypass (`guivm`/`audiovm`/`relayvm`), GUI/Audio/Relay domain isolation breakout, `MicDeviceExtension` QubesDB injection chain, and hidden-VM existence/class oracle.
  - `ADV:11` (`11-LOW-dom0-qubesd-startup-and-save-failures.md`): covers `\x0b`/`\x0c` in `qubes.property.sanitize` and dotted VM names in `guivm`/`audiovm` breaking `qubesd` save/start (not re-filed as a new lead).
  - `ADV:23` (`23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md`): covers `MicDeviceExtension.on_property_set` trusting `oldvalue.untrusted_qdb` on admin `audiovm` switch; `LEAD Q44-G-0103-01` shows how an untrusted caller with `admin.vm.property.Set` can trigger that switch itself without `sys-audio` or a dom0 admin action.
  - `ADV:89` (`89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes.md`): covers `admin.pool.volume.List` and `admin.vm.Stats` (outside chunk `1-892`).
  - `ADV:92` (`92-LOW-OPTIN-limited-gui-domain-can-assign-dom0-pci-devices.md`): covers `admin-local-rwx` policy on `sys-gui` for `admin.vm.device.*` (outside chunk `1-892`).
  - `ref/tracker/docs/audits/dom0-core-and-xen-notes-2026-12-13.md:75`: noted in passing that `CloneFrom` tokens never expire while `qubesd` runs, without evaluating memory-exhaustion DoS (`LEAD Q44-G-0103-02`); line `77` noted that `VMProperty` targets are not policy-checked in `admin.vm.property.Set`, without identifying the `PROTECTED_TAG_PREFIXES` (`guivm-*`/`audiovm-*`/`relayvm-*`) bypass, GUI/Audio isolation breakout, `MicDeviceExtension` bounce, or hidden-VM class oracle (`LEAD Q44-G-0103-01`).
