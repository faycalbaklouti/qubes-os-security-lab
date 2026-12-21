# Findings — X44-0224 (`tools/libs/light/libxl_dom.c:1-1465`, tree `r44`)

No leads.

## Why the Bug-Class Pass Found Nothing

Every function in `tools/libs/light/libxl_dom.c:1-1465` (all 24 functions) runs in the trusted dom0 toolstack (`libvirtd`/`xl` via `libxl`) and consumes only trusted dom0 configuration (`libxl_domain_config`, `libxl__domain_build_state`, dom0 firmware/kernel files, root-owned `/var/lib/xen/userdata-*` files), trusted Xen hypervisor queries (`xc_domain_getinfo_single`, `libxl_cpupool_info`, `libxl__get_numa_candidate`), and four dom0-only-writable XenStore nodes:

1. `/libxl/<domid>/type` (`libxl__domain_type:47`) — `/libxl/<domid>` has `noperm` (`id=0, XS_PERM_NONE` in `libxl_create.c:856,877`). Driver domains only get write permission to `/local/domain/<domid>/libxl` (`libxl_create.c:963`), not `/libxl/<domid>`.
2. `/tool/xenstored/domid` (`libxl__build_pre:363`) and `/tool/xenconsoled/domid` (`libxl__build_pre:367`) — dom0-owned `/tool/*` nodes (`tools/xenstored/core.c:2346`, `tools/ocaml/xenstored/xenstored.ml:459`).
3. `/local/domain/<domid>/vm` (`libxl__build_post:486`) — `/local/domain/<domid>` has `roperm` (`id=0, XS_PERM_NONE; id=domid, XS_PERM_READ` in `libxl_create.c:859-862,871`), and stub domains receive only target-domain permissions via `xs_set_target(dm_domid, guest_domid)` (`libxl_dm.c:2205`) after `libxl__build_post` has already completed.

The only foreign memory mapping in the chunk (`hvm_build_set_params:750-764`, mapping `HVM_INFO_PFN`) executes strictly during initial creation of a brand-new paused HVM domain (`libxl_create.c:1505`, `restore_fd < 0 && !dcs->soft_reset`) after dom0 initializes the page (`xg_dom_x86.c:600-609`) and before either the guest or its stub domain runs. Under Qubes OS defaults, PVH AppVMs, HVM qubes, and PV64 stub domains all boot from dom0-provided kernels/firmware (`pygrub` is not used). Consequently, no attacker in the threat model (HVM/PVH guest, PV64 stub domain, or driver domain such as `sys-net`/`sys-usb`) supplies untrusted input to or can trigger memory corruption, information disclosure, privilege escalation, or host crash/hang in any of the 24 functions.

## Assessment of `scope.tsv` Reachability Note

`scope.tsv` lists `tools/libs/light/libxl_dom.c` as class `G` with the note: *"libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies."*

That note is inaccurate for `libxl_dom.c` (both lines 1-1465 in X44-0224 and lines 1466-1535 at the tail of the file): `libxl_dom.c` contains no QMP handling, no XenStore watches, and no reads of guest-, stubdom-, or driver-domain-writable XenStore nodes. It was included in class `G` by the generic `tools-selection.tsv` rule matching `xs_read` calls, but all XenStore paths it reads are dom0-only writable. Under Qubes OS defaults, `tools/libs/light/libxl_dom.c` is effectively class `D0`.

## Non-Security Dom0-Only Bugs Observed (Not Security Leads)

Per the review guidelines ("dom0 and the toolstack are trusted: a bug only dom0 can trigger is not a security issue. Note it only when it's a clear bug"), the following clear non-security bugs in dom0-only code were observed and are recorded here for completeness (none are guest-triggerable or cross any security boundary):

- `numa_cmpf` (`libxl_dom.c:130`): `return c2->free_memkb - c1->free_memkb;` subtracts two `uint64_t` values and returns `int`, truncating/wrapping the comparison sign if two host NUMA candidates differ by more than 2 TiB of free memory.
- `numa_place_domain` (`libxl_dom.c:178-189,202`): computes the hard-affinity intersection into `cpumap`, checks that it is non-empty, but never sets `map = &cpumap`, so `libxl__get_numa_candidate()` at line 202 ignores `vcpu_hard_affinity[0]` and uses the full `cpupool_info.cpumap`.
- `hvm_build_set_xs_values` (`libxl_dom.c:795`) and `libxl__build_hvm` (`libxl_dom.c:1124,1179`): read `info->u.hvm.num_smbios`, `info->u.hvm.mmio_hole_memkb`, and `info->u.hvm.rdm_mem_boundary_memkb` without checking `info->type == LIBXL_DOMAIN_TYPE_HVM` even though `libxl__build_hvm()` is called for `LIBXL_DOMAIN_TYPE_PVH` (`libxl_create.c:606`). Because `sizeof(info->u.pvh)` is 32 bytes and all three `u.hvm` fields sit beyond offset 32 in the zero-initialized union tail, they read as zero for normally initialized PVH structs.
- `libxl__userdata_store` (`libxl_dom.c:1337`): when `datalen == 0`, returns positive `errno` from `userdata_delete()` instead of a negative `ERROR_*` libxl error code.
- `libxl__userdata_retrieve` (`libxl_dom.c:1428`): on an empty userdata file, `if (data_r) assert(!*data_r);` asserts against caller's `*data_r` (which may be uninitialized before line 1433 assigns it) instead of the local `data`.
- `libxl__build_post` (`libxl_dom.c:466`, referencing `libxl_internal.h:4706` outside this chunk): `libxl__get_targetmem_fudge()` applies the XSA-153 `LIBXL_MAXMEM_CONSTANT` PoD fudge only when `info->type == LIBXL_DOMAIN_TYPE_HVM`, omitting `LIBXL_DOMAIN_TYPE_PVH` even though `libxl_create.c:1257` and `libxl_mem.c:309` enable PoD for PVH (`type != LIBXL_DOMAIN_TYPE_PV`). This affects only a PVH guest's own initial balloon target margin.
