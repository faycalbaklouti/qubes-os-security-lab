# Audit Summary: Q43-D-0068

- **Chunk**: `Q43-D-0068` | tree `r43` | class `R43D` | `qubes-core-admin/qubes/storage/lvm.py:1-894`
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0068 LEDGER.tsv` -> `OK Q43-D-0068 rows=45` (exit `0`)

## Function Counts
- Total functions/blocks: `45`
- `clean`: `42`
- `lead`: `2` (`init_cache_coro`, `ThinVolume._commit` — both belong to `LEAD Q43-D-0068-01`)
- `unreachable`: `1` (`ThinPool.destroy`)
- `not-built`: `0`

## Leads Grouped by Confidence

### High
- None

### Medium
- **LEAD Q43-D-0068-01** (`qubes-core-admin/qubes/storage/lvm.py:318`, partner lines `495-523` and `1019-1021`): Unsynchronized concurrent `init_cache_coro` / `reset_cache_coro` overwrites module-global `size_cache` with stale `lvs` snapshots across `await` points. Under Qubes OS defaults, any unprivileged qube can trigger concurrent `reset_cache_coro()` calls via `@anyvm -> @dispvm` qrexec services (`90-default.policy`), interfering with another qube's `ThinVolume._commit()` (`AssertionError` at `lvm.py:519` or silent skip at `lvm.py:496`) and `ThinVolume.start()` (silent deletion of uncommitted `-snap` at `lvm.py:782-783`). Present identically in `r44`; not in `history.tsv` or tracker.

### Low
- None

## Notable Non-Security Reliability Bugs Observed (Not Security Leads)
- `ThinVolume.remove` (`lvm.py:561-568`): early `return` when `not os.path.exists(self.path)` skips `reset_cache_coro()` and `_volume_objects_cache.pop(self.vid, None)` on `snap_on_start`/volatile DispVM volumes (bounded by `max_dispid = 10000`).
- `ThinVolume._remove_revisions` (`lvm.py:449,454`): `assert rev_id != self._vid_current` compares bare `rev_id` against full `vg/lv` `_vid_current` (never triggers); `revisions_to_keep == -1` slices `revisions[:1]` instead of `[:]`.
- `ThinVolume.start` (`lvm.py:816-822`): dirty `save_on_stop` path calls `_activate()` on `_vid_current` instead of `_vid_snap`, and `snapshots_disabled` never activates `self.vid`.
- `ThinVolume.import_volume` (`lvm.py:593`): checks `thin_pool` name equality without checking `volume_group`.
- `init_cache` / `init_cache_coro` (`lvm.py:300,320`): `{"LC_ALL": "C.UTF-8", **os.environ}` lets an existing dom0 `LC_ALL` override `C.UTF-8`.
