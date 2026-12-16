# FACTS: QubesOS/qubes-mgmt-salt-dom0-qvm#43

Title: Honor test mode in qvm.prefs and qvm.devices [bug:mid]
Kind: bug, not security. It is the dom0 administrator's own Salt states, and no trust boundary is crossed.

## Visible facts (V)

- Symptom: a Salt dry run (a state run with `test=True`) of `qvm.prefs` or `qvm.devices` changes the qube anyway. It sets the property or assigns the PCI device, while the output reports `Result: None` with the change as only predicted.
- Who hits it: anyone who uses `test=True` to preview a state that sets qube properties (`qvm.prefs`) or attaches devices (`qvm.devices attach`, `qvm.prefs pcidevs`). This includes highstate previews.
- Cause: `prefs()` and `devices()` make their qubesadmin calls (setting or resetting the property, assigning and unassigning devices) without checking test mode.
- Change: skip those calls in test mode and still report the predicted changes. That is what `service()`, `features()`, `tags()` and `firewall()` in the same file already do. There are six guarded blocks, and no other change.
- Limit that decides the issue line: the reproducer in QubesOS/qubes-issues#9279 calls the module directly (`qubesctl qvm.prefs ... test=true`). A direct module call still ignores `test=true`, and `tests/tests-salt-call` already notes that direct module calls don't support test mode. Changing that would mean changing the argument handling all `qvm.*` functions share, so it is left out. Hence "Related to", not "Fixes".

## Testing facts (T: the bold Testing and verification spoiler, 3-5 sentences)

- Where: Qubes OS 4.3.2 dom0 (nested lab under KVM), python3-qubesadmin 4.3.36, salt 3007.15.
- Built as shipped: the signed stock SRPM qubes-mgmt-salt-dom0-qvm-4.3.8-1.fc41 rebuilt with this commit applied as a patch (4.3.8-2 test build). The commit cherry-picks cleanly onto release4.3, and `prefs()` and `devices()` are identical on main and release4.3.
- Arms: stock 4.3.8-1, patched, then the signed stock RPM reinstalled.
- Before: all three dry runs changed the throwaway qube (default_dispvm from `default-dvm` to `None`, and PCI device 00_1f.3 assigned, twice).
- After: the same three dry runs still printed the predicted changes and left the qube unchanged.
- Stock reinstalled: all three dry runs changed the qube again.
- Normal use: with the patched build and no `test=True`, the same states applied every change (default_dispvm set to none and then back to its default, PCI device assigned through `attach` and through `pcidevs`).
- Untested: the `detach` branch of `qvm.devices`. It fails before reaching the guarded call: it builds `DeviceAssignment(backend, port, devclass=...)`, which `DeviceAssignment.__init__` in python3-qubesadmin 4.3.36 doesn't accept, so it raises `TypeError`. That is a separate bug, not changed here. The guard on its `unassign()` keeps every device write in `devices()` under the same rule.
- Proof link: PROOF_URL

## Decisive lines (F: one plain fold per arm; command plus the few lines that show it)

Command for each dry run (qube `<qube>`, PCI device `00_1f.3`):
`qubesctl --dom0-only state.single qvm.prefs name=<qube> default_dispvm='' test=True`
`qubesctl --dom0-only state.single qvm.devices name=<qube> attach='[{"pci:dom0:00_1f.3": []}]' test=True`
`qubesctl --dom0-only state.single qvm.prefs name=<qube> pcidevs='["00_1f.3"]' test=True`
Each printed `Result: None` in all three arms. The qube state was checked with qubesadmin after each run. Before each run the qube was reset to default_dispvm=default-dvm with no PCI devices.

Stock 4.3.8-1 (logs/1-stock.txt):
```
AFTER dry-run prefs -> default_dispvm=None (is default: False) pci assigned=[]
AFTER dry-run devices attach -> default_dispvm='default-dvm' (is default: False) pci assigned=['00_1f.3']
AFTER dry-run prefs pcidevs -> default_dispvm='default-dvm' (is default: False) pci assigned=['00_1f.3']
```
Patched (logs/2-patched.txt):
```
AFTER dry-run prefs -> default_dispvm='default-dvm' (is default: False) pci assigned=[]
AFTER dry-run devices attach -> default_dispvm='default-dvm' (is default: False) pci assigned=[]
AFTER dry-run prefs pcidevs -> default_dispvm='default-dvm' (is default: False) pci assigned=[]
```
Patched, normal application without test=True (logs/2-patched.txt):
```
AFTER apply prefs -> default_dispvm=None (is default: False) pci assigned=[]
AFTER apply devices attach -> default_dispvm=None (is default: False) pci assigned=['00_1f.3']
AFTER apply prefs back to default -> default_dispvm=None (is default: True) pci assigned=['00_1f.3']
AFTER apply prefs pcidevs -> default_dispvm='default-dvm' (is default: False) pci assigned=['00_1f.3']
```
Stock reinstalled (logs/3-reverted.txt): the same three lines as stock.

## References

- Related to QubesOS/qubes-issues#9279 (user report, P: default).
