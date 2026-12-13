# End-to-End Proof: `QubesOS/qubes-mgmt-salt-dom0-qvm` `test=True` mode (`QubesOS/qubes-issues#9279`)

- **Upstream base (`main`)**: `763d186277bb74a7e5d1c6bcfbf1e7ca39400591`
- **Patch commit (unsigned, ready to sign)**: `38f3e61295c0e74f67a27e2f5d85dda38366bde8` (tree `ab09c9f98dee60641653a93af6ee3757b1e68881`)
- **R4.3.2 release base tested live**: `release4.3` `6f4eae2fec77` (`qubes-mgmt-salt-dom0-qvm-4.3.8-1.fc41.noarch` stock vs `4.3.8-3.u17.fc41.noarch` built from `6f4eae2fec77` + clean cherry-pick)
- **Environment**: Nested Qubes OS 4.3.2 lab (`KSM on at L0`; `hostname=dom0`, `boot_id=24496f04-737e-4e14-9bc8-e8e71ace04e5`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6`, throwaway HVM `e2e-u17-9279` with unused PCI device `dom0:00_1f.3`).

## Summary of Results

| Check | Stock (`4.3.8-1.fc41`) | Patched (`4.3.8-3.u17.fc41`) | Raw Log |
|---|---|---|---|
| `qubesctl --dom0-only state.single qvm.prefs name=e2e-u17-9279 default_dispvm='' test=True` | Reported `Result: None (unchanged=1)`, mutated `default_dispvm` from `default-dvm` to `""` | Reported `Result: None (unchanged=1)` with predicted diff; `default_dispvm` remained `default-dvm` | [before-stock-4.3.8-1.txt](before-stock-4.3.8-1.txt), [after-patched-4.3.8-3.u17.txt](after-patched-4.3.8-3.u17.txt) |
| `qubesctl --dom0-only state.single qvm.devices name=e2e-u17-9279 attach='[{"pci:dom0:00_1f.3": []}]' test=True` | Reported `Result: None (unchanged=1)`, assigned `dom0:00_1f.3:*` to live VM | Reported `Result: None (unchanged=1)` with predicted diff; PCI assigned list remained `[]` | [before-stock-4.3.8-1.txt](before-stock-4.3.8-1.txt), [after-patched-4.3.8-3.u17.txt](after-patched-4.3.8-3.u17.txt) |
| `qubesctl --dom0-only state.single qvm.prefs name=e2e-u17-9279 pcidevs='["00_1f.3"]' test=True` | Reported `Result: None (unchanged=1)`, assigned `dom0:00_1f.3:0x8086:0x2930::p0c0500` | Reported `Result: None (unchanged=1)` with predicted diff; PCI assigned list remained `[]` | [before-stock-4.3.8-1.txt](before-stock-4.3.8-1.txt), [after-patched-4.3.8-3.u17.txt](after-patched-4.3.8-3.u17.txt) |
| `qubesctl --dom0-only state.sls u17_9279_test test=True` -> live apply regression (`test=False`) | N/A | `test=True`: unchanged (`default-dvm`, `[]`); `test=False`: `Succeeded: 2 (changed=2)`, applied `default_dispvm=""` and `pci=['dom0:00_1f.3:*']` | [after-patched-4.3.8-3.u17.txt](after-patched-4.3.8-3.u17.txt) |

## Caveats & Untested Scope

- Direct CLI execution-module calls (`qubesctl qvm.prefs ... test=true`) pass `test=True` in `kwargs` rather than `__opts__['test']` in Salt, and `tests/tests-salt-call` notes that direct `MODULE_MODE` does not support `TEST_MODE` for any `qvm.*` function (`qvm.create`, `qvm.tags`, etc.). This fix aligns `qvm.prefs` and `qvm.devices` with `qvm.service`, `qvm.features`, `qvm.tags`, and `qvm.firewall` for `state.single` / `state.sls` / `state.highstate` `test=True` dry runs.
- `qvm.devices` `detach` has a pre-existing R4.3 `TypeError` on line 1178 (`DeviceAssignment(..., devclass=device_type)` instead of `DeviceAssignment.new(...)`), which fails before `unassign()` is reached; left outside the scope of this PR.
