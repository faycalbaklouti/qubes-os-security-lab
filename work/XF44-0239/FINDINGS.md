# Findings — X44-0239 (`tools/libs/light/libxl_nic.c:1-566`, tree `r44`)

## LEAD X44-0239-01 | tools/libs/light/libxl_nic.c:551 | NIC hot-remove and hot-add ignore HVM stubdomain mirrored vif, letting an HVM guest keep old NetVM access

### Consequences
- **Retained network connectivity to the old NetVM after NIC detach (`shown`)**: When dom0 detaches an HVM qube's NIC (for example `qvm-prefs <hvm> netvm ''` or switching `netvm` from `sys-firewall` to `sys-whonix`), `libxl_device_nic_remove` / `libxl_device_nic_destroy` (`libxl_nic.c:551`) removes only the HVM guest's own PV vif (`/local/domain/<guest_domid>/device/vif/<devid>`) and leaves the stubdomain's mirrored PV vif (`/local/domain/<stubdom_domid>/device/vif/<devid>`) connected to the old NetVM (`backend_domid`). Any HVM guest whose emulated NIC stays active keeps sending and receiving traffic through the old NetVM via QEMU and `br0` inside the stubdomain.
- **Traffic bypasses `netvm` reassignment (`shown`)**: On a runtime `netvm` switch (`sys-firewall` -> `sys-whonix`), `libxl__device_nic_add` (`libxl_nic.c:271-276`) and `libxl__device_nic_setdefault` (`libxl_nic.c:96-102`) attach a PV-only vif (`LIBXL_NIC_TYPE_VIF`) to `guest_domid` only without touching the stubdomain's vif, so emulated-NIC traffic continues exiting through the previous NetVM while `qubesd` reports the new `netvm`.
- **Policy/anonymity boundary bypass (`inferred`)**: A compromised Linux HVM kernel (or an uncompromised Windows/non-PV-net HVM) can intentionally keep its emulated PCI NIC plugged rather than issuing `xen_emul_unplug` and continue exfiltrating or routing clearnet traffic through the previous NetVM after the user isolates the qube (`netvm=none`) or switches it to `sys-whonix`.

### Path from attacker to the line
1. **Boot-time mirrored vif creation (dom0 -> stubdomain)**:
   - `qubes-core-admin`: `templates/libvirt/xen.xml:172-176` includes `templates/libvirt/devices/net.xml` when `vm.netvm` is set at boot, and `xen.xml:187-208` configures `<emulator type="stubdom-linux" cmdline="... -qubes-net:..."/>` for HVM qubes (`device_model_stubdomain = true`).
   - `tools/libs/light/libxl_create.c:1425` calls `libxl__device_nic_set_devids()` -> `libxl__device_nic_setdefault(gc, domid, &d_config->nics[i], false)` (`tools/libs/light/libxl_nic.c:526, 95-103`), which sets `nic->nictype = LIBXL_NIC_TYPE_VIF_IOEMU` for HVM domains at creation time (`hotplug == false`).
   - `tools/libs/light/libxl_dm.c:2107` calls `libxl__dm_vifs_from_hvm_guest_config()` (`libxl_dm.c:1842-1859`), copying every `guest_config->nics[i]` into `dm_config->nics[i]` with `LIBXL_NIC_TYPE_VIF`.
   - `tools/libs/light/libxl_dm.c:2288` defaults `dm_config->nics[i]` and `libxl_dm.c:2546` calls `libxl__add_nics(egc, ao, dm_domid, d_config, &sdss->multidev)` (`libxl_nic.c:550` -> `libxl_nic.c:271-276`), attaching `/local/domain/<stubdom_domid>/device/vif/<devid>` to the boot-time NetVM (`backend_domid`).
2. **Attacker action inside HVM guest**:
   - The HVM guest kernel does not unplug its emulated NIC via Xen platform PCI `xen_emul_unplug` (either because the OS lacks PV network drivers or because a compromised HVM kernel omits the unplug write) and sends Ethernet frames through the emulated NIC to QEMU in the stubdomain, which bridges TAP to the stubdomain's `eth0` (`vif/<devid>`).
3. **Runtime NIC detach / `netvm` switch (dom0 -> `libxl_nic.c:551, 271-276`)**:
   - `qubes-core-admin`: `qubes/vm/mix/net.py:455-487` (`NetVMMixin.detach_network`) calls `self.libvirt_domain.detachDevice(...)`, invoking libvirt `libxlDomainDetachNetDevice()` -> `libxl_device_nic_remove(ctx, domid, &nic, 0)` (`tools/libs/light/libxl_nic.c:551`).
   - `LIBXL_DEFINE_DEVICE_REMOVE(nic)` (`libxl_nic.c:551` -> `tools/libs/light/libxl_internal.h:3838-3842, 3745-3770`) calls `libxl__device_from_nic(gc, domid, type, device)` (`libxl_nic.c:546`) and `libxl__initiate_device_generic_remove(egc, aodev)` for `domid` only; it never calls `libxl_get_stubdom_id(ctx, domid)`.
   - On re-attach (`qubes/vm/mix/net.py:429-453` -> `attachDevice()` -> `libxl_device_nic_add` at `libxl_nic.c:549` -> `libxl__device_nic_add` at `libxl_nic.c:271-276`), `libxl__device_add_async` runs with `hotplug = true`, so `libxl__device_nic_setdefault` (`libxl_nic.c:98-99`) sets `LIBXL_NIC_TYPE_VIF` and attaches a PV vif only to `guest_domid`, leaving the stubdomain vif untouched.

### What the attacker controls and what goes wrong
The HVM guest kernel controls whether to unplug the emulated PCI NIC (QEMU/stubdomain) and whether to route its packets over the emulated NIC rather than the PV `xen-netfront` interface. Because `libxl_nic.c` never checks `libxl_get_stubdom_id()` on remove, destroy, or hot-add, removing the NIC from `guest_domid` leaves the stubdomain's mirrored vif active on the old NetVM.

Quoted code from `r44/tools/libs/light/libxl_nic.c`:
```c
/* lines 95-103: boot-time HVM gets VIF_IOEMU, hotplug gets VIF only */
    switch (libxl__domain_type(gc, domid)) {
    case LIBXL_DOMAIN_TYPE_HVM:
        if (!nic->nictype) {
            if (hotplug)
                nic->nictype = LIBXL_NIC_TYPE_VIF;
            else
                nic->nictype = LIBXL_NIC_TYPE_VIF_IOEMU;
        }
        break;
```
```c
/* lines 271-276: no stubdomain check on add */
static void libxl__device_nic_add(libxl__egc *egc, uint32_t domid,
                                  libxl_device_nic *nic,
                                  libxl__ao_device *aodev)
{
    libxl__device_add_async(egc, domid, &libxl__nic_devtype, nic, aodev);
}
```
```c
/* lines 549-551: uses generic remove macro with no stubdomain teardown */
LIBXL_DEFINE_DEVICE_ADD(nic)
LIBXL_DEFINE_DEVICES_ADD(nic)
LIBXL_DEFINE_DEVICE_REMOVE(nic)
```
Compare with `r44/tools/libs/light/libxl_dm.c:1842-1859`:
```c
static void libxl__dm_vifs_from_hvm_guest_config(libxl__gc *gc,
                                    libxl_domain_config * const guest_config,
                                    libxl_domain_config *dm_config)
{
    int i, nr = guest_config->num_nics;

    GCNEW_ARRAY(dm_config->nics, nr);

    for (i=0; i<nr; i++) {
        dm_config->nics[i] = guest_config->nics[i];
        dm_config->nics[i].nictype = LIBXL_NIC_TYPE_VIF;
        if (dm_config->nics[i].ifname)
            dm_config->nics[i].ifname = GCSPRINTF("%s" TAP_DEVICE_SUFFIX,
                                                  dm_config->nics[i].ifname);
    }

    dm_config->num_nics = nr;
}
```
And `r44/tools/libs/light/libxl_internal.h:3838-3842` / `3745-3770`: `LIBXL_DEFINE_DEVICE_REMOVE(nic)` expands `libxl_device_nic_remove` and `libxl_device_nic_destroy` directly to `libxl__initiate_device_generic_remove(egc, aodev)` using only `domid`, never querying `libxl_get_stubdom_id()`.

### Preconditions under Qubes defaults
- **Domain type**: HVM qube (`virt_mode == 'hvm'`) booted with a non-empty `netvm` (e.g., `sys-firewall`). PVH qubes (Qubes default for standard AppVMs) have no device-model stubdomain and are not affected.
- **Config**: Default Qubes HVM stubdomain configuration (`linux-stubdom = True` in `qubes-core-admin/templates/libvirt/xen.xml:196`, or legacy MiniOS stubdom `type="stubdom"`).
- **XSM**: Off by default (dummy policy); not involved since dom0 toolstack performs the detach.
- **Trigger**: Dom0 detaches or changes the running HVM qube's `netvm` (`qvm-prefs <hvm> netvm ''` or `qvm-prefs <hvm> netvm <other-netvm>`), while the HVM guest has not unplugged its emulated NIC (naturally true for Windows without QWT or any non-PV-net OS, and arbitrarily controllable by a compromised Linux HVM kernel).
- **What could not be established from source alone**: Whether any out-of-tree runtime hook in `qubes-core-admin` or `qubes-vmm-xen-stubdom-linux` deployed on a specific Qubes 4.4 package blocks `netvm` changes for HVM qubes (in the audited `qubes-core-admin` repo on `aws`, `NetVMMixin.detach_network()` at `qubes/vm/mix/net.py:455-487` contains no stubdomain check).

### Decisive observation for a lab test
1. Boot an HVM qube with a stubdomain (`linux-stubdom=True`) and an initial `netvm` (e.g. `sys-firewall`) while keeping the emulated NIC plugged (e.g. Linux HVM with `xen_emul_unplug=never` or an HVM without PV net drivers).
2. Confirm both `/local/domain/<guest_domid>/device/vif/0` and `/local/domain/<stubdom_domid>/device/vif/0` exist in XenStore with `backend` pointing to `<netvm_domid>` and `state=4`, and verify traffic flows to the initial NetVM.
3. Run `qvm-prefs <hvm> netvm ''` in dom0 (succeeds without error).
4. Observe in dom0 XenStore that `/local/domain/<guest_domid>/device/vif/0` is removed while `/local/domain/<stubdom_domid>/device/vif/0` remains present in `state=4` with `backend` still pointing to the old NetVM, and verify packets sent by the HVM guest over its emulated NIC still arrive on the old NetVM's vif interface.

### Duplicate search
- **Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`)**:
  - `git log -n 5 -L 271,276:tools/libs/light/libxl_nic.c`: last modified by `cac1f06061` ("libxl: change nic to use generec add function") and `d2412fd63b`. Still identical to `r44`, unfixed upstream.
  - `git log -n 5 -L 548,558:tools/libs/light/libxl_nic.c`: last modified by `e43780f15f`, `5b6b15aceb`, `43a858403e`, `da80c8788f`. Still uses `LIBXL_DEFINE_DEVICE_REMOVE(nic)` with no stubdomain handling, unfixed upstream.
- **`xsa-history.tsv`**: Only `XSA-403` (`54d8f27d0477`, `trusted` frontend flag) touched `tools/libs/light/libxl_nic.c`. No XSA covers stubdomain NIC hot-remove/hot-add.
- **Tracker (`/srv/qubes-lab/tracker`)**: **DUPLICATE of existing tracked issue `QubesOS/qubes-issues#6829`** (and duplicates `#10459`, `#10574`), previously investigated and patched in lanes `IF10-gemrev` and `RESUBMIT-V3-core-admin-1029` (tracker proof `proof-for-publish/QubesOS__qubes-vmm-xen__stubdom-nic-hotplug/` and `ops/memory/notes/facts/2026-12.md:261`). Remains unfixed in both `r44` and `r43` source trees.

### Comparison with `r43`
`diff -u /srv/lanes/xenwave/trees/r43/tools/libs/light/libxl_nic.c /srv/lanes/xenwave/trees/r44/tools/libs/light/libxl_nic.c` is empty — `r43` (Xen 4.19.6 + `release4.3` queue) has the exact same byte-identical `libxl_nic.c` and the exact same defect.

### Variants
Ran `xenidx.py similar r44:tools/libs/light/libxl_nic.c:libxl__device_nic_add -k 15`, `xenidx.py similar r44:tools/libs/light/libxl_nic.c:libxl_device_nic_remove -k 10`, and `xenidx.py query --tree r44 "remove or add device on HVM guest without updating stubdomain device model vif" -k 15`, plus `grep -rn libxl_get_stubdom_id` across `r44/tools/libs/light/`:
- `tools/libs/light/libxl_pci.c` (`libxl__device_pci_add` lines 1627-1690, `libxl__device_pci_remove_common` lines 2177-2193, `device_pci_add_stubdom_done` lines 1701-1753): **Handles stubdomains properly** — checks `libxl_get_stubdom_id()` on both hot-add and hot-remove and chains stubdomain device attach/detach before/after the guest device.
- `tools/libs/light/libxl_disk.c` (`libxl_device_disk_add`/`remove`/`destroy`/`safe_remove` lines 1899-1902): **Similar macro pattern** — uses generic `LIBXL_DEFINE_DEVICE_ADD(disk)` / `LIBXL_DEFINE_DEVICE_REMOVE(disk)` while `libxl_dm.c:2104-2105, 2223` mirrors boot-time disks onto the stubdomain; only CDROM insert/eject (`libxl_disk.c:96, 1003, 1101, 1226, 1397, 1432`) checks `libxl_get_stubdom_id()`. Under Qubes OS, runtime block attach/detach uses PV `xvd*` devices (not emulated boot disks), whereas `netvm` detach/switch routinely runs on HVM qubes with boot-time emulated NICs.
- `tools/libs/light/libxl_console.c:138`: checks `libxl_get_stubdom_id()` when looking up stubdomain consoles.
- `tools/libs/light/libxl_device.c` (`libxl__device_add_async` lines 1947-2060, `libxl__device_add` lines 2062-2110, `add_device`/`remove_device` lines 1655-1760): generic single-domain device helpers that rely on device-specific code to mirror onto stubdomains when applicable.

### Optional features, modes, and parameters
- **Domain virtualization mode (`virt_mode == 'hvm'`)**: Qubes default for standard AppVMs is `pvh` (`qubes-core-admin`), while StandaloneVMs / Windows VMs / PCI-passthrough VMs (and any VM configured with `qvm-prefs <vm> virt_mode hvm`) use `hvm`. Controlled by dom0; guest cannot change `virt_mode`.
- **Device-model stubdomain (`device_model_stubdomain = true`, `linux-stubdom = True`)**: Qubes default for all HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:196-200`, `vm.features.check_with_template('linux-stubdom', True)`). Controlled by dom0; guest cannot disable stubdomain.
- **Boot-time `netvm` non-empty**: Qubes default is `default_netvm` (typically `sys-firewall`) unless overridden at creation (`templates/libvirt/xen.xml:173`). Controlled by dom0; guest cannot change it.
- **Emulated NIC unplug (`xen_emul_unplug` / Xen platform PCI I/O port `0x10`)**: Controlled entirely by the **HVM guest kernel**. Standard Linux HVM kernels unplug emulated NICs at boot when `xen-netfront` loads, whereas Windows without QWT does not, and any compromised HVM guest kernel can omit the unplug port write at will.

### Ratings
- `defect: high` — `libxl_dm.c:1842-1859, 2546` mirrors every HVM guest NIC onto the stubdomain at creation, yet `libxl_nic.c:271-276, 551` performs zero stubdomain NIC teardown or hotplug mirroring (unlike `libxl_pci.c`), leaving a live network path active after `libxl_device_nic_remove` succeeds.
- `trigger under Qubes defaults: high` — Any HVM qube booted with a `netvm` under Qubes defaults (`linux-stubdom=True`) can trivially keep its emulated NIC active (default behavior on non-PV-net HVMs and trivially chosen by any compromised HVM kernel) and retain old-NetVM network access when dom0 detaches or changes `netvm`.

---

## Non-security dom0-only bugs noted (outside guest threat model)

Per the threat model ("dom0 and the toolstack are trusted: a bug only dom0 can trigger is not a security issue. Note it only when it's a clear bug"), these two clear dom0-only defects in `r44/tools/libs/light/libxl_nic.c` are recorded for completeness and are not filed as security leads:

1. **`libxl_mac_to_device_nic` (`tools/libs/light/libxl_nic.c:20-54`) — missing `GC_FREE` memory leak on every call**:
   - Line 23 calls `GC_INIT(ctx);`, but none of the three return paths (lines 30, 34, 53) call `GC_FREE;`.
   - Every call leaks `gc->alloc_ptrs` and every temporary buffer allocated on `gc` during `libxl__device_list()` and `libxl__nic_from_xenstore()` (paths, directory listing, XenStore read buffers).
   - In Qubes OS, `libvirt`'s long-lived `virtxend` daemon calls `libxl_mac_to_device_nic()` in `libxlDomainDetachNetDevice()` on every NIC detach (`qvm-prefs <vm> netvm ...`), leaking memory per detach. Still unfixed in newest upstream Xen (`119f9b8f47`). Not guest-triggerable because only dom0 initiates NIC detach and `/libxl/<domid>/device/vif` is dom0-only.
2. **`libxl__device_nic_set_devids` (`tools/libs/light/libxl_nic.c:514-543`) — signed/unsigned comparison bug makes `last_devid` tracking dead code**:
   - Line 519 declares `size_t last_devid = -1;` (`SIZE_MAX`).
   - Line 533 compares `if (d_config->nics[i].devid > last_devid)` where `devid` is signed `int` (`libxl_devid`) and `last_devid` is unsigned `size_t`. Under C usual arithmetic conversions, `devid` is converted to `size_t`: non-negative `devid` is `< SIZE_MAX`, `-1` equals `SIZE_MAX`, and `< -1` is `< SIZE_MAX`, so the condition is always false.
   - In the second loop (line 538), `++last_devid` wraps from `SIZE_MAX` to `0`, `1`, ..., colliding with any NIC that had an explicit `devid >= 0` in the same `d_config->nics` array. Still unfixed in newest upstream Xen (`119f9b8f47`). Dom0-only config input; Qubes VM configs specify a single auto-assigned NIC per VM.
