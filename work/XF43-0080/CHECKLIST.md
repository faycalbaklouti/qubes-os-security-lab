# Bug-Class Checklist — X43-0080 (`tools/libs/light/libxl_pci.c:1416-2769`, r43)

## `scope.tsv` Reachability Check
- `scope.tsv` marks `tools/libs/light/libxl_pci.c` as class `G` with note: *"libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies"*.
- Class `G` matches this chunk. However, the reachability note is imprecise for lines 1416-2769:
  - `/local/domain/<id>/target` and `/local/domain/<id>/image/device-model-domid` are under dom0-owned `roperm` (`libxl_create.c:881-893`), and `/local/domain/0/backend/pci/<id>/0/` is dom0-owned (`be_perms` dom0 RW / guest R, `libxl_pci.c:107-115`) rather than guest- or driver-domain-writable.
  - Real untrusted inputs in this chunk are: stubdomain QMP replies and timeouts (`pci_add_dm_done`, `device_pci_add_done`, `pci_remove_qmp_*`, `pci_remove_detached`); stubdomain/PV `xen-pcifront` state transitions governing `libxl__ev_devstate_wait` (`device_pci_add_stubdom_wait`) and `libxl__wait_for_backend` (`pci_remove_done`); stubdomain-writable `device-model/<id>/state` under legacy `QEMU_XEN_TRADITIONAL` (`qemu_pci_remove_xenstore`); and host IGD PCI config register `0xfc` (`libxl__grant_igd_opregion_permission`) if previously modified under `permissive=1`.

## Bug-Class Pass (`a`–`l`)

### a. Sizes, counts, and indices from a guest
- Checked `pci_add_dm_done:1453-1479` and `pci_remove_detached:2258-2285` (BAR `start`/`end`/`size` parsed from dom0 kernel sysfs `resource` using `unsigned long long` / `uint64_t`; XSA-476 fix present).
- Checked `pci_remove_qmp_query_cb:2170-2198` (`libxl__json_array_get` bounds-checks `i`/`j` against `array->count`).
- Checked `device_pci_add_stubdom_done:1825-1832`, `libxl__device_pci_remove_common:2419-2423`, and `device_pci_remove_common_next:2442-2445` (`func` shifts and `7..0` loops use dom0-configured BDF/sysfs `pfunc_mask`).
- Checked `libxl__device_pci_get_num:2559-2563` and `libxl__device_pci_from_xs_be:2514-2548` (dom0-owned backend xenstore).
- Checked `libxl__grant_igd_opregion_permission:2685-2700`: `fread()` returns unsigned `size_t` checked with `ret < 0` (dead check), and `igd_host_opregion` is passed unvalidated to `xc_domain_iomem_permission()`.
- Leads produced: `X43-0080-05`.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array accesses in lines 1416-2769 (`d_config->pcidevs[i]` at 1909 and 2723, `pcis + i` at 2594, `vga_ioport_start[i]`/`vga_ioport_size[i]` at 2642/2652, JSON array iteration at 2170/2182).
- This is dom0 userspace (`libxl`), not hypervisor code, and none index an array with a guest-supplied index.
- Leads produced: none.

### c. Guest memory double fetch / `copy_from_guest` / `copy_to_guest` / xenstore TOCTOU
- Userspace `libxl` does not use hypervisor guest-copy macros; checked all xenstore reads and QMP parses.
- Checked `qemu_pci_remove_xenstore:1937-1958`: reads stubdom-writable `device-model/<domid>/state` a second time after `check_qemu_running` without checking for `NULL`, then calls `strlen(state)` at 1958.
- Checked `pci_remove_qmp_query_cb:2170-2198`: parses stubdom QMP JSON reply using type-checked `libxl__json_array_get` and `libxl__json_map_get`; non-array reply exits loop with `rc = 0`, which only accelerates teardown.
- Checked `libxl__device_pci_from_xs_be:2514-2548`: reads dom0-owned `backend/pci/<domid>/0` (dom0-only missing NULL checks on `dev-%d` and `strtok_r` value tokens).
- Leads produced: `X43-0080-02`.

### d. Locking, races with teardown, and use-after-free
- Checked async callback/timer/QMP/xswait lifetimes in `pci_add_dm_done:1438,1557-1558`, `device_pci_add_stubdom_wait:1777`, `pci_remove_qmp_query_cb:2161`, `pci_remove_detached:2241-2243`, and `device_pci_remove_common_next:2459-2462`: active QMP handles and timers are deregistered before completion or stubdom cascade.
- Checked `libxl__device_pci_remove_common:2396-2409`: dom0-only early `goto out` on `name2bdf()` failure before `libxl__xswait_init`/`libxl__ev_qmp_init` causes `device_pci_remove_common_next:2459-2460` to dispose uninitialized structs.
- Checked domain teardown interaction between `libxl__device_pci_destroy_all:2577-2599`, `pci_add_dm_done:1552`, and `libxl__domain_destroy` (`libxl_domain.c:1142-1157,1245`): `libxl__device_pci_destroy_all(domid)` returns immediately for every stubdom-backed HVM domain without calling `xc_deassign_device(domid)` before `xc_domain_destroy(domid)`.
- Leads produced: `X43-0080-04`.

### e. Reference counts and resource leaks on error paths
- Checked `FILE *` and `fd` handling across `pci_add_dm_done:1444-1510`, `libxl__device_pci_reset:1569-1588`, `libxl__is_insecure_pv_passthrough_enabled:1601-1620`, `pci_remove_detached:2252-2317`, and `libxl__grant_igd_opregion_permission:2673-2709`.
- Noted dom0-only FD leak in `libxl__is_insecure_pv_passthrough_enabled:1601-1607` (`fopen("/proc/cmdline", "r")` executes before cached `if (is_enabled != -1) return is_enabled;`) and dom0-only `pci_s->name` leak in `pci_remove_detached:2341`.
- Checked hardware/hypervisor permission grants (`xc_domain_io*_permission`, `xc_physdev_map_pirq`, `xc_domain_irq_permission`, `xen-pciback` attachment): hotplug attach failure after stubdom attach leaks all of those grants to `stubdomid` in `device_pci_add_done:1850-1878`.
- Leads produced: `X43-0080-01`.

### f. Error paths that leave state half-updated
- Checked `device_pci_add_done:1850-1878`: on failure after `do_pci_add(egc, stubdomid, pas)`, clears `/libxl/pci/<bdf>/domid` and fails the attach without detaching from `stubdomid` or revoking stubdom IOMEM/IOPORT/IRQ/pciback grants.
- Checked `pci_remove_stubdom_done:2357-2363` and `pci_remove_done:2365-2376`: discard `stubdom_aodev->rc` and `libxl__device_pci_remove_xenstore()` rc respectively, leaving `xen-pciback` exporting the device to a refusing PV/stubdom while returning `rc = 0` and clearing `/libxl/pci/<bdf>/domid`.
- Checked `pci_remove_detached:2245,2328-2352`: resets `rc = 0` at 2352 even if `xc_deassign_device` fails, and on `force=true` ignores `!attached` from `do_pci_remove:2024`.
- Checked `pci_add_dm_done:1483-1533`: `goto out_no_irq` skips `permissive`/`allow_interrupt_control` writes (fails closed).
- Checked `libxl__grant_legacy_vga_permissions:2612-2659` and `libxl__grant_igd_opregion_permission:2691-2705`: missing `stubdom_domid != 0` guard targets dom0 when no stubdom is configured.
- Leads produced: `X43-0080-01`, `X43-0080-03`, `X43-0080-05`.

### g. Hypercall continuations, preemption, and unbounded loops
- Userspace `libxl` has no hypercall continuations; checked polling/retry loops and timeouts.
- Checked `device_pci_add_stubdom_wait:1777-1780` (bounded by `LIBXL_DEVICE_MODEL_START_TIMEOUT * 1000`).
- Checked `pci_remove_qmp_device_del:2089-2091` and `pci_remove_qmp_query_cb:2192-2193` (1 s retry timer bounded by `LIBXL_QMP_CMD_TIMEOUT * 1000`).
- Checked `libxl__device_pci_remove_xenstore` called at `pci_remove_done:2373` (`libxl__wait_for_backend` bounded to 10 s, though its timeout error is dropped at 2373).
- Leads produced: `X43-0080-03`.

### h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- No `assert()`, `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` calls exist in lines 1416-2769.
- Checked dereference crashes reachable by untrusted input: `strlen(state)` on `NULL` at `qemu_pci_remove_xenstore:1958`.
- Leads produced: `X43-0080-02`.

### i. Uninitialised data copied to a guest
- No structs are copied to guest memory in lines 1416-2769.
- Checked uninitialised local variables passed to hypercalls: `igd_host_opregion` in `libxl__grant_igd_opregion_permission:2668,2685-2700` can remain uninitialised on short `fread()` because `if (ret < 0)` is dead code.
- Leads produced: `X43-0080-05`.

### j. 32-bit compat translation; PV vs HVM vs PVH paths; other vCPUs
- No 32-bit compat layer in `libxl_pci.c`.
- Checked PV vs HVM vs stubdom-backed HVM divergence across `pci_add_dm_done:1431,1436,1520,1534,1552`, `libxl__device_pci_add:1707,1722-1727,1747-1752`, `do_pci_remove:2029-2049`, `pci_remove_detached:2321-2350`, `pci_remove_done:2373`, and `libxl__device_pci_destroy_all:2584`.
- The stubdom-vs-non-stubdom divergence at `pci_add_dm_done:1552` causes `libxl__device_pci_destroy_all:2584` to skip `xc_deassign_device()` for stubdom-backed HVMs; PV stubdom error handling diverges silently in `pci_remove_done:2373` and `device_pci_add_done:1850-1878`.
- Leads produced: `X43-0080-01`, `X43-0080-03`, `X43-0080-04`.

### k. XSM checks
- `libxl` runs in dom0 (`dom0` is privileged; hypervisor XSM/dummy checks apply to dom0 hypercalls).
- Checked whether `libxl` over-grants Xen permissions to a guest or stubdom: `device_pci_add_done` fails to revoke stubdom IOMEM/IOPORT/IRQ grants on hotplug failure, and `libxl__grant_igd_opregion_permission` grants 3 host MMIO pages from unvalidated PCI config `0xfc`.
- Leads produced: `X43-0080-01`, `X43-0080-05`.

### l. Chunk XSA history (`XSA-57`, `XSA-61`, `XSA-302`, `XSA-476`)
- `XSA-57` (`28d386fc4341`): xenstore frontend permission tightening; PCI backend at `libxl_pci.c:107-115` remains dom0-owned, while stubdom-writable `device-model/<domid>/state` is read without NULL check in `qemu_pci_remove_xenstore:1938,1958`.
- `XSA-61` (`826eb17271d3`): `xc_test_assign_device()` at `libxl__device_pci_add:1708` checks IOMMU/prior assignment on HVM, but error-path cleanup in `device_pci_add_done:1850-1878` both omits stubdom rollback on later hotplug failure and unconditionally deletes `/libxl/pci/<bdf>/domid` even on early `xc_test_assign_device` failure.
- `XSA-302` (`319f9a0ba94c`): `DOMID_IO` PCI quarantine; `libxl__device_pci_destroy_all:2584` skips `xc_deassign_device()` for stubdom-backed HVMs, and `device_pci_add_done:1850-1878` leaves a device attached to `stubdomid` while still quarantined in `DOMID_IO` in Xen.
- `XSA-476` (`421432b82218`): 64-bit BAR address types in `pci_remove_detached:2229,2259`; fix is complete in r43 (`uint64_t` / `SCNx64` in `pci_remove_detached`, `unsigned long long` / `%llx` in `pci_add_dm_done`).
- Leads produced: `X43-0080-01`, `X43-0080-02`, `X43-0080-04`.
