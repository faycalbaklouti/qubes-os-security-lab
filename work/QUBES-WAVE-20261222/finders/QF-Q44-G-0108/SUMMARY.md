# Audit Summary — Q44-G-0108

- **Chunk:** `Q44-G-0108` (`r44`, class `G`, 578 lines)
- **Files audited:**
  - `qubes-core-admin/qubes/ext/__init__.py:1-102` (6 functions)
  - `qubes-core-admin/qubes/ext/admin.py:1-265` (17 functions)
  - `qubes-core-admin/qubes/ext/audio.py:1-171` (11 functions)
  - `qubes-core-admin/qubes/ext/backup_restore.py:1-40` (1 function)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Counts

| Verdict | Count |
|---|---:|
| Total functions | 35 |
| `clean` | 29 |
| `lead` | 6 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

### High (6)
1. **LEAD Q44-G-0108-01** (`qubes-core-admin/qubes/ext/admin.py:81`) — `AdminExtension.on_feature_set_or_remove` does not restrict `tag-created-vm-with` or `set-created-guivm` for non-AdminVM callers, enabling protected-tag and `guivm` escalation on created VMs (`r43` affected; `set-created-guivm` vector is new, `tag-created-vm-with` partially noted in `ADV:02` and unfixed).
2. **LEAD Q44-G-0108-02** (`qubes-core-admin/qubes/ext/admin.py:109`) — `AdminExtension.on_tag_set_or_remove` omits `backup-restore-` and `disp-created-by-` from `PROTECTED_TAG_PREFIXES`, letting paranoid-restore backups or limited GUI/mgmt qubes stamp `backup-restore-mgmt` or tamper with restore/disposable tags (`r43` affected; `backup-restore-*` open as `#11358`/`#1032`, `disp-created-by-` is new).
3. **LEAD Q44-G-0108-03** (`qubes-core-admin/qubes/ext/admin.py:160`) — `AdminExtension.admin_events.filter_events` evaluates `domain-delete` after `app.py:844` removes the VM from `app.domains` and `SystemInfoCache` invalidates, causing `IntendedTarget.verify()` to rewrite the target to `@default`, bypassing target-specific `deny` rules before `@anyvm allow target=dom0` (and dropping events under `@tag:*` allowlists) (`r43` affected; **new**).
4. **LEAD Q44-G-0108-04** (`qubes-core-admin/qubes/ext/admin.py:227`) — `AdminExtension.on_tag_add` stamps whitespace-separated tokens from `tag-created-vm-with` directly onto new VMs without enforcing `PROTECTED_TAG_PREFIXES`, and raises unhandled `KeyError`/`ValueError` on missing creator or invalid tag chars (`r43` affected; protected-tag bypass previously reported in closed `#1010`/`#11317` and still unfixed; `KeyError` open in `#1025`).
5. **LEAD Q44-G-0108-05** (`qubes-core-admin/qubes/ext/audio.py:87`) — `AUDIO.on_domain_init_load` (and missing `clone-properties` handler) leaves stale `audiovm-*` policy tags on disposables cloned from templates with `audiovm=None` or non-default `audiovm`, persisting across `qubesd` restarts (`r43` affected; open as `#11371`/`#1014`, sibling in `ext/gui.py:170`).
6. **LEAD Q44-G-0108-06** (`qubes-core-admin/qubes/ext/audio.py:147`) — `AUDIO.on_property_set_default_audiovm` omits `property-reset:default_audiovm`, leaving stale `audiovm-sys-audio` policy tags and `/qubes-audio-domain-xid` entries on all default-inheriting VMs after resetting `default_audiovm` back to `dom0` (`r43` affected; **new**, with exact sibling in `ext/gui.py:132` for `property-reset:default_guivm`).

### Medium (0)
- None.

### Low (0)
- None.

## Non-Security Observations (Not Counted as Leads)
- `qubes/ext/admin.py:67-79` and `95-107`: `on_property_set_or_reset` and `on_property_set_or_remove` are identical duplicate handlers registered on the same two events (introduced in `r44`).
- `qubes/ext/audio.py:80-85`: `on_domain_pre_shutdown` passes `self` (the `AUDIO` extension instance) instead of `vm` to `QubesVMInUseError(self, ...)`.
- `qubes/ext/admin.py:236-265`: `on_device_attach` skips `devices_denied` when `mode != "manual"`; previously confirmed intentional by marmarek in `QubesOS/qubes-issues#11323` (`RETRACTED-19`).
