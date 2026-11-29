# QSB-07: Untrusted qube dom0 DoS in qmemman, cyclic block-device recursion in qubesd, vm-update NaN abort, ConnectTCP octal bypass, and device property injection

- **Threat-Model Classification:** **IN QUBES OFFICIAL QSB THREAT MODEL** (Untrusted qube -> dom0 `qmemmand` / `qubesd` / `qubes-vm-update` availability, qrexec policy canonicalization, and untrusted backend device metadata injection)
- **Date:** 2026-11-29
- **Components:**
  - `QubesOS/qubes-core-admin` (commit `525f223`, version `4.4.1`, upstream `main`)
  - `QubesOS/qubes-core-admin-linux` (commit `27643ac`, version `4.4.1`, upstream `main`)
- **Severity:** **MEDIUM** (untrusted qube freezing system-wide memory balancing/VM startup, exhausting dom0 `qubesd` recursion, aborting dom0 batch updates, and bypassing `qubes.ConnectTCP` deny rules)
- **Full Audit Report:** [audit/phase1/core-admin.md](../../audit/phase1/core-admin.md)

## Summary

Five guest-reachable dom0 boundary defects were confirmed and reproduced against upstream `qubes-core-admin` and `qubes-core-admin-linux`:

1. **Oversized XenStore `memory/meminfo` freezes dom0 memory balancing and blocks starting new qubes (`qubes/qmemman/algo.py:42-44, 56`) — MEDIUM:**
   A qube controls its own XenStore key `memory/meminfo`. `parse_meminfo()` checks only `isdigit()` with no length bound. Writing ~310 digits causes `dom.mem_used * CACHE_FACTOR` to raise `OverflowError` inside dom0 `qmemmand`. The poisoned entry remains in `dom_dict`, causing every subsequent `balance()` and `balloon()` call to fail — preventing any qube requiring ballooning from starting until the offending qube is stopped.
2. **Cyclic backend block-device `parent` causes unbounded recursion in dom0 `qubesd` (`qubes/ext/block.py:277-278`) — MEDIUM:**
   A backend qube (such as `sys-usb`) writing `/qubes-block-devices/sda/parent = sda` (or a 2-node cycle) causes `BlockDevice.device_id` to recurse ~2,900 synchronous QubesDB lookups until `RecursionError` inside dom0 `qubesd`, halting `admin.Events` delivery for that backend, breaking `admin.vm.device.block.Available`, and blocking startup of qubes with assignments on that port.
3. **Updated qube emitting `nan` / `-inf` aborts dom0 `qubes-vm-update` batch (`vmupdate/qube_connection.py:344-347`) — MEDIUM:**
   `qubes-vm-update` parses every stderr line from a qube being updated with `float()`. Emitting `nan` or `-inf` propagates into `tqdm`, raising an uncaught error in `feeding()` that aborts the entire multi-qube update batch mid-flight and skips cleanup.
4. **`qubes.ConnectTCP` octal arithmetic bypasses qrexec deny rules (`qubes-rpc/qubes.ConnectTCP:5-6`) — LOW:**
   Bash `[[ "$PORT" -ge 1 ]]` evaluates octal literals (`022` -> 18 in bash, port `22` in `socat`), allowing `+022` to bypass a qrexec `deny +22` rule when `*` is allowed.
5. **Backend device property values ending in `=` inject fake properties (`qubes/device_protocol.py:224`) — LOW:**
   `pack_property` does not escape or reject trailing `=` in backend-controlled QubesDB strings (e.g., `serial='device_id='`), causing `unpack_properties` to misparse subsequent keys and overwrite `device_id`.

## Real-Life Impact

- **Single compromised qube halts system-wide VM creation & memory management:** Any running untrusted qube (e.g., browser AppVM) can write 310 digits to its XenStore `memory/meminfo` node and block the user from starting any new qube needing ballooned memory until the attacker's qube is manually identified and shut down.
- **Compromised `sys-usb` / storage backend disrupts dom0 device management:** A malicious USB/storage backend qube can trigger `RecursionError` in dom0 `qubesd` via cyclic QubesDB `parent` links or spoof device properties via trailing `=` values.
- **Compromised qube disrupts system-wide patching:** One compromised qube during a batch `qubes-vm-update` run can abort security updates for all other templates/qubes in the batch.

## Patching & Verification

- Defensive patches & deterministic pytest/shell regression tests running in `fix-core-admin-all` (`patches/qubes-core-admin.patch`, `patches/qubes-core-admin-linux.patch`).
