Salt dry runs set qube properties or assign PCI devices despite reporting only predicted changes. Both `qvm.prefs` and `qvm.devices` report `Result: None`.

With `test=True`, both states now report predicted changes but skip the qubesadmin calls that set or reset properties or assign or unassign devices.

The issue's direct module call (`qubesctl qvm.prefs ... test=true`) still ignores `test=true`. Supporting it would require changing how all `qvm.*` functions handle arguments.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 dom0 nested under KVM, rebuilding the stock 4.3.8-1 SRPM with this patch. On stock, all three dry runs below changed a throwaway qube: default_dispvm went from `default-dvm` to `None`, and PCI device 00_1f.3 was assigned twice. Patched dry runs reported the same predictions without changing the qube. Without `test=True`, the states applied every change. I didn't test the `detach` branch, which fails earlier with a `TypeError` from `DeviceAssignment` in python3-qubesadmin 4.3.36, a separate bug. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/13f990f7e995180d201cd90452e46255da708eeb/proofs/QubesOS__qubes-mgmt-salt-dom0-qvm__pr-43-test-mode/README.md

</details>

<details><summary>Stock 4.3.8-1</summary>

```
qubesctl --dom0-only state.single qvm.prefs name=<qube> default_dispvm='' test=True
qubesctl --dom0-only state.single qvm.devices name=<qube> attach='[{"pci:dom0:00_1f.3": []}]' test=True
qubesctl --dom0-only state.single qvm.prefs name=<qube> pcidevs='["00_1f.3"]' test=True
```

Each run printed `Result: None`. Before each run the qube was reset to default_dispvm=default-dvm with no PCI devices.

```
AFTER dry-run prefs -> default_dispvm=None (is default: False) pci assigned=[]
AFTER dry-run devices attach -> default_dispvm='default-dvm' (is default: False) pci assigned=['00_1f.3']
AFTER dry-run prefs pcidevs -> default_dispvm='default-dvm' (is default: False) pci assigned=['00_1f.3']
```

</details>

<details><summary>Patched</summary>

The same three dry runs:

```
AFTER dry-run prefs -> default_dispvm='default-dvm' (is default: False) pci assigned=[]
AFTER dry-run devices attach -> default_dispvm='default-dvm' (is default: False) pci assigned=[]
AFTER dry-run prefs pcidevs -> default_dispvm='default-dvm' (is default: False) pci assigned=[]
```

The same states without `test=True`, plus one that sets default_dispvm back to its default:

```
AFTER apply prefs -> default_dispvm=None (is default: False) pci assigned=[]
AFTER apply devices attach -> default_dispvm=None (is default: False) pci assigned=['00_1f.3']
AFTER apply prefs back to default -> default_dispvm=None (is default: True) pci assigned=['00_1f.3']
AFTER apply prefs pcidevs -> default_dispvm='default-dvm' (is default: False) pci assigned=['00_1f.3']
```

</details>

<details><summary>Stock reinstalled</summary>

The same three dry runs changed the qube again:

```
AFTER dry-run prefs -> default_dispvm=None (is default: False) pci assigned=[]
AFTER dry-run devices attach -> default_dispvm='default-dvm' (is default: False) pci assigned=['00_1f.3']
AFTER dry-run prefs pcidevs -> default_dispvm='default-dvm' (is default: False) pci assigned=['00_1f.3']
```

</details>

Related to QubesOS/qubes-issues#9279

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on a Qubes OS 4.3.2 test system, with nothing checked by hand.
