# EXP-U17-04: `qvm.prefs` and `qvm.devices` Salt execution modules ignore `test=True` dry-run mode and mutate live VMs (`qubes-issues#9279`)

Unlike `qvm.service`, `qvm.features`, `qvm.tags`, and `qvm.firewall` in the same file, `prefs()` and `devices()` in `_modules/ext_module_qvm.py` never check `__opts__['test']` before mutating VM properties (`setattr`/`delattr`) or device assignments (`assign`/`unassign`). Running `qubesctl ... test=True` silently changes live qube settings (`netvm`, `default_dispvm`, PCI passthrough assignments) in `dom0`.

| Field | Value |
|---|---|
| Repository | `QubesOS/qubes-mgmt-salt-dom0-qvm` (`main` `763d186277bb74a7e5d1c6bcfbf1e7ca39400591`) |
| Shipped R4.3.2 package | `qubes-mgmt-salt-dom0-qvm-4.3.8-1.fc41.noarch` (`/srv/salt/_modules/ext_module_qvm.py:962-995, 1140-1185`) |
| Existing user report | [`QubesOS/qubes-issues#9279`](https://github.com/QubesOS/qubes-issues/issues/9279) (open, unassigned, no linked PR, not claimed in `ISSUE-FIX-CLAIMS.txt`) |
| Boundary crossed | None (functional `dom0` Salt bug; no security impact claimed) |
| Severity / proposed tag | **LOW / Functional** (`[bug:mid]`, user-reported dry-run mutation of security-relevant VM properties/devices) |
| Upstream disposition | `existing-issue` (`QubesOS/qubes-issues#9279` per `qubes-devel` steer; needs live `dom0` `qubesctl` E2E run before PR submission) |
| Evidence | `poc/test_finding_04.py`, `poc/before.txt`, `poc/after.txt`, `patch/0001-qvm-honor-test-mode-in-qvm.prefs-and-qvm.devices.patch` |

## Fix & Verification

`patch/0001-qvm-honor-test-mode-in-qvm.prefs-and-qvm.devices.patch` guards `assign()`, `unassign()`, `delattr()`, and `setattr()` in `prefs()` and `devices()` with `if not __opts__.get('test'):`, while keeping change calculation (`status.changes` and `result=None` via `Status._finalize(test_mode=True)`) and detach existence checks intact.

- Pre-fix (`poc/before.txt`): `test_finding_04.py` (reproducing `#9279`'s `default_dispvm=""` + `netvm` + PCI `devices` attach with `test=True`) FAILS (`prefs() mutated default_dispvm in test mode: None`; `devices() attached PCI device in test mode`).
- Post-fix (`poc/after.txt`): `2 passed in 0.03s`, `git apply --check --whitespace=error` exit `0`.
