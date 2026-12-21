# Findings — Chunk X44-0238

No leads.

## Why the Bug-Class Pass Found No Security Leads

Every function in `tools/libs/light/libxl_linux.c` (9 functions, lines 1-371) and `tools/libs/light/libxl_mem.c` (15 functions, lines 1-659) was reviewed in source order and across all twelve bug classes (a-l) against the Qubes OS threat model (untrusted HVM/PVH qube, compromised stub domain, or PCI driver domain targeting dom0/Xen/other domains):

1. **No guest-, stubdom-, or driver-domain-writable XenStore or QMP inputs are read by either file.**
   - In `libxl_linux.c`, five functions (`libxl__try_phy_backend`, `libxl__devid_to_localdev`, `libxl__pci_numdevs`, `libxl__pci_topology_init`, `libxl__local_dm_preexec_restrict`) do not read XenStore at all. The four hotplug functions (`get_hotplug_env`, `libxl__hotplug_nic`, `libxl__hotplug_disk`, `libxl__get_hotplug_script_info`) are only called from `device_hotplug` (`tools/libs/light/libxl_device.c:1292`) after checking `aodev->dev->backend_domid == local domid` (`libxl_device.c:1265`). Therefore, in dom0 they only run for dom0-backed devices (`backend_domid == 0`) and only read dom0-owned `be_path/{script,type,gatewaydev}` (`backend_perms` at `libxl_device.c:193-196`: owner `backend_domid`, frontend `XS_PERM_READ` only) and dom0-owned `/local/domain/<domid>/image/device-model-domid` (`roperm` at `libxl_create.c:859-871`). Even inside Qubes driver domains (`sys-net`, `sys-firewall`, `sys-usb`) running `xl devd` (`xendriverdomain.service`), frontend AppVMs have read-only permission on `be_path` and cannot write `script`, `type`, `gatewaydev`, or `image/device-model-domid`.
   - In `libxl_mem.c`, all XenStore reads target `/local/domain/<domid>/memory/{target,static-max,videoram}` or `/local/domain/0/memory/{target,static-max}`. `libxl_create.c:889-891` creates `/local/domain/<domid>/memory` with `roperm` (owner dom0, `<domid>` `XS_PERM_READ` only), and Qubes `qubes-core-admin/qubes/vm/qubesvm.py:3302-3306` grants guest write access only to `memory/meminfo` and `memory/swapinfo`, neither of which `libxl_mem.c` reads (also confirmed in live Qubes XenStore dump `EXP-U29/raw-u29/xs-dump-2.txt`). Stubdomains receive only their target guest's permissions via `xs_set_target` (`libxl_dm.c:2205`).
2. **Hypervisor-reported memory counts are bounded and safe.**
   - `libxl_get_free_memory` / `libxl_get_free_memory_0x040700` and `libxl_wait_for_free_memory` read `info.free_pages` and `info.scrub_pages` via `libxl_get_physinfo`; `uint64_t` KiB arithmetic (`* 4`) cannot overflow on physical host RAM, and `libxl_wait_for_free_memory` is strictly bounded by `while (wait_secs > 0)`.
   - `libxl_wait_for_memory_target` does not decrement `wait_secs` while `current_memkb < prev_memkb` (explicitly documented behavior in `tools/include/libxl.h:2048-2058`). If invoked on an untrusted guest `domid`, a guest could stall the call by freeing 1 page per poll interval, but under Qubes OS defaults `autoballoon=0` is set in `/etc/xen/xl.conf` (`qubes-core-admin/rpm_spec/core-dom0.spec.in:147`), Qubes manages VM memory via `qmemman` (`qubes/qmemman/systemstate.py`), and `xl`'s only caller (`tools/xl/xl_vmcontrol.c:393`) passes `domid = 0` (dom0).
3. **`libxl__local_dm_preexec_restrict` is unreachable under Qubes defaults.**
   - Qubes HVM qubes use Linux (or legacy) stubdomains (`qubes-core-admin/templates/libvirt/xen.xml:195-199`) rather than local dom0 QEMU (`device_model_launch`), and `b_info->dm_restrict` defaults to `false` (`libxl_create.c:292`).

## Corrections to `scope.tsv` Reachability Notes and Class

`scope.tsv` classifies both `tools/libs/light/libxl_linux.c` and `tools/libs/light/libxl_mem.c` as class `G` with the generic note:
> `libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies`

This note is inaccurate for both files:
- **`tools/libs/light/libxl_linux.c` (actual class: `D0`):** Reads no QMP replies, no stubdom-writable nodes, no guest-writable nodes, and (in dom0) no driver-domain backend nodes (`device_hotplug` at `libxl_device.c:1265` gates `libxl__get_hotplug_script_info` on `backend_domid == local domid`). Every XenStore read in the file is on a local-backend-owned `be_path` or dom0-owned `roperm` node.
- **`tools/libs/light/libxl_mem.c` (actual class: `D0`):** Reads no QMP replies, no stubdom-writable nodes, no driver-domain backend nodes, and no guest-writable XenStore nodes (`memory/{target,static-max,videoram}` are dom0-owned `roperm`; guest-writable `memory/{meminfo,swapinfo}` are never read). The only indirect guest effect is hypervisor-enforced balloon page counts in `libxl_get_free_memory*` / `libxl_wait_for_free_memory` / `libxl_wait_for_memory_target`, all dom0-initiated and safe or unused under Qubes defaults.

## Comparison with `r43` and Upstream

- `tools/libs/light/libxl_linux.c`: byte-identical between `r43` and `r44`.
- `tools/libs/light/libxl_mem.c`: differs by one line at line 309 (`if (domid && d_config.c_info.type != LIBXL_DOMAIN_TYPE_PV)` in `r44` vs `if (d_config.c_info.type != LIBXL_DOMAIN_TYPE_PV)` in `r43`, from upstream commit `489a7c50c0` "libxl: except Dom0 from setting PoD target"). Neither version introduces an attacker-reachable defect.

## Clear Dom0-Only Bugs Noted (Outside Threat Model — Not Security Leads)

Per the threat model ("dom0 and the toolstack are trusted: a bug only dom0 can trigger is not a security issue. Note it only when it's a clear bug"):

1. **`tools/libs/light/libxl_mem.c:121-124` + `363-408` (`libxl__fill_dom0_memory_info` / `libxl__get_memory_target`) — uninitialized stack read on concurrent dom0 boot initialization:**
   In `libxl__get_memory_target`, stack locals `target_memkb` and `max_memkb` (line 363) are uninitialized. When `domid == 0` and either `/local/domain/0/memory/target` or `static-max` is missing at lines 365-368, it calls `libxl__fill_dom0_memory_info(gc, &target_memkb, &max_memkb)`. If a concurrent dom0 caller populates both keys before `libxl__fill_dom0_memory_info` begins its transaction, lines 121-124 (`if (target && staticmax) { rc = 0; goto out; }`) return `0` without assigning `*target_memkb` or `*max_memkb`, causing `libxl__get_memory_target` (lines 403-409) to return `0` with uninitialized stack values. In addition, `libxl__fill_dom0_memory_info:169` passes `abort = 0` to `xs_transaction_end` even on error paths (retrying on `EAGAIN` instead of aborting) and makes an unused `libxl_get_physinfo` call (line 153). Only reachable for `domid == 0` by dom0 callers; no untrusted domain can trigger it.
2. **`tools/libs/light/libxl_mem.c:342-345` (`libxl_set_memory_target`) — silent non-`EAGAIN` transaction commit failure and mid-transaction hypercalls:**
   If `xs_transaction_end(ctx->xsh, t, 0)` fails with `errno != EAGAIN`, `rc` remains `0` (line 340), silently reporting success despite an uncommitted XenStore update. Also, `xc_domain_setmaxmem` (line 297) and `xc_domain_set_pod_target` (line 310) execute before transaction commit, leaving hypervisor limits updated if a later step fails or aborts. Dom0-only.
3. **`tools/libs/light/libxl_mem.c:31,46-62` (`libxl_domain_setmaxmem`) — positive error return `rc = 1`:**
   Initializes `rc = 1` and jumps to `out` on `memory/target` read/parse errors or `max_memkb < memorykb` without setting a negative `libxl` `ERROR_*` code. Dom0-only.
