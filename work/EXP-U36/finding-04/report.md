# EXP-U36 Finding 04: `VMConfig` accepts `vm-config.*` values >= 3,072 bytes that crash `qvm-start`, and `QubesVM.kill()` aborts startup cleanup on `await self.startup_task`, leaving failed domains orphaned in `Transient` (`[bug:mid]`, tracker-only)

## Summary

Two distinct bugs were confirmed live in `logs/v1_vm_config.py.log` and `logs/v1b_template_noninherit.log` on `QubesOS/qubes-core-admin` `main` (`e4f81ba169bc`):

1. **Unchecked QubesDB value-size limit in `qubes/ext/vm_config.py` (`on_domain_feature_set` / `on_domain_qdb_create`):**
   - QubesDB enforces `MAX_DATA_COUNT = 3072` bytes including the trailing NUL (`<= 3,071` value bytes). `VMConfig` checks key length (`len(config) > 52`, with a mismatched error string `"VM config name must not exceed 46 bytes"` at `vm_config.py:55`), but never checks `len(str(value))` against `3,071` bytes.
   - Live (`v1_vm_config.py.log` section `3a`): on a running qube, `len=3071` succeeds (`qubesdb-read` returns 3,071 bytes + newline), whereas `len=3072..5000` raises an unhandled `qubesdb.Error: (0, 'Error')` in `qubesd` (`Got empty response from qubesd`) while leaving the oversized feature stored in `vm.features`.
   - Live (`v1_vm_config.py.log` section `3b`): on a **halted** qube, setting a 5,000-byte `vm-config.oversize` feature returns `OK` (`if not vm.is_running(): return`) and persists to `qubes.xml`; the next `qvm-start` crashes in `on_domain_qdb_create` (`vm_config.py:43`: `qubesdb.Error: (0, 'Error')`).

2. **Failed-startup cleanup abort in `QubesVM.kill()` / `QubesVM.cancel_start()` (`qubes/vm/qubesvm.py:1526,1732,2117`, main-only commit `9bb1f6d8`):**
   - When `QubesVM._start()` fails after libvirt has already booted the Xen domain (`Received qid '18' and xid '25'`, `create_qdb_entries()` raises `qubesdb.Error`), `_start()` runs `asyncio.ensure_future(self.kill())`.
   - `QubesVM.kill()` calls `cancelled_start = await self.cancel_start()` (`qubesvm.py:2117`), and `cancel_start()` (`qubesvm.py:1526`) executes `await self.startup_task` without catching non-`CancelledError` exceptions.
   - Because `self.startup_task` finished with `qubesdb.Error(0, 'Error')`, `await self.startup_task` re-raises that exception inside `kill()`, aborting `kill()` (`ERROR asyncio[20844]: Task exception was never retrieved ... coro=<QubesVM.kill() done ... exception=Error(0, 'Error')>`) **before** `self.libvirt_domain.destroy()` at `qubesvm.py:2131` ever runs.
   - The Xen domain (`xid=25`) remains alive in Xen without `qrexec-daemon` while `qubesd` leaves the qube wedged in `power="Transient"` (`v1b_template_noninherit.log` `0a`, where `xl destroy work-test` returned `rc=0`).

## Duplicate boundary

- Key-name validation running on post-set `domain-feature-set:*` instead of `domain-feature-pre-set:*` in `vm_config.py` is **already covered** in tracker Advisory 42 (`patches/verified/saturation/s5-admin-salt-ansible-aem/qubes-core-admin-s5b-main.patch`, patch 1/7) and is **not** re-claimed here.
- Neither the `> 3,071`-byte value validation (and `"46 bytes"` -> `"52 bytes"` message) nor the main-only `cancel_start()` exception propagation aborting `kill()` on startup failure is in Advisory 42, `submissions.md`, `JUDGE-QUEUE`, or upstream PRs.

## Threat-model classification

- **Non-security reliability bug (`bug:mid`, `tracker-only`):** Only `dom0` or a management qube granted `admin.vm.feature.Set` on the target qube can set `vm-config.*` features (guest `qubes.FeaturesRequest` cannot, verified in `v1_vm_config.py.log` `4c`).

## Evidence & reproduction

- Evidence tier: **live nested Qubes OS R4.4 lab** (`u36` on `aws4`, KSM on at L0, dom0 `boot_id=dd0eb0cf-7552-4e84-ad92-4d162043bd03`).
- Scripts and traces: `poc/v1_vm_config.py`, `poc/v1_vm_config.py.log`, `poc/v1b_template_noninherit.log`.
- Fix specification: `patch/PATCH-SPEC.md`.
