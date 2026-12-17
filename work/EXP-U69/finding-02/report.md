# xen-pciback: a PCI operation can still run on a device that dom0 is detaching [bug:low]

When dom0 detaches a PCI device from a running qube, xen-pciback resets and releases the device while the qube's last configuration or MSI-X request may still be running in a work item. The work item looked the device up without keeping a reference, and the detach doesn't wait for it. The realistic outcomes are a dom0 kernel BUG, when an MSI-X enable runs into the reset, or a device that is enabled again after its reset.

This is not a security issue under the Qubes threat model. The attacker would be a compromised stub domain or a PV qube with an assigned device, and it controls only the timing of its own requests. The detach is started from dom0 (`qvm-pci detach` on a running qube, or unbinding the device from pciback), and the outcome is a dom0 crash or the state of a device after release. No memory is freed under the work item on the default path. This is from source reading only, and nothing was run.

## Where it is

The functions below are identical in Linux 6.18.68 (Qubes stable-6.18) and 7.3.9.

- `xen_pcibk_do_one_op()` (`drivers/xen/xen-pciback/pciback_ops.c`) gets the device from `xen_pcibk_get_pci_dev()`. The vpci and passthrough lookups drop the backend's list lock before returning the pointer.
- A reconfigure (`xen_pcibk_reconfigure()` -> `xen_pcibk_remove_device()` in `xenbus.c`) removes the device from the list and calls `pcistub_put_pci_dev()` (`pci_stub.c`). That resets the device, restores its saved state, disables MSI and MSI-X in `xen_pcibk_reset_device()` and frees the configuration fields an administrator added through the `quirks` sysfs file. It doesn't take `pdev->dev_lock` against the work item and doesn't flush it.
- If the reset frees the MSI-X IRQs between `pci_enable_msix_exact()` and `xen_pirq_from_irq()` in `xen_pcibk_enable_msix()`, `pirq_from_irq()` hits `BUG_ON(info == NULL)`.

The earlier report called this a use-after-free. It isn't one on the default path: the `pci_dev` and its `xen_pcibk_dev_data` stay allocated while the device is bound to pciback. `dev_data` is freed only after `pcistub_remove()`, that is, when dom0 unbinds the device from pciback, which prints a warning if a domain still uses it. Quirk fields exist only when an administrator adds them.

## What a fix has to do

After the reconfigure takes the device off the backend's list, it should wait for the operation work (`flush_work(&pdev->op_work)`) before releasing the device, so an operation that already found the device finishes first. Operations that arrive later won't find it. Full teardown already does this in `xen_pcibk_disconnect()`. No patch was written for this note.

Written with AI assistance: Gemini 4 Neon found the race by source review, and Claude Opus 5.5 re-read the code, narrowed the impact and wrote this note. Nothing was run.
