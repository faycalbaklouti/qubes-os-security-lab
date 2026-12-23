# Audit Summary: Q43-D-0053

- **Chunk:** `Q43-D-0053` | tree `r43` | class `R43D` | `qubes-core-admin/qubes/api/admin.py:1-889` (889 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** 57
- **clean:** 48
- **lead:** 9 (`QubesMgmtEventsDispatcher.vm_handler`, `QubesAdminAPI._property_set`, `QubesAdminAPI._property_reset`, `QubesAdminAPI.vm_volume_clone_from`, `QubesAdminAPI.vm_volume_clone_to`, `QubesAdminAPI.vm_tag_set`, `QubesAdminAPI.vm_tag_remove`, `QubesAdminAPI.pool_add`, `QubesAdminAPI.pool_volume_list`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`: 7 leads)

### High confidence (5)
1. **LEAD Q43-D-0053-01** (`admin.py:68`, `QubesMgmtEventsDispatcher.vm_handler`): Forwards guest-triggered internal `features-request` event (unbounded `untrusted_features`) to `admin.Events` listeners, crashing dom0 `qvm-start-daemon` via >64 KiB `LimitOverrunError` (and `send_event` ASCII encoding raises `UnicodeEncodeError` on non-ASCII kwargs). *Status: duplicate of open PR `QubesOS/qubes-core-admin#1022`; unfixed in `r43` and `r44`.*
2. **LEAD Q43-D-0053-02** (`admin.py:309,364`, `QubesAdminAPI._property_set` / `_property_reset`): Missing `VMProperty` target authorization and `PROTECTED_TAG_PREFIXES` checks let non-dom0 `admin.vm.property.Set`/`Reset` callers (default paranoid backup restore `@tag:backup-restore-mgmt`, or scoped GuiVM/MgmtVM) reassign `guivm`/`audiovm`/`relayvm` to `dom0` (bypassing `AdminExtension.on_tag_set_or_remove` protected-tag restrictions), attach an AppVM to an out-of-scope TemplateVM to read its root filesystem, and probe hidden VM names and classes via `VMProperty.__set__` errors. *Status: new (distinct from closed `#11414` on `default_dispvm`); present in `r43` and `r44`.*
3. **LEAD Q43-D-0053-03** (`admin.py:309`, `QubesAdminAPI._property_set`): `property.sanitize()` permits XML-1.0-illegal `\x0b`/`\x0c` (`string.printable`) in `str` properties (`kernelopts`, `kernel`), and `_property_set` mutates memory before `self.app.save()` fails, wedging all subsequent `qubesd` saves until restart/reset (plus `kernel=".."` bypasses `_setter_kernel`'s `/` check). *Status: control-char save DoS documented in tracker `ADV:11` (unreported upstream); `kernel=".."` new/minor; present in `r43` and `r44`.*
4. **LEAD Q43-D-0053-05** (`admin.py:622,633`, `QubesAdminAPI.vm_tag_set` / `vm_tag_remove`): `AdminExtension.on_tag_set_or_remove` omits `backup-restore-*` tags from `PROTECTED_TAG_PREFIXES`, allowing `@tag:backup-restore-mgmt` (default `85-admin-backup-restore.policy`) or scoped GuiVM/MgmtVM to set `backup-restore-mgmt` or strip `backup-restore-in-progress`; in `r43` only, `Tags.validate_tag("")` also accepts empty tag `""`. *Status: backup-restore tags duplicate of open PR `QubesOS/qubes-core-admin#1032` / `#11358` / `ADV:02`; present in `r43` and `r44` (empty tag fixed in `r44`).*
5. **LEAD Q43-D-0053-07** (`admin.py:816`, `QubesAdminAPI.pool_volume_list`): `admin.pool.volume.List` (`scope="global", read=True`) lacks an `AdminExtension` per-qube filter handler, disclosing all out-of-scope qube names in pool volume IDs to read-only scoped GUI domains (`admin-global-ro`). *Status: documented in tracker `ADV:89` (unreported upstream); present in `r43` and `r44`.*

### Medium confidence (2)
6. **LEAD Q43-D-0053-04** (`admin.py:460,481`, `QubesAdminAPI.vm_volume_clone_from` / `vm_volume_clone_to`): `self.app.api_admin_pending_clone` has no entry cap, no TTL/expiration, and no `self.src` caller binding, allowing unbounded dom0 `qubesd` memory growth / pinning of deleted `Volume` objects by any `CloneFrom`-permitted qube and cross-caller token redemption across disjoint `CloneFrom`/`CloneTo` policies. *Status: new (non-expiration briefly noted in `dom0-core-and-xen-notes-2026-12-13.md:75`, never filed); present in `r43` and `r44`.*
7. **LEAD Q43-D-0053-06** (`admin.py:747`, `QubesAdminAPI.pool_add`): Validates only driver option keys, passing unvalidated option values (`dir_path`, `container`, `conf_id`) and empty/`..`/`-` pool names into dom0 root storage setup (`add_pool`), allowing an `admin-global-rwx` caller (e.g. default `sys-gui` or MgmtVM) to list arbitrary dom0 directories via `linux-kernel` + `pool.volume.List`, create directories/files in arbitrary dom0 paths via `file`/`file-reflink`, inject `-` flags to root `zfs` or hijack/destroy non-Qubes dom0 ZFS datasets, and break `qubesd` XML saving via ASCII control chars. *Status: new; present in `r43` and `r44`.*

### Low confidence (0)
- None.
