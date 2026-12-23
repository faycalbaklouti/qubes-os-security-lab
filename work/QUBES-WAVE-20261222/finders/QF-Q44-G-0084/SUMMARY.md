# Summary — Chunk Q44-G-0084

- **Chunk:** `Q44-G-0084` (`tree: r44`, `class: G`, `repo: qubes-vmm-xen-stubdom-linux`, 10 QEMU/SeaBIOS patch files, 626 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`thinking=xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0084 LEDGER.tsv` -> `OK Q44-G-0084 rows=27` (exit `0`)

## Counts

- **Total functions / blocks:** `27`
- **clean:** `25`
- **lead:** `2`
- **unreachable:** `0`
- **not-built:** `0`

## Leads by confidence

### High
- None

### Medium
- None

### Low
- **LEAD Q44-G-0084-01** (`qubes-vmm-xen-stubdom-linux/qemu/patches/0016-IGD-fix-undefined-behaviour.patch:67`): On failed host IGD sysfs ROM `fread()`, `pci_assign_dev_load_option_rom()` calls `memory_region_unref(&dev->rom)` instead of `object_unparent(OBJECT(&dev->rom))`, dropping an unbalanced QOM reference on the owning `XenPCIPassthroughState` (`&s->dev`) and leaving `&dev->rom` parented (opt-in IGD passthrough only; unpatched duplicate of tracker `audit/phase2/stubdom-virt.md` F6; identical in `r43`).
- **LEAD Q44-G-0084-02** (`qubes-vmm-xen-stubdom-linux/qemu/patches/0017-IGD-improve-legacy-vbios-handling.patch:87`): Fallback `xen_pt_direct_vbios_copy()` re-initializes already-parented `&s->dev.rom` in place via `memory_region_init_ram()` (leaking the first `RAMBlock` and registering a duplicate QOM child causing double-finalization/UAF on unrealize/detach) and calls `mmap()` on `/dev/mem` with `MAP_ANONYMOUS | MAP_PRIVATE` (copying 128 KiB of zeros instead of host VBIOS; opt-in IGD passthrough only; unpatched duplicate of tracker `QSTUB-08` / `stubdom-virt.md` F6; present in `r43`).

## Notes on clean items

- All 10 patch files in chunk `Q44-G-0084` are listed in `qubes-vmm-xen-stubdom-linux/qemu/patches/series` and applied to `qemu-11.1.3` by `Makefile.stubdom`.
- `0012-Register-ich6-ich9-soundhw.patch`, `0013-pc_piix-suppress-vmdesc.patch`, `0014-pc_piix-init-fw_cfg.patch`, `0018-IGD-move-enabling-opregion-access-to-libxl.patch`, `0019-pc-bios-ignore-prebuilt-binaries.patch`, `0021-hw-xen-consider-PCI_CLASS_DISPLAY_OTHER-for-IGD-too.patch`, `power_mgmt.patch`, `seabios-python3.patch`, and the `hw/xen/xen_pt.c` and `hw/xen/xen_pt_load_rom.c` hunks of `0017-IGD-improve-legacy-vbios-handling.patch` were audited in full (including `r44` vs `r43` diffs and cross-repo libvirt/libxl/`qubes-core-admin` callers) and verified clean.
