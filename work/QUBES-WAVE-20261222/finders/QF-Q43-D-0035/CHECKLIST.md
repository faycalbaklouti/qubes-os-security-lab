# Bug-Class Sweep Checklist: Q43-D-0035

Chunk: `Q43-D-0035` (`r43`, class `R43D`, 698 lines, 36 functions/patch hunks across 6 patches in `qubes-vmm-xen-stubdom-linux/qemu/patches/`):
1. `0001-hw-xen-detect-when-running-inside-stubdomain.patch` (lines 1-95, 6 entries)
2. `0002-xen-fix-stubdom-PCI-addr.patch` (lines 1-158, 4 entries)
3. `0004-QubesGUI-display-options.patch` (lines 1-181, 14 entries)
4. `0012-Register-ich6-ich9-soundhw.patch` (lines 1-66, 4 entries)
5. `0014-pc_piix-init-fw_cfg.patch` (lines 1-46, 2 entries)
6. `0017-IGD-improve-legacy-vbios-handling.patch` (lines 1-152, 6 entries)

All 6 patches are listed in `qubes-vmm-xen-stubdom-linux/qemu/patches/series` and applied during the R4.3 `qemu-9.0.2` stubdomain build (`Makefile.stubdom`).

## (a) C memory and integer safety
- Checked `0001-hw-xen-detect-when-running-inside-stubdomain.patch:41-54` (`xen_check_stubdomain`): `g_strdup_printf` paired with `g_free(dm_path)`, `xs_read` paired with `free(val)`, `sscanf(val, "%d", &dm_domid) == 1` checked before use. `xen_domid` is `uint32_t` formatted with `%d` (Xen domids are bounded by `DOMID_FIRST_RESERVED = 0x7ff0`, never negative). No memory safety issue.
- Checked `0002-xen-fix-stubdom-PCI-addr.patch:47-106` (`xen_host_pci_fill_local_addr`, `xen_host_pci_sysfs_path`):
  - `path[16]` formatted with `snprintf(path, sizeof(path), "dev-%d", i)` (`0002:66`) and `"vdev-%d"` (`0002:77`); NUL-terminated and fits up to 10-digit non-negative `i` (`5 + 10 + 1 = 16`).
  - Minor signedness/width notes: `xs_node_scanf(..., "%d", &num_devs)` (`0002:60-61`) scans `%d` into `unsigned int num_devs`, and `domain/bus/dev/func` (`unsigned int`) narrow into `uint16_t`/`uint8_t` (`0002:84-87`). All inputs come exclusively from dom0-owned XenStore `backend/pci/<stubdom>/0`, so no untrusted guest can trigger negative wrap or truncation.
  - `xen_host_pci_sysfs_path` (`0002:102-105`) validates `assert(rc >= 0 && rc < size)`.
- Checked `0004-QubesGUI-display-options.patch:155-165` (`ui/console.c:qemu_create_displaysurface_from`):
  - **FOUND (LEAD Q43-D-0035-01):** When `data == NULL`, `qubesgui_alloc_surface_data(width, height, &surface->xen_refs)` allocates Xen grant-shared framebuffer pages and a heap `xen_refs` array, but no `pixman_image_set_destroy_function()` is registered to release either on surface destruction. In addition, `assert(data != NULL)` at `0004:161` hard-aborts QEMU if `qubesgui_alloc_surface_data()` fails.
- Checked `0012-Register-ich6-ich9-soundhw.patch:26-48,60`: `soundhw[]` expanded from 9 to 11 entries to hold added `"ich6"` and `"ich9"` registrations; no guest-controlled integer or buffer operations.
- Checked `0014-pc_piix-init-fw_cfg.patch:34-42`: no buffer or arithmetic operations in patch.
- Checked `0017-IGD-improve-legacy-vbios-handling.patch:79-112` (`xen_pt_direct_vbios_copy`):
  - `bios_size = 32 << XC_PAGE_SHIFT` (128 KiB constant); `memcpy(guest_bios, host_vbios, bios_size)` matches allocation sizes.
  - **FOUND (LEAD Q43-D-0035-02):** When `get_sysfs_vgabios()` -> `pci_assign_dev_load_option_rom()` succeeds on `fopen`/`fstat` and initializes `&dev->rom` via `memory_region_init_ram()`, then fails `fread()`, sibling patch `0016-IGD-fix-undefined-behaviour.patch:67` calls `memory_region_unref(&dev->rom)` (which drops a ref on `OBJECT(dev)` without unparenting `&dev->rom`) and returns `NULL`. `xen_pt_direct_vbios_copy()` (`0017:99-100`) then calls `memory_region_init_ram(&s->dev.rom, OBJECT(&s->dev), "legacy_vbios.rom", bios_size, &error_abort)` a second time in-place on the already-parented `MemoryRegion`, causing QOM child corruption / refcount underflow UAF on unrealize/unplug. Furthermore, `mmap(..., MAP_ANONYMOUS | MAP_PRIVATE, fd, vbios_addr)` (`0017:90-91`) ignores `fd` and copies 128 KiB of zeros instead of VBIOS.

## (b) Shared memory and double-fetch
- Checked `0004-QubesGUI-display-options.patch:29-30` (`hw/display/vga.c`): unconditionally sets `share_surface = false`, preventing guest VRAM from being directly shared as the GUI surface backing store and forcing copy-out into grant-backed surfaces.
- Checked `0004-QubesGUI-display-options.patch:159-165` (`ui/console.c`): grant-shared pages allocated via `qubesgui_alloc_surface_data()` are shared with GuiVM via `MSG_WINDOW_DUMP`, but never unshared when replaced in `r43` (LEAD Q43-D-0035-01). No guest double-fetch of the grant-shared pages is introduced because `share_surface = false` isolates guest VRAM from the grant surface.
- Checked `0001:45` and `0002:54-83`: XenStore keys read (`image/device-model-domid`, `device/pci/0/backend`, `backend/pci/<stubdom>/0/{num_devs,dev-N,vdev-N}`) are owned and written only by dom0; no guest-writable TOCTOU.
- Checked `0017:51` (`hw/xen/xen_pt.c`): explicitly skips direct expansion ROM BAR mapping when `is_igd_vga_passthrough(d)` is true, preventing a guest from writing to host IGD ROM shadow RAM. `xen_pt_direct_vbios_copy()` (`0017:99-110`) allocates guest-private RAM (`memory_region_init_ram`) and copies into guest `0xc0000` rather than mapping host physical pages to the guest.

## (c) Path, filename and filesystem safety
- Checked `0002:102-105` (`xen_host_pci_sysfs_path`): formats `/sys/bus/pci/devices/%04x:%02x:%02x.%d/%s` from integer BDF fields and internal static `name` strings; no path traversal.
- Checked `0002:54-80`: `be_path` comes from dom0-written `device/pci/0/backend`; child keys are formatted as `"dev-%d"` / `"vdev-%d"`.
- Checked `0017:73-77` (`get_sysfs_vgabios`): passes host `dev->domain/bus/dev/func` (integers) instead of patch `0002`'s `dev->local_*` BDF to `pci_assign_dev_load_option_rom()`; no path traversal, but causes sysfs lookup of the wrong BDF in stubdom when `xen-backend.passthrough=0` (noted in LEAD Q43-D-0035-02).
- Checked `0017:87`: hardcoded `open("/dev/mem", O_RDONLY)` (no user-controlled path; stubdom kernel has `CONFIG_STRICT_DEVMEM=y` in `linux/config/40-mem:2`).
- Checked `0004:70-76,174`: build-time Meson paths only (`ui/gui-agent/include`, `subdir('gui-agent')`).

## (d) Protocol framing and escaping
- Checked `0004:90-142` (`qapi/ui.json`): adds typed QAPI struct `DisplayQubesGUI` (`*log-level: int`, `domid: int`), `DisplayType` entry `qubes-gui`, and `DisplayOptions` branch. Parsed solely from dom0-supplied QEMU CLI/QMP arguments.
- No vchan, qrexec, QubesDB, X11, Assuan, or XML serialization/deserialization logic appears in any of the 6 patches.

## (e) Command and option injection (Shell/C/Python)
- All 6 patches modify C, QAPI JSON, and Meson build files; none invoke shell commands, `system()`, `popen()`, `exec*()`, or parse environment variables.
- Checked `0004:90-142`, `0012:19-66`, `0014:18-46`: options (`-display qubes-gui`, `-soundhw ich6/ich9`, `-kernel`) are supplied strictly by dom0 `libxl` via `dm-argv` and stubdom `rootfs/init` before guest boot.

## (f) Policy, authorization and state machine
- Checked `0001:31-68`: `xen_is_stubdomain` is initialized once at `xen_hvm_init_pc()` before guest vCPUs unpause; cannot be flipped by the guest.
- Checked `0004:155-165`: `DisplaySurface` lifecycle omits destroy-callback registration on grant-backed surfaces in `r43`, breaking resource teardown across mode switches (LEAD Q43-D-0035-01).
- Checked `0014:34-42`: `pc_init1()` enables PIO-only `fw_cfg` (`fw_cfg_init_io(FW_CFG_IO_BASE)`, ports `0x510`-`0x511`, no DMA interface in `r43`) only when `machine->kernel_filename == NULL`, sets `pcmc->has_acpi_build = false`, and attaches ROMs via `rom_set_fw(fw_cfg)`. Serves only the guest's own BIOS/VGA ROMs and machine metadata; no cross-domain data or host policy bypass.
- Checked `0017:51` (`hw/xen/xen_pt.c`): adds `&& !(is_igd_vga_passthrough(d))` hardening guard for opt-in IGD passthrough.
- Checked `0017:79-112` + `0016:67`: QOM lifecycle corruption on `s->dev.rom` when sysfs ROM read fails and falls back to `xen_pt_direct_vbios_copy()` (LEAD Q43-D-0035-02).

## (g) Network and firewall
- Not applicable: none of the 6 QEMU patches touch network devices, `vif+` interfaces, routing, DHCP, DNS, conntrack, or firewall rules.

## (h) Error paths and resource exhaustion
- Checked `0001:45-52`: `xs_read()` failure frees `dm_path` and returns `false`; no leaks.
- Checked `0002:55-95,123-135`: every failure path sets `*errp` and jumps to `out:` (`free(be_path)`); `xen_host_pci_device_get()` checks `*errp` and jumps to `error:` (`xen_host_pci_device_put`). No leaked memory or FDs.
- Checked `0004:159-161`: **LEAD Q43-D-0035-01** — repeated guest VGA/VBE mode switches leak Xen grant pages and `surface->xen_refs` without bound until stubdom RAM/grant exhaustion, and any allocation failure (including oversized VBE resolution requests like `16000x2097`) hits `assert(data != NULL)` and aborts QEMU.
- Checked `0012:36`: startup-only `qdev_realize_and_unref(..., &error_fatal)` matching upstream `intel_hda_and_codec_init()`; not guest-reachable.
- Checked `0017:87-105`: `fd` is closed immediately after `mmap()`; `MAP_FAILED` returns cleanly via `error_setg()`. However, entering `xen_pt_direct_vbios_copy()` after `0016`'s `fread()` failure re-initializes `&s->dev.rom` with `&error_abort` on a QOM-corrupted `MemoryRegion` (LEAD Q43-D-0035-02).

## (i) Historical QSB and duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - No historical QSB covers these 6 patches directly (Qubes classifies bugs confined to an HVM's own isolated stubdomain outside the QSB bar unless chained with a hypervisor/dom0 bug).
  - `0001` and `0002`: upstreamed into QEMU (absent in `r44` QEMU 11.1.3); previously cleared in `ref/tracker/work/EXP-U16/covered-clean.md`.
  - `0004` (`LEAD Q43-D-0035-01`): already reported/tracked in `ADV:38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak`, `ADV:30-MEDIUM-UPSTREAM-qemu-lsi-unplug-uaf-xen-pt-and-qubes-gui-stubdom`, `audit/tcb/linux-xen-vchan-qemu-tcb.md` (`LXV-05`), and verified patches `patches/verified/saturation/s2-qemu-stubdom/01c-qemu-902-qubesgui-console-free.patch` and `patches/verified/post-saturation/p3-qemu-902/0004-ui-console-hw-display-vga-handle-Qubes-GUI-surface-a.patch`. Grant unshare callback was fixed in `r44`, though `r44` still passes `NULL` opaque (leaking `xen_refs`) and keeps `assert(data != NULL)`.
  - `0012` and `0014`: previously cleared in `ref/tracker/work/EXP-U16/covered-clean.md` and `work/EXP-U20/devset/DEVICE-SET.md`.
  - `0017` (`LEAD Q43-D-0035-02`): already reported/tracked in `ADV:30-MEDIUM-UPSTREAM-qemu-lsi-unplug-uaf-xen-pt-and-qubes-gui-stubdom` (Finding 6), `audit/phase2/stubdom-virt.md` (F6), `audit/tcb/linux-xen-vchan-qemu-tcb.md` (line 223), and `work/EXP-U16/covered-clean.md` (`QSTUB-08`). Present identically in `r44` (aside from `cpu_physical_memory_rw` -> `physical_memory_write` API rename).
