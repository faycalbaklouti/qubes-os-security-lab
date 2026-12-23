# Summary: Q44-G-0133 (`qubes-core-admin/qubes/vm/dispvm.py:881-1229`)

## Audit Counts
- **Chunk:** `Q44-G-0133` (`r44`, class `G`, `qubes-core-admin/qubes/vm/dispvm.py:881-1229`, 349 lines)
- **Functions audited:** 16
- **clean:** 10
- **lead:** 6 (`DispVM.gen_disposable`, `DispVM.get_preload`, `DispVM.use_preload`, `DispVM._delete_domain`, `DispVM.cleanup`, `DispVM.start`) — consolidated into **4** leads in `FINDINGS.md`
- **unreachable:** 0
- **not-built:** 0
- **Ledger check:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0133 LEDGER.tsv` -> `OK Q44-G-0133 rows=16` (exit code 0)

## Leads by Confidence

### High
- **LEAD Q44-G-0133-01** (`qubes-core-admin/qubes/vm/dispvm.py:1206`, functions `DispVM.start` and `DispVM._delete_domain`): Permanent AB-BA deadlock in `qubesd` when a disposable halts or crashes mid-start (`_domain_stopped_coro` holds `_domain_stopped_lock` while awaiting `cancel_start()` -> `startup_task`, while `DispVM.start()`'s bare `except:` catches `asyncio.CancelledError` and calls `_delete_domain()` -> `del self.app.domains[self]` -> `remove_from_disk()` -> `_ensure_shutdown_handled()` -> `_domain_stopped_lock`), hanging `admin.vm.Start`/`qrexec` and leaking LVM/storage volumes, VM directories, and tasks (`r44` regression; not present in `r43`).
- **LEAD Q44-G-0133-02** (`qubes-core-admin/qubes/vm/dispvm.py:1073`, functions `DispVM.get_preload` and `DispVM.use_preload`): Uncaught failure from `apply_deferred_netvm()` (guest RPC `qubes.WaitForNetworkUplink`) aborts `use_preload()` mid-transition (leaving `preload-dispvm-in-progress=1`, skipping `app.save()` and refill, and leaking an unpaused running disposable), and `get_preload()` returns `True` without invoking `use_preload()` when `unpause()` runs on a disposable whose `is_fully_usable()` is `False` (also affects `r43`).

### Medium
- **LEAD Q44-G-0133-03** (`qubes-core-admin/qubes/vm/dispvm.py:1174`, functions `DispVM.cleanup` and `DispVM.start`): `DispVM.cleanup()` runs outside `startup_lock` and races `DispVM.start():1204` (`await self._update_ephemeral_storage()` before `super().start()` acquires `startup_lock`), removing the domain concurrently with `private-changes` creation/resize; `DispVM.start():1212` then swallows `QubesVMNotFoundError` via `return` instead of `raise` (`r44`-specific).
- **LEAD Q44-G-0133-04** (`qubes-core-admin/qubes/vm/dispvm.py:1033`, function `DispVM.gen_disposable`): Missing `try/except` rollback when `await dispvm.create_on_disk()` fails leaves a ghost `DispVM` in `app.domains` and `appvm.features["preload-dispvm"]` (poisoning preload slots and stalling subsequent `get_preload()` calls for `1.2 * qrexec_timeout` = 72 s); also notes unmerged duplicate `QubesOS/qubes-issues#11318` / `QubesOS/qubes-core-admin#1000` (cloned firewall rules not saved to disk). Both apply to `r44` and `r43`.

### Low
- None.

## Model
- `ai-gateway/gemini/gemini-4-neon`
