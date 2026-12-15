# EXP-U4-01: Heap Use-After-Free and Double-Free in dom0 `virtxend` on Failed Live PCI / USB / Controller Detach

## Summary
In `libvirt` (`src/libxl/libxl_driver.c`, shipped on Qubes OS R4.3.2 as `libvirt-daemon-driver-libxl-1000:10.5.0-3.fc41.x86_64` and still unfixed on upstream `libvirt.git` `master`), `libxlDomainDetachHostPCIDevice()`, `libxlDomainDetachControllerDevice()`, and `libxlDomainDetachHostUSBDevice()` look up the target device pointer inside `vm->def->hostdevs[]` / `vm->def->controllers[]` and store that live array pointer in `detach`. When detachment fails before `virDomainHostdevRemove()` / `virDomainControllerRemove()` is reached, the `error:` / `cleanup:` path unconditionally calls `virDomainHostdevDefFree(detach)` / `virDomainControllerDefFree(detach)`, leaving a freed dangling pointer inside `vm->def->hostdevs[idx]` (or `vm->def->controllers[idx]`) in root `virtxend` in dom0.

## Trust Boundary & Trigger Path on Qubes OS R4.3.2
- **Attacker:** Compromised HVM guest kernel (`sys-net`, `sys-usb`, or any HVM qube with a dynamically attached PCI device) or compromised HVM device-model stubdomain (`*-dm`). Also triggered without an attacker whenever detaching a function of a multifunction PCI device from a running HVM qube (`libxlIsMultiFunctionDevice()` returns `true` and jumps to `goto error;`).
- **Victim:** `virtxend` running as `root` in `dom0`.
- **Cross-boundary sequence:**
  1. During live PCI detach (`qvm-pci detach` / Qubes Devices widget -> `qubes-core-admin/qubes/ext/pci.py:506` `vm.libvirt_domain.detachDevice(...)`), `libxlDomainDetachHostPCIDevice()` calls `idx = virDomainHostdevFind(vm->def, hostdev, &detach)` (`src/conf/domain_conf.c:14538`: `*found = def->hostdevs[i]`).
  2. `libxlDomainDetachHostPCIDevice()` calls `libxl_device_pci_remove(cfg->ctx, vm->def->id, &pcidev, 0)` (`force = false`).
  3. In `libxl_pci.c:2079-2246`, `libxl` sends QMP `device_del` to the stubdomain QEMU (triggering an ACPI PCI hot-unplug SCI in the HVM guest) and polls `query-pci` for `LIBXL_QMP_CMD_TIMEOUT` (10s). If a compromised HVM guest kernel ignores the ACPI eject SCI (after exiting `0` from `qubes.DetachPciDevice`) or a compromised stubdomain fails/stalls QMP `device_del`, `libxl_device_pci_remove()` returns `ERROR_TIMEDOUT` / `ERROR_FAIL` (`< 0`).
  4. `libxlDomainDetachHostPCIDevice()` jumps to `goto error;` without removing `vm->def->hostdevs[idx]`, freeing `detach` in place.
  5. Subsequent `vm.libvirt_domain.XMLDesc()` calls from `qubesd` (`qubes/ext/pci.py:404`), retry of `qvm-pci detach`, or VM shutdown (`libxlDomainCleanup()` / `virDomainDefFree()`) read and free `vm->def->hostdevs[idx]` a second time (heap UAF and double-free in dom0 `virtxend`).

## Minimal Maintainer-View Fix
Match `libxlDomainDetachDeviceDiskLive()` and `libxlDomainDetachNetDevice()` in `src/libxl/libxl_driver.c`: free `detach` only on the success path after `virDomainHostdevRemove()` / `virDomainControllerRemove()` has detached the pointer from `vm->def`. Verified `git apply --check` cleanly on both `libvirt-10.5.0-qubes` and `libvirt-master`.
