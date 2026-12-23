# Chunk Q43-D-0080 Audit Summary

- **Chunk:** `Q43-D-0080` (`r43`, class `R43D`)
- **Scope:** `qubes-core-admin/qubes/vm/dispvm.py:896-1014` (119 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger check:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0080 LEDGER.tsv` -> `OK Q43-D-0080 rows=6` (exit 0)

## Function Counts
- **Total functions:** 6
- **clean:** 5 (`DispVM._preload_cleanup`, `DispVM._delete_domain`, `DispVM.cleanup`, `DispVM.start`, `DispVM.create_qdb_entries`)
- **lead:** 1 (`DispVM.use_preload`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence

### High
- None

### Medium
- **LEAD Q43-D-0080-01** (`qubes-core-admin/qubes/vm/dispvm.py:911`, `DispVM.use_preload`): Unhandled `subprocess.CalledProcessError` / `libvirt.libvirtError` / `QubesException` from `await self.apply_deferred_netvm()` (lines 911 and 921) aborts `use_preload()` mid-transition after unpausing the disposable and deleting `"internal"`, skipping `preload-dispvm-in-progress` cleanup, `app.save()`, and refill, and propagating past `DispVM.get_preload()` (which catches only `asyncio.TimeoutError`) to fail `admin.vm.CreateDisposable` and leak a running, uncleaned DispVM in dom0 when a compromised NetVM triggers deferred-netvm attach or `qubes.WaitForNetworkUplink` failure. Present in both `r43` and `r44`; new relative to `history.tsv` and `ref/tracker/`. Cross-repo variant check also flagged sibling missing exception catches around `apply_deferred_netvm()` in `NetVMMixin.on_domain_started_net` (`net.py:346-357`) and `NetVMMixin.on_domain_unpaused_net` (`net.py:401-409`).

### Low
- None
