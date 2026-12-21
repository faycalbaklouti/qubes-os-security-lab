# Bug-Class Checklist — X44-0171 (`xen/drivers/pci/pci.c:1-204`, tree `r44`)

Scope note cross-check against `scope.tsv` (`xen/drivers/pci/pci.c`, class `G`):
`scope.tsv` carries the generic G08 note ("PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device"). In `xen/drivers/pci/pci.c`, none of the functions implement IOMMU mappings/fault handling, EOI, MSI-X table writes, or interrupt handlers. Class `G` still holds because two functions can be invoked on stub-domain (`sys-net-dm` / `sys-usb-dm`, `XSM_DM_PRIV`) pirq/MSI paths: `pci_find_cap_offset()` (via `pdev_type()` <- `set_msi_source_id()` <- `msi_msg_to_remap_entry()` <- `PHYSDEVOP_map_pirq` / `XEN_DOMCTL_bind_pt_irq` on Intel VT-d for legacy PCI devices behind an upstream bridge) and `pci_intx()` (via `__pci_disable_msi()` when `IRQ_GUEST` is clear during `PHYSDEVOP_unmap_pirq` or `PHYSDEVOP_map_pirq` error/switch paths). The remaining six functions (`pci_find_next_cap_ttl`, `pci_find_next_cap`, `pci_find_ext_capability`, `pci_find_next_ext_capability`, `parse_pci`, `parse_pci_seg`) have no untrusted caller under Qubes defaults (unused, PVH-dom0-only vPCI, dom0/boot-only, gated behind non-default `ats=1`, or `__init` unmapped post-boot).

## a. Sizes, counts, and indices from a guest
- Checked all 8 functions in `xen/drivers/pci/pci.c:11-204` and all their caller chains in `r44`.
- No guest-controlled size, count, offset, or index reaches any function in this file:
  - `pci_find_cap_offset` (`pci.c:11-40`): `max_cap = 48` bounds `while ( max_cap-- )` to at most 48 iterations; `u8 pos` starts at `PCI_CAPABILITY_LIST` (`0x34`), stops on `pos < 0x40`, masks `pos &= ~3` (`0x40..0xfc`), reads `pos + PCI_CAP_LIST_ID` (`0x40..0xfc`), stops on `id == 0xff`, and advances `pos += PCI_CAP_LIST_NEXT` (`0x41..0xfd`), avoiding `u8` overflow or out-of-range offsets.
  - `pci_find_next_cap_ttl` (`pci.c:42-73`): `pos` is masked with `pos & ~3` after `pos < 0x40` (`0x40..0xfc`), `+ PCI_CAP_LIST_NEXT` stays in `0x41..0xfd`, and `for ( i = 0; i < n; i++ )` iterates strictly over caller-supplied compile-time arrays (`supported_caps` in `xen/drivers/vpci/cap.c:171-174` or `&cap` in `pci.c:80`). Minor edge behavior noted: `while ( (*ttl)-- )` (`pci.c:46`) post-decrements `*ttl` from `0` to `UINT_MAX` when exiting on TTL exhaustion and returning `0`; its only caller in `r44` (`vpci_init_capability_list` at `xen/drivers/vpci/cap.c:183,207`) terminates immediately when `next == 0` without reusing `ttl`, and `vpci` is restricted to PVH dom0 on x86 (`xen/arch/x86/domain.c:775-794`).
  - `pci_find_next_cap` (`pci.c:75-81`): local `ttl = 48`, passes `&cap, 1`, masks return value with `& ~3`; zero callers in `r44`.
  - `pci_find_ext_capability` (`pci.c:92-96`) and `pci_find_next_ext_capability` (`pci.c:108-141`): `pos = max(start, PCI_CFG_SPACE_SIZE + 0U)` starts at `>= 0x100`; `ttl = 480` bounds `while ( ttl-- > 0 )`; `PCI_EXT_CAP_NEXT(header)` (`xen/include/xen/pci_regs.h:453-454`) masks to 4-byte-aligned values `<= 0xffc`, and `pos < PCI_CFG_SPACE_SIZE` exits the loop, keeping all 32-bit config reads inside `0x100..0xffc`. Minor edge behavior noted: `header == -1` is checked before the loop (`pci.c:128`) but not inside it, so a mid-chain `0xffffffff` causes `PCI_EXT_CAP_NEXT` to return `0xffc` and runs up to 480 bounded iterations before returning `0` (dom0/boot or non-default `ats=1` only).
  - `pci_intx` (`pci.c:143-152`): operates on fixed offset `PCI_COMMAND` (`0x04`) and fixed bit `PCI_COMMAND_INTX_DISABLE` (`0x400`).
  - `parse_pci` (`pci.c:154-161`) and `parse_pci_seg` (`pci.c:163-204`): `__init` boot-only string parsers; `parse_pci_seg` validates `seg`, `bus`, `dev`, `func` against `(u16)seg` (or `0` when `!seg_p`), `PCI_BUS` (`0..0xff`), `PCI_SLOT` (`0..0x1f`), and `PCI_FUNC` (`0..7`) at `pci.c:191-195`.
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all array indexing across `xen/drivers/pci/pci.c:1-204`.
- The only array subscript is `caps[i]` in `pci_find_next_cap_ttl` (`pci.c:65`), where `i` is a bounded loop counter (`0 <= i < n`), `caps` and `n` are compile-time constants (`n = 0, 1, or 2`), and the function is only called by PVH-dom0 vPCI (`vpci_init_capability_list`) and unused `pci_find_next_cap`.
- Leads: none.

## c. Guest memory double fetches, copy helpers, and guest handles
- Checked all 204 lines for `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, or guest pointer dereferences: none exist in `xen/drivers/pci/pci.c`.
- Hardware PCI configuration reads (`pci_conf_read8/16/32`) in `pci_find_cap_offset` (`pci.c:18,24,29`), `pci_find_next_cap_ttl` (`pci.c:50,54`), `pci_find_next_ext_capability` (`pci.c:122,138`), and `pci_intx` (`pci.c:145`) store each register read in a local variable before checking and reusing it.
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked every function and its caller lock contexts:
  - `pci_find_cap_offset` (`pci.c:11-40`), `pci_find_next_cap_ttl` (`pci.c:42-73`), and `pci_find_next_cap` (`pci.c:75-81`) take `pci_sbdf_t sbdf` by value and dereference no Xen objects; x86 legacy CF8/CFC config reads (`xen/arch/x86/x86_64/pci.c`) acquire `pci_config_lock`, and ECAM reads (`mmconfig_64.c`) are lockless MMIO reads. On the stubdom-reachable path (`set_msi_source_id` -> `pdev_type` -> `pci_find_cap_offset`), callers hold `d->pci_lock` or `pcidevs_lock()`.
  - `pci_find_ext_capability` (`pci.c:92-96`) and `pci_find_next_ext_capability` (`pci.c:108-141`) read `pdev->ext_cfg` and `pdev->sbdf` under caller-held `pcidevs_lock()` or `d->pci_lock` (and all callers are dom0/boot-only or gated behind `ats_enabled = false`).
  - `pci_intx` (`pci.c:143-152`) performs a read-modify-write (`pci_conf_read16` then `pci_conf_write16`) on `PCI_COMMAND`. On its stubdom-reachable paths (`__pci_disable_msi` from `PHYSDEVOP_unmap_pirq` and `PHYSDEVOP_map_pirq`), Xen holds `write_lock(&d->event_lock)` (`xen/arch/x86/physdev.c:158`, `xen/arch/x86/irq.c:3056`) plus `pcidevs_lock()` or `read_lock(&d->pci_lock)`, serializing against concurrent Xen MSI/PCI teardown and concurrent stubdom vCPUs. Legacy CF8/CFC accesses serialize via `pci_config_lock`. Any concurrent `PCI_COMMAND` write from dom0 `pciback` on behalf of the same guest/stubdom only races on `PCI_COMMAND` bits of that domain's own assigned device (which it already controls).
  - `parse_pci` (`pci.c:154-161`) and `parse_pci_seg` (`pci.c:163-204`) execute single-threaded during early boot (`__init`).
- Leads: none.

## e. Reference counts and allocations on error paths
- Checked all 204 lines for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, grant counts, and memory allocations: none exist in `xen/drivers/pci/pci.c`.
- Leads: none.

## f. Error paths leaving state half-updated
- Checked all 8 functions:
  - `pci_find_cap_offset`, `pci_find_next_cap`, `pci_find_ext_capability`, `pci_find_next_ext_capability` perform no state mutations.
  - `pci_find_next_cap_ttl` updates `*ttl` as it walks (exhaustion quirk noted under class a; caller `vpci_init_capability_list` ignores `ttl` on `0` return).
  - `pci_intx` has no error path.
  - `parse_pci_seg` (`pci.c:172,179`) writes `*def_seg` before later validation returns `NULL` (`pci.c:185,195`), while only writing `*seg_p`/`*bus_p`/`*dev_p`/`*func_p` after all checks pass (`pci.c:197-201`); its two `__init` callers (`parse_pci` at `pci.c:160` and `parse_rmrr_param` at `xen/drivers/passthrough/vtd/dmar.c:1235`) discard `def_seg` on `NULL`.
- Leads: none.

## g. Hypercall continuations, preemption, and unbounded work
- Checked all loops in `xen/drivers/pci/pci.c`:
  - `pci_find_cap_offset` (`pci.c:22`): hard upper bound of 48 iterations (`max_cap = 48`).
  - `pci_find_next_cap_ttl` (`pci.c:46`): bounded by caller `*ttl` (`48` in all callers).
  - `pci_find_next_ext_capability` (`pci.c:132`): hard upper bound of 480 iterations (`ttl = 480`).
  - `parse_pci_seg` (`pci.c:163-204`): linear single-pass over `__init` boot cmdline string.
- No hypercall continuations and no guest-controllable unbounded work.
- Leads: none.

## h. Debug-only `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()`
- Checked all 204 lines: zero calls to `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()`.
- Checked all three `ASSERT()` calls (all compiled out in Qubes release builds where `# CONFIG_DEBUG is not set`):
  - `pci_find_next_cap_ttl` (`pci.c:61`): `ASSERT(caps);` (reached only when `n != 0`; all callers pass non-NULL `caps`; PVH-dom0 vPCI / unused only).
  - `pci_find_next_ext_capability` (`pci.c:118`): `ASSERT(!start);` (reached only when `!pdev->ext_cfg`; only caller with `start != 0` is `pci_vtd_quirk` at `quirks.c:546` after an earlier non-zero match requiring `pdev->ext_cfg == true`; dom0/boot only).
  - `pci_find_next_ext_capability` (`pci.c:130`): `ASSERT(start != pos || PCI_EXT_CAP_ID(header) == cap);` (only non-trivial when `start != 0`, i.e., `pci_vtd_quirk`; dom0/boot only, and absence in release builds does not break bounds or termination).
- Leads: none.

## i. Uninitialized data copied to a guest
- Checked all 204 lines: no structures or buffers are copied to any guest.
- Leads: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPU state
- `CONFIG_PV32` is disabled in Qubes `xen/.config`, and `xen/drivers/pci/pci.c` contains no compat ABI translation.
- Checked domain-type reachability differences:
  - PVH dom0 is the sole x86 domain type allowed `X86_EMU_VPCI` (`xen/arch/x86/domain.c:775-794`); Qubes uses PV dom0, and `tools/libs/light/libxl_x86.c:11` strips `XEN_X86_EMU_VPCI` for HVM domUs.
  - PV64 stub domains (`sys-net-dm`, `sys-usb-dm`, `XSM_DM_PRIV`) reach `pci_find_cap_offset` (Intel VT-d legacy PCI upstream bridge) and `pci_intx` (`__pci_disable_msi`).
  - PVH AppVMs have no PCI passthrough and reach none of the 8 functions.
- No per-vCPU state is read or modified by any function in this file.
- Leads: none.

## k. XSM checks on privileged operations
- Checked every hypercall entry point reaching `xen/drivers/pci/pci.c`:
  - `PHYSDEVOP_pci_device_add` / `PHYSDEVOP_manage_pci_add*` -> `pci_add_device` checks `xsm_resource_plug_pci(XSM_PRIV, ...)` (`xen/drivers/passthrough/pci.c:682`).
  - `PHYSDEVOP_pci_device_reset` checks `xsm_resource_setup_pci(XSM_PRIV, ...)` (`xen/drivers/pci/physdev.c:94`).
  - `PHYSDEVOP_prepare_msix` / `PHYSDEVOP_release_msix` check `xsm_resource_setup_pci(XSM_PRIV, ...)` (`xen/arch/x86/physdev.c:519`).
  - `PHYSDEVOP_pci_mmcfg_reserved` checks `xsm_resource_setup_misc(XSM_PRIV)` (`xen/arch/x86/physdev.c:530`).
  - `XEN_DOMCTL_assign_device` / `deassign_device` require `XSM_PRIV` (`xsm_domctl`).
  - `PHYSDEVOP_map_pirq` / `PHYSDEVOP_unmap_pirq` enforce `xsm_map_domain_pirq(XSM_DM_PRIV, d)` / `xsm_unmap_domain_pirq(XSM_DM_PRIV, d)` (`xen/arch/x86/physdev.c:115,146`) and `pci_get_pdev(d, ...)` (`xen/arch/x86/irq.c:2259`), limiting stubdoms to devices assigned to their target domain.
  - `XEN_DOMCTL_bind_pt_irq` enforces `XSM_DM_PRIV` for stubdoms and scopes operations to `d`'s assigned devices.
- Leads: none.

## l. Chunk XSA history (`XSA-59`)
- `xsa-history.tsv` lists `XSA-59` (`CVE-2013-3495`, commit `d061d200eb92` "VT-d: suppress UR signaling for server chipsets") for `xen/drivers/pci/pci.c`.
- Inspected commit `d061d200eb92` in `/srv/qubes-lab/repos/xen`: the vulnerability was a hardware/VT-d chipset quirk handled in `xen/drivers/passthrough/vtd/quirks.c`; the `pci.c` hunk split `pci_find_ext_capability()` into a wrapper around `pci_find_next_ext_capability()` so `pci_vtd_quirk()` could iterate multiple `PCI_EXT_CAP_ID_VNDR` entries.
- Checked the added `pci_find_next_ext_capability()` (`pci.c:108-141`) and subsequent upstream commits (`c1f0c43262`, `b1543cf575`, already present in `r44`, which is byte-identical to `QubesOS/xen` `HEAD`): `pos != start` prevents re-returning the starting entry, `ttl = 480` bounds cycles, `PCI_EXT_CAP_NEXT` restricts reads to 4-byte-aligned `0x100..0xffc`, and `!pdev->ext_cfg` prevents probing extended config space on non-extended devices.
- Leads: none.
