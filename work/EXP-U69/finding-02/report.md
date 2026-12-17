# xen-pciback work item races PCI hot-unplug detach and unbind in dom0

A compromised stubdomain or PV qube with an assigned PCI device can keep a backend PCI operation running in dom0 while the device detaches or unbinds. The work item holds no lock or reference on the device, and hot-unplug does not drain that work item. As a consequence, dom0 can free configuration fields or driver data, disable MSI-X mid-operation, or let the detached guest reconfigure the device after release.

Security grounds: a compromised HVM device-model stubdomain or PV PCI guest controls requests on the shared PCI page and the timing of its frontend reconfigure transition. The race crosses the stubdomain or PV guest to dom0 kernel boundary on default Qubes OS 4.3.2 and R4.4 systems during PCI hot-unplug or driver unbind. This report rests on static source analysis of Linux 6.18.68 and 7.3.9. No live crash harness ran.

## Root cause

In `drivers/xen/xen-pciback/pciback_ops.c` (lines 321-395), `xen_pcibk_do_one_op()` runs on the system workqueue without holding the device lock, backend mutex, or stub semaphore. At line 333, it looks up the PCI device pointer and drops the list lock without taking a device reference. The work item then reads driver data and performs sleeping configuration and interrupt operations on that device.

At the same time, hot-unplug in `xen_pcibk_remove_device()` (`xenbus.c:273-300, 485`) or unbind in `pcistub_remove()` (`pci_stub.c:650-697`) unlinks the device and calls `pcistub_put_pci_dev()` without draining the work item. That overlap exposes four bugs in dom0:

- `xen_pcibk_config_free_dyn_fields()` at `pci_stub.c:325` and `conf_space.c:341-353` removes and frees dynamic quirk entries while config reads and writes walk that same list unlocked (`conf_space.c:180, 220`).
- `pcistub_device_release()` (`pci_stub.c:153-154`) frees driver data and clears the driver-data pointer while the work item still dereferences it.
- `xen_pcibk_reset_device()` calls `pci_disable_msix()` concurrently with `xen_pcibk_enable_msix()`. If teardown frees MSI-X IRQs between `pci_enable_msix_exact()` at `pciback_ops.c:231` and `xen_pirq_from_irq()` at line 237, `pirq_from_irq()` hits a kernel bug check on a NULL descriptor.
- A delayed work item can enable the device, set bus mastering, or write config space after `pcistub_put_pci_dev()` has reset the device and released it for reuse.

## Affected versions

- Linux `v6.18.68` on Qubes `stable-6.18` (`bca48be27d32`)
- Linux `v7.3.9` on Qubes `main` (`869282ab7274`)
- Upstream `linux-next` (`3d13cb0c61f3`)

## Duplicate check

Distinct from earlier `xen-pciback` disconnect deadlock, negative-offset, suspend, and AER advisories, and absent from xenbits advisories through XSA-552.

Written with AI assistance: Gemini 4 Neon performed the static source audit of Linux 6.18.68 and 7.3.9 without running a live crash test.
