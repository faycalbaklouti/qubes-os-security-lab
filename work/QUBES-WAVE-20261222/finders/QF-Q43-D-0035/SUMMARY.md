# Audit Summary: Q43-D-0035

- **Chunk:** `Q43-D-0035` (`tree: r43`, `class: R43D`, `698 lines`, 6 QEMU stubdomain patch files under `qubes-vmm-xen-stubdom-linux/qemu/patches/`)
- **Exact model run:** `ai-gateway/gemini/gemini-4-neon` (`thinking=xhigh`, `PI_PROVIDER=ai-gateway`, `PI_MODEL=gemini/gemini-4-neon`, `PI_REASONING_LEVEL=xhigh`)

## Counts
- **Total functions/hunks:** 36
- **clean:** 34
- **lead:** 2
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence

### High confidence (0)
- None.

### Medium confidence (1)
- **`Q43-D-0035-01`** (`qubes-vmm-xen-stubdom-linux/qemu/patches/0004-QubesGUI-display-options.patch:159`, `ui/console.c:qemu_create_displaysurface_from`): Missing `pixman_image_set_destroy_function()` leaks Xen grant-shared framebuffer pages and `surface->xen_refs` on every guest VGA/VBE mode change in R4.3 stubdom QEMU, and `assert(data != NULL)` hard-aborts QEMU on allocation/grant exhaustion or oversized VBE dimensions (`guest -> stubdom`, confined to the guest's own stubdomain; known/tracked in `ADV:38`, `ADV:30`, `LXV-05`; grant unshare callback fixed in `r44`, though `r44` still passes `NULL` opaque and keeps `assert(data != NULL)`).

### Low confidence (1)
- **`Q43-D-0035-02`** (`qubes-vmm-xen-stubdom-linux/qemu/patches/0017-IGD-improve-legacy-vbios-handling.patch:90`, `hw/xen/xen_pt_graphics.c:xen_pt_direct_vbios_copy` & `get_sysfs_vgabios`): Opt-in IGD passthrough (`gfx_passthru=1`, disabled under Qubes defaults) re-initializes an already-parented `&s->dev.rom` via `memory_region_init_ram()` after sibling patch `0016`'s wrong `memory_region_unref(&dev->rom)` on `fread()` failure (QOM child corruption / refcount underflow UAF on unrealize), passes `MAP_ANONYMOUS` when `mmap()`-ing `/dev/mem` (silently copying 128 KiB of zeros), and passes host `dev->domain/bus/dev/func` instead of patch `0002`'s stubdom-local BDF (known/tracked in `ADV:30` Finding 6 and `audit/phase2/stubdom-virt.md` F6; same code present in `r44`).

## Clean Patches Verified
- `0001-hw-xen-detect-when-running-inside-stubdomain.patch` (6/6 clean; upstreamed in `r44` QEMU 11.1.3)
- `0002-xen-fix-stubdom-PCI-addr.patch` (4/4 clean; upstreamed in `r44` QEMU 11.1.3; minor non-guest-reachable `%d` into `unsigned int` in dom0-owned `num_devs` noted)
- `0004-QubesGUI-display-options.patch` (13/14 clean; 1 lead in `ui/console.c`)
- `0012-Register-ich6-ich9-soundhw.patch` (4/4 clean)
- `0014-pc_piix-init-fw_cfg.patch` (2/2 clean; PIO-only `fw_cfg` without DMA in `r43`)
- `0017-IGD-improve-legacy-vbios-handling.patch` (5/6 clean; 1 lead in `hw/xen/xen_pt_graphics.c`)
