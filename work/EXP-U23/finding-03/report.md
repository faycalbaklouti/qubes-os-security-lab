# EXP-U23 Finding 03: `admin.vm.Stats` (shipped R4.3.2 / `release4.3`) and `admin.pool.volume.List` (R4.3.2 and `main`) expose out-of-scope qubes to a `ro` GUI domain

## Summary

A GUI domain configured with the shipped `qvm.sys-gui` Salt formula in its restricted `admin-global-permissions: ro` mode receives `include/admin-global-ro` on `@adminvm`. Two `global`/`read` Admin API calls in `90-admin-default.policy` that include `admin-global-ro` lack per-qube filtering:

1. **`admin.vm.Stats`** (shipped `qubes-core-dom0-4.3.53-1.fc41` and `release4.3` `d092db8b` / 4.3.55): calling `admin.vm.Stats` on `dom0` streams live CPU time, CPU usage, and memory statistics for every running qube on the host, including qubes outside `sys-gui`'s scope (`vault`, `e2e-u23-out1`, `e2e-u23-rmgmt`, `sys-audio`, `sys-firewall`, `sys-net`). Fixed on `qubes-core-admin` `main` in commit `4c9e3d0b` ("Filter admin.vm.Stats per qube", 2026-10-12), not backported to `release4.3`.
2. **`admin.pool.volume.List`** (shipped `4.3.53`, `release4.3` `d092db8b`, AND upstream `main` `d6f47cb4`): `QubesAdminAPI.pool_volume_list()` (`qubes/api/admin.py:812` in 4.3.53; `qubes/api/admin.py:1075` on `main`) calls `self.fire_event_for_filter(pool.volumes.keys())`, but `qubes/ext/admin.py` registers no `admin-permission:admin.pool.volume.List` filter handler on either branch. Calling `admin.pool.volume.List+vm-pool` on `dom0` from `sys-gui` (`ro`) returns all 42 volume identifiers in `vm-pool`, enumerating every halted and running out-of-scope qube (`qubes_dom0/vm-vault-private`, `qubes_dom0/vm-e2e-u23-out1-private`, `qubes_dom0/vm-e2e-u23-out-dvm-private`, `qubes_dom0/vm-personal-private`, `qubes_dom0/vm-work-private`, `qubes_dom0/vm-anon-whonix-private`, etc.).

## Threat model and impact

- **Attacker:** Compromised `sys-gui` / `sys-gui-gpu` / `sys-gui-vnc` configured with `admin-global-permissions: ro` (opt-in restricted GUI domain).
- **Victim / boundary crossed:** Metadata confidentiality of out-of-scope qubes (`dom0`-assigned or other-GUI-domain qubes such as `vault`): qube existence/names (halted and running via `admin.pool.volume.List`) and live CPU/memory activity timing (running qubes via `admin.vm.Stats` on R4.3).
- **Severity:** LOW (metadata/existence and resource-usage side-channel exposure in opt-in `ro` GUI domain; no data read or state modification of out-of-scope qubes).
- **qubes-devel steer classification:** Code-analysis finding with no user report; `admin.vm.Stats` is already fixed on `main` (`4c9e3d0b`), and `admin.pool.volume.List` is a minor opt-in info leak (mark `tracker-only` unless a maintainer asks for a follow-up to `4c9e3d0b`).

## Evidence (live nested Qubes OS 4.3.2 lab `u23`, stock 4.3.53)

Environment: private nested Qubes OS 4.3.2 lab `u23` on `aws3` (KVM, KSM on at L0), dom0 `boot_id=0f07d9e6-2e68-42df-b0ed-bdef465f7ae0`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `sys-gui` with `qvm.sys-gui` pillar `admin-global-permissions: ro` and scope narrowed to `e2e-u23-in1`, `e2e-u23-in2`, `e2e-u23-dvm`.

1. **`admin.vm.Stats`** (`poc/events_probe.sh`, `poc/events-probe.log`, `poc/events-scan.txt`):
   - `sys-audio` calling `admin.vm.Stats` on `dom0`: refused (`0` bytes).
   - `sys-gui` (`ro`) calling `admin.vm.Stats` on `dom0`: 625 `vm-stats` events (53,201 bytes), of which **439 events** named 6 running qubes outside `sys-gui`'s scope:
     - `vault`: 26 `vm-stats` events
     - `e2e-u23-out1`: 81 `vm-stats` events
     - `e2e-u23-rmgmt`: 83 `vm-stats` events
     - `sys-audio`: 83 `vm-stats` events
     - `sys-firewall`: 83 `vm-stats` events
     - `sys-net`: 83 `vm-stats` events
2. **`admin.pool.volume.List`** (`poc/f03-pool-volume-list-sys-gui.log`):
   - Command run inside `sys-gui` (`ro`): `qrexec-client-vm dom0 admin.pool.volume.List+vm-pool </dev/null`
   - Returned `0` and 42 volume IDs across all qubes on the system, including out-of-scope halted and running qubes (`qubes_dom0/vm-vault-private`, `qubes_dom0/vm-e2e-u23-out1-private`, `qubes_dom0/vm-e2e-u23-out-dvm-private`, `qubes_dom0/vm-e2e-u23-out-net-private`, `qubes_dom0/vm-e2e-u23-out-tpl-private`, `qubes_dom0/vm-e2e-u23-out-tpl-root`, `qubes_dom0/vm-personal-private`, `qubes_dom0/vm-work-private`, `qubes_dom0/vm-anon-whonix-private`).

## Duplicate check

- Checked `QubesOS/qubes-issues` for `"admin.vm.Stats"` and `"admin.pool.volume.List"`, tracker advisories `01..65`, and `EXP-U7`.
- `admin.vm.Stats` was already fixed upstream on `main` (`4c9e3d0b`, 2026-10-12) for multi-`sys-gui` isolation, without a `release4.3` backport.
- `admin.pool.volume.List` filtering has no open issue or PR upstream and no handler in `qubes/ext/admin.py` on `main` (`d6f47cb4`).

## Suggested fix direction (not patched in this lane)

In `qubes/ext/admin.py` on `main`, register an `admin-permission:admin.pool.volume.List` handler using `self.policy_allows()` (following `4c9e3d0b`): allow all entries for `LinuxKernel` pools (shared kernel images not owned by a single VM), and for VM storage pools allow a volume ID only if it belongs to a domain for which `self.policy_allows(vm, "admin.vm.volume.List", "+", domain.name)` is true (dropping volumes belonging to out-of-scope domains and unowned/orphaned volumes).

## Files

- `poc/events_probe.sh`, `poc/scan_events.py`, `poc/events-probe.log`, `poc/events-scan.txt`
- `poc/f03-pool-volume-list-sys-gui.log`
