# qubes-issues#9279: Salt dry runs with test=True changed qubes in qvm.prefs and qvm.devices

A Salt state run in test mode changed the qube anyway with the stock package. The package is `qubes-mgmt-salt-dom0-qvm-4.3.8-1.fc41.noarch`. With `test=True`, the prefs state set a property and assigned a PCI device, and the devices state assigned a PCI device. The runs still reported `Result: None`, as for a run that changes nothing. With the patch, the same three dry runs left the qube as it was. A state run without test mode still applied both changes.

The runs were live in dom0 of Qubes OS 4.3.2 on 13 December 2026, for [`QubesOS/qubes-issues#9279`](https://github.com/QubesOS/qubes-issues/issues/9279). The patch went out as [QubesOS/qubes-mgmt-salt-dom0-qvm#43](https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm/pull/43) on 13 December 2026, as "Related to" the issue: the issue's own steps call the module directly, which this fix doesn't cover (see Not covered). As of 18 December 2026 both are open. The pull request was revised on 16 December, and the [later record](../QubesOS__qubes-mgmt-salt-dom0-qvm__pr-43-test-mode/README.md) tests the revised commit.

## Result

The test qube starts with `default_dispvm` set to `default-dvm` and no PCI device. After each run the script read the qube back from qubesd. The patched package is 4.3.8-3.u17.

| Dry run | Stock 4.3.8-1 | Patched |
|---|---|---|
| 1. qvm.prefs empties the default disposable | it went from default-dvm to "" | unchanged |
| 2. qvm.devices attaches the PCI device | the device is assigned | unchanged |
| 3. qvm.prefs sets pcidevs | the device is assigned | unchanged |

Each of these runs printed `Result: None` and `Succeeded: 1 (unchanged=1, changed=1)`, with both packages, and showed the predicted change. With the patched package, `state.sls` of a state file with both states also changed nothing in test mode. Run with `test=False`, it applied both, `default_dispvm=""` and `pci=['dom0:00_1f.3:*']`, and printed `Succeeded: 2 (changed=2)`.

Stock package ([before-stock-4.3.8-1.txt](before-stock-4.3.8-1.txt)):

```text
INITIAL default_dispvm=default-dvm
INITIAL pci assigned=[]
[...]
AFTER state.single qvm.prefs test=True -> default_dispvm=
[...]
AFTER state.single qvm.devices attach test=True -> pci assigned=['dom0:00_1f.3:*']
[...]
AFTER state.single qvm.prefs pcidevs test=True -> pci assigned=['dom0:00_1f.3:0x8086:0x2930::p0c0500']
```

Patched package ([after-patched-4.3.8-3.u17.txt](after-patched-4.3.8-3.u17.txt)):

```text
AFTER state.single qvm.prefs test=True -> default_dispvm=default-dvm
[...]
AFTER state.single qvm.devices attach test=True -> pci assigned=[]
[...]
AFTER state.single qvm.prefs pcidevs test=True -> pci assigned=[]
[...]
AFTER state.sls test=True -> default_dispvm=default-dvm pci=[]
[...]
AFTER state.sls test=False -> default_dispvm= pci=['dom0:00_1f.3:*']
```

The commands:

1. `qubesctl --dom0-only state.single qvm.prefs name=<qube> default_dispvm='' test=True`
2. `qubesctl --dom0-only state.single qvm.devices name=<qube> attach='[{"pci:dom0:00_1f.3": []}]' test=True`
3. `qubesctl --dom0-only state.single qvm.prefs name=<qube> pcidevs='["00_1f.3"]' test=True`
4. `qubesctl --dom0-only state.sls u17_9279_test test=True`, then the same with `test=False`

In the logs, `<qube>` is the name of the throwaway test qube.

## What was tested

- Upstream `main`: `763d186277bb74a7e5d1c6bcfbf1e7ca39400591`.
- The patch: commit `38f3e61295c0e74f67a27e2f5d85dda38366bde8` (tree `ab09c9f98dee60641653a93af6ee3757b1e68881`), unsigned at the time. Its diff is [fix.patch](fix.patch).
- The live test used the R4.3.2 release base: `release4.3` `6f4eae2fec77`. Stock is `qubes-mgmt-salt-dom0-qvm-4.3.8-1.fc41.noarch`, and `4.3.8-3.u17.fc41.noarch` was built from `6f4eae2fec77` with the commit cherry-picked cleanly.
- dom0 of a Qubes OS 4.3.2 install in a KVM virtual machine, `hostname=dom0`, `boot_id=24496f04-737e-4e14-9bc8-e8e71ace04e5`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6`. KSM was on in the host, and nothing here depends on timing or memory.
- A throwaway HVM qube with the unused PCI device `dom0:00_1f.3`.

## Not covered

- Direct CLI execution-module calls (`qubesctl qvm.prefs ... test=true`) pass `test=True` in `kwargs` rather than `__opts__['test']` in Salt. `tests/tests-salt-call` notes that direct `MODULE_MODE` does not support `TEST_MODE` for any `qvm.*` function (`qvm.create`, `qvm.tags`, etc.). This fix aligns `qvm.prefs` and `qvm.devices` with `qvm.service`, `qvm.features`, `qvm.tags`, and `qvm.firewall` for `state.single` / `state.sls` / `state.highstate` `test=True` dry runs.
- `qvm.devices` `detach` has a pre-existing R4.3 `TypeError` on line 1178 (`DeviceAssignment(..., devclass=device_type)` instead of `DeviceAssignment.new(...)`). It fails before `unassign()` is reached and is outside this fix.

## Files

- [before-stock-4.3.8-1.txt](before-stock-4.3.8-1.txt): the three dry runs with the stock package
- [after-patched-4.3.8-3.u17.txt](after-patched-4.3.8-3.u17.txt): the package install, the same dry runs, the `state.sls` dry run and the run without test mode
- [fix.patch](fix.patch): the commit

Written with AI assistance: AI agents ran these tests, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
