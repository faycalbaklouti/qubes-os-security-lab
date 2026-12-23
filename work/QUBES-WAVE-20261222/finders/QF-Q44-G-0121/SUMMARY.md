# Audit Summary: Q44-G-0121 (`qubes-core-admin/qubes/storage/lvm.py:1-886`)

- **Chunk:** `Q44-G-0121` (`r44`, class `G`, `qubes-core-admin/qubes/storage/lvm.py:1-886`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning effort: `xhigh`)
- **Ledger check:** `OK Q44-G-0121 rows=45` (`python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0121 LEDGER.tsv`, exit 0)

## Exact Function Counts (`LEDGER.tsv`)
- **Total functions:** 45
- **clean:** 42
- **lead:** 3 (`init_cache_coro (318-335), ThinVolume._commit (473-523), ThinVolume.abort_if_import_in_progress (694-702)` — all part of consolidated finding `LEAD Q44-G-0121-01`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`)
- **High (0):** none
- **Medium (1):**
  - `LEAD Q44-G-0121-01` (`qubes-core-admin/qubes/storage/lvm.py:318`, also involving `ThinVolume._commit:473`, `ThinVolume.abort_if_import_in_progress:694`, and `reset_cache_coro:1002`): Unsynchronized concurrent `lvs` cache refreshes overwrite module-global `size_cache` out of order, silently skipping shutdown/import commits, raising `AssertionError` mid-commit, or bypassing `abort_if_import_in_progress()`. Triggerable across qubes under default `85-admin-backup-restore.policy` by a compromised `@tag:backup-restore-mgmt` DispVM flooding concurrent `Create*`/`Import*` requests while unrelated victim qubes start or stop. Present in both `r44` and `r43`; not previously reported in `history.tsv` or `ref/tracker/`.
- **Low (0):** none

## Non-Security Functional/Reliability Bugs Noted in `CHECKLIST.md`
- `ThinVolume._remove_revisions` (`lvm.py:449`, `:453`): negative slice `revisions[:(-(-1))]` deletes only 1 revision when `revisions_to_keep == -1`, and `assert rev_id != self._vid_current` compares bare revision ID against full volume ID.
- `ThinVolume.remove` (`lvm.py:562-568`): early return when `not os.path.exists(self.path)` skips `reset_cache_coro()` and `_volume_objects_cache.pop(self.vid, None)`, leaking cache entries on every DispVM removal and leaving inactive LVs unremoved.
- `ThinVolume.import_volume` (`lvm.py:593`): compares `thin_pool` name without checking `volume_group`.
- `ThinVolume._activate` / `start` (`lvm.py:467`, `:814`): activates `_vid_current` instead of `_vid_snap` on dirty start.
