# PATCH-SPEC for EXP-U69-02 (for Claude patch writer)

Read `drivers/xen/xen-pciback/{pciback_ops.c,xenbus.c,vpci.c,passthrough.c,pci_stub.c,conf_space.c}` in full before editing.

## Owner and invariant
Every `xen_pcibk_do_one_op()` execution must be serialized against device removal and release (`xen_pcibk_remove_device()`, `pcistub_put_pci_dev()`, `pcistub_remove()`), so `dev`, `dev_data`, `dev_data->config_fields`, and the device's MSI/MSI-X/INTx state cannot be torn down or reassigned while an op is in flight.

## Required fix (in words)
1. Check lock ordering carefully first:
   - `xen_pcibk_reconfigure()` (`xenbus.c:376`) and `xen_pcibk_disconnect()` (`xenbus.c:69`) hold `pdev->dev_lock` and call `xen_pcibk_remove_device()` -> `xen_pcibk_release_pci_dev()` -> `device_lock(&dev->dev)` -> `pcistub_put_pci_dev()` -> `down_write(&pcistub_sem)`.
   - `pcistub_remove()` (`pci_stub.c:650`) is called with `device_lock(&dev->dev)` already held and calls `xen_pcibk_release_pci_dev(found_psdev->pdev, dev, false)` -> `vpci_dev->lock` -> `pcistub_put_pci_dev()` -> `down_write(&pcistub_sem)`.
   - Therefore `xen_pcibk_do_one_op()` MUST NOT acquire `pdev->dev_lock` if `xen_pcibk_disconnect()` calls `flush_work(&pdev->op_work)` while holding `pdev->dev_lock` (that would AB-BA deadlock!).
2. Recommended lock-order-safe design:
   - In `vpci.c` (`__xen_pcibk_release_pci_dev`) and `passthrough.c` (`__xen_pcibk_release_pci_dev`): unlink the `pci_dev_entry` from `dev_list` under `vpci_dev->lock` / `dev_data->lock` first (so no new `xen_pcibk_do_one_op()` can find `dev`), unlock `vpci_dev->lock`, and **before** calling `pcistub_put_pci_dev(found_dev)`, synchronize against any in-flight `xen_pcibk_do_one_op()`!
   - Wait: can `__xen_pcibk_release_pci_dev()` call `flush_work(&pdev->op_work)`? Check carefully:
     - If `xen_pcibk_do_one_op()` does NOT take `pdev->dev_lock` and does NOT take `device_lock(&dev->dev)` (except check whether `pci_enable_device`/`pci_enable_msix_exact`/`pci_set_power_state` take `device_lock` — they do NOT, though `pcistub_remove` holds `device_lock`), wait: what if the guest keeps `_XEN_PCIF_active` set forever so `xen_pcibk_do_op()`'s `do { ... } while (xen_pcibk_test_op_pending(pdev));` loop never exits? (That's the `M4-02` loop!)
     - Better than `flush_work(&pdev->op_work)` inside the loop: protect per-op execution with a dedicated mutex `pdev->op_lock` (or `rw_semaphore` / `srcu` / `per-dev` lock), OR take `pdev->op_lock` around each single `xen_pcibk_do_one_op()` call (NOT across the `do ... while` loop!) and take `pdev->op_lock` in `__xen_pcibk_release_pci_dev()` AFTER unlinking `dev` from `dev_list` and BEFORE calling `pcistub_put_pci_dev(found_dev)`!
     - Trace lock order with `pdev->op_lock`:
       - `xen_pcibk_do_one_op()`: acquires `op_lock` -> calls `xen_pcibk_get_pci_dev()` (acquires/releases `vpci_dev->lock`) -> performs one PCI op -> releases `op_lock`.
       - `__xen_pcibk_release_pci_dev()` (called from both `xen_pcibk_remove_device()` under `dev_lock` and `pcistub_remove()` under `device_lock`): acquires `vpci_dev->lock`, removes `e`, releases `vpci_dev->lock`; then acquires `pdev->op_lock` and immediately releases `pdev->op_lock` (barrier waiting for any single in-flight `do_one_op` that saw `e` to finish; because `e` is already unlinked, no later `do_one_op` can ever find `dev`); then calls `pcistub_put_pci_dev(found_dev)`.
       - Lock hierarchy is strictly: `dev_lock` / `device_lock` -> `op_lock` -> `vpci_dev->lock` (and `pcistub_sem` is only taken AFTER `op_lock` is released!). Zero AB-BA cycles, zero `flush_work` stall even if a hostile guest keeps `_XEN_PCIF_active` set!
       - Also check `xen_pcibk_do_one_op()` itself does not hold `op_lock` across `pcistub_sem` (verified: `do_one_op` never takes `pcistub_sem`, `dev_lock`, or `device_lock`).
   - Also check `pcistub_remove()` (`pci_stub.c:674-688`): snapshot `pdev = found_psdev->pdev` safely under `found_psdev->lock` (instead of unlocked read of `found_psdev->pdev`) before calling `xen_pcibk_release_pci_dev(pdev, found_psdev->dev, false)`.

## Must-keep-working checks
- PCI passthrough attach, normal DMA/MSI/MSI-X operation, live `qvm-pci detach` and re-attach (`sys-net`, `sys-usb`, throwaway HVM with emulated PCI device).
- `pciback` sysfs `unbind`/`bind` and `allow_interrupt_control` stubdom path.
- Lockdep clean under `CONFIG_PROVE_LOCKING=y`.
