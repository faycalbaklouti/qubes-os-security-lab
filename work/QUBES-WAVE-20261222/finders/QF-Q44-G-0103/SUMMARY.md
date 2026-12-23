# Audit Summary — Chunk Q44-G-0103

- **Chunk:** `Q44-G-0103` (`r44`, class `G`)
- **Scope:** `qubes-core-admin/qubes/api/admin.py:1-892` (892 lines, 48 functions)
- **Model:** `ai-gateway/gemini/gemini-4-neon:xhigh`

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** 48
- **clean:** 41
- **lead:** 7 (consolidating into 3 distinct leads in `FINDINGS.md`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`)

### High Confidence (2)
1. **`LEAD Q44-G-0103-01`** (`qubes-core-admin/qubes/api/admin.py:370`; ledger rows: `vm_property_set`, `_property_set`, `vm_property_reset`, `_property_reset`) — **New.** Unchecked `VMProperty` assignment/reset bypasses `PROTECTED_TAG_PREFIXES` (`guivm-*`, `audiovm-*`, `relayvm-*`), breaks GUI/Audio/Relay domain isolation (reachable from default paranoid backup restore `85-admin-backup-restore.policy:20` and scoped GUI/management domains), composes with `MicDeviceExtension.on_property_set` (`qubes-gui-daemon/qubesguidaemon/mic.py:205-242`) to inject `/audio-input-config/<vm>=1` into `dom0`/`sys-audio` QubesDB, allows cross-scope TemplateVM/NetVM attachment, and leaks hidden VM existence and exact class via `VMProperty.__set__` error messages. Present identically in `r43`.
2. **`LEAD Q44-G-0103-03`** (`qubes-core-admin/qubes/api/admin.py:826`; ledger rows: `vm_tag_set`, `vm_tag_remove`) — **Known open issue (`qubes-issues#11358` / PR `qubes-core-admin#1032` / `ADV:02`), still unfixed in `r44` and `r43`, plus incremental `anon-vm`/`whonix-updatevm` note.** `PROTECTED_TAG_PREFIXES` omits `backup-restore-*` (reachable by default in paranoid backup restore `85-admin-backup-restore.policy:21` and scoped `admin-local-rwx` callers) and policy tags such as `anon-vm` (removable via `vm_tag_remove`).

### Medium Confidence (1)
1. **`LEAD Q44-G-0103-02`** (`qubes-core-admin/qubes/api/admin.py:599`; ledger row: `vm_volume_clone_from`) — **New DoS (token non-expiration briefly noted in `dom0-core-and-xen-notes-2026-12-13.md:75`, unfiled).** Unbounded, never-expiring `self.app.api_admin_pending_clone` dict retains tokens and strong `Volume` references permanently in dom0 `qubesd`, allowing any caller with `CloneFrom` permission (`admin-local-rwx`) to leak `qubesd` memory until OOM. Present identically in `r43`.

### Low Confidence (0)
- None.
