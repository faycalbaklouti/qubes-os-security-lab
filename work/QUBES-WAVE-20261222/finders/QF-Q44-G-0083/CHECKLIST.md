# Chunk Q44-G-0083 Bug-Class Sweep Checklist

Chunk scope: 8 QEMU patch files (`697` lines, `30` chunk entries) under `qubes-vmm-xen-stubdom-linux/qemu/patches/` (`r44`, targeting QEMU `11.1.3` per `Makefile.vars` and applied via `qemu/patches/series`).

## (a) C Memory & Integer Safety
- **Checked**:
  - `0003-xen-mapcache-Keep-released-DMA-mappings-cached.patch:23-51` (`xen_invalidate_map_cache_entry_unlocked`): `was_dma` boolean flag, `entry->flags` bitmask check (`XEN_MAPCACHE_ENTRY_GRANT | XEN_MAPCACHE_ENTRY_DUMMY`), lock/chain lifecycle.
  - `0004-QubesGUI-display-options.patch:23-61, 145-177` (`vga.c`, `surface.h`, `console.h`, `ui/display-surface.c`): `qubesgui_alloc_surface_data()` allocation, `assert(data != NULL)` (`0004:168`), `pixman_image_create_bits()` return handling (`0004:169-171`), `pixman_image_set_destroy_function()` (`0004:172-174`).
  - `0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch:31-79` (`xen_pt_pci_write_config`): bitmask generation (`0005:51`), shift directions and widths (`0005:58, 69, 75`), loop bounds (`0005:62-76`), and `pci_default_write_config()` arguments (`0005:70`).
  - `0006-Do-not-access-dev-mem-in-MSI-X-PCI-passthrough-on-Xe.patch:37-160` (`pci_msix_write`, `pci_msix_read`, `xen_pt_msix_init`): `phys_iomem_base` NULL checks (`0006:50, 71`), `xc_version_info` zero-initialization (`0006:83`), `1U << XENFEAT_dm_msix_all_writes` (`0006:127`), `mmap` fallback size/offset math (`0006:141-155`).
  - `0007-Conditionally-disable-MSI-X-cap.patch:23-36` (`xen_pt_hide_dev_cap`): `#ifdef CONFIG_STUBDOM` dead-code guard (`0007:27-34`).
  - `0008-xen-round-pci-region-sizes.patch:20-50` (`xen_pt_register_regions`): `pcibus_t r_size = (r_size + XC_PAGE_SIZE - 1) & XC_PAGE_MASK` (`0008:24, 36`).
  - `0009-Disable-NIC-option-ROM.patch:19-43` (`e1000.c`, `rtl8139.c`): removals only.
  - `0011-Additional-seccomp-filters.patch:18-66` (`system/qemu-seccomp.c`): static table entries only.
- **Found**:
  - **LEAD Q44-G-0083-01 (`0003:44-47`)**: Early return on `was_dma` omits `pentry == NULL`, leaking chained foreign DMA mappings and interacting with upstream chained `(paddr_index, size)` `entry->lock` unsigned underflow.
  - **LEAD Q44-G-0083-02 (`0004:167-174`)**: Passing `NULL` as `destroy_data` to `pixman_image_set_destroy_function()` leaks `surface->xen_refs` on every display surface replacement; `assert(data != NULL)` aborts stubdom on 128 MiB VBE 4bpp modes; unchecked `NULL` from `pixman_image_create_bits()` causes a `NULL` dereference inside `pixman_image_set_destroy_function()`.
  - **LEAD Q44-G-0083-03 (`0005:51-76`)**: Signed `1 << (reg->size * 8)` UB (`1 << 32` -> `0` on x86_64) drops 4-byte BAR/register save-backs; missing `emul_mask >>= (addr & 3) << 3` drops or misaligns non-dword-aligned register writes; unbounded `while (emul_mask & 0xff)` can write past `addr + len`; `write_val >>= emul_len * 8` is UB when `emul_len == 4`; raw shifted guest `val` is passed instead of `d->config` bytes.
  - Clean on `0006` (`1U << 15` safe, all `phys_iomem_base` reads NULL-guarded, `xc_version_info` zero-initialized; pre-existing upstream `bar_index` context at `0006:100` is dom0-hardware-only), `0007` (not built), `0008` (`pcibus_t` and `XC_PAGE_MASK` are both 64-bit on x86_64 and `r->size` comes from host sysfs during dom0 realize), `0009`, and `0011`.

## (b) Shared Memory & Double-Fetch
- **Checked**:
  - `0003:23-51` (`xen-mapcache.c`): foreign-memory vs grant-table (`XEN_MAPCACHE_ENTRY_GRANT`) mapping lifetime and `IOREQ_TYPE_INVALIDATE` (`xen_invalidate_map_cache`) interaction.
  - `0004:29-30, 42, 54-57, 167-175`: Xen grant-shared framebuffer surface (`surface->xen_refs` shared from stubdom to GuiVM/dom0 `qubes-guid`; `allocate_surface = true` avoids sharing raw guest VRAM directly).
  - `0006:50-62, 71-75`: MSI-X MMIO `/dev/mem` removal when `XENFEAT_dm_msix_all_writes` is active; cached `entry->latch(VECTOR_CTRL)` read instead of hardware MMIO.
- **Found**:
  - **LEAD Q44-G-0083-01 (`0003:44-47`)**: `0003` properly excludes `XEN_MAPCACHE_ENTRY_GRANT` and `XEN_MAPCACHE_ENTRY_DUMMY`, but by keeping chained (`pentry != NULL`) foreign DMA entries alive after unlock, those entries can survive `xen_invalidate_map_cache_single()` (which only walks bucket heads `&mc->entry[i]` in upstream QEMU) across guest physmap/ballooning changes (`XENMEM_decrease_reservation` / `IOREQ_TYPE_INVALIDATE`), leaving stale foreign mappings pinned until stubdomain exit.
  - `0004:30` (`allocate_surface = true`) prevents exposing guest-writable VRAM directly to GuiVM without grant refs; `0006` cleanly removes `/dev/mem` sharing on Xen 4.19+. No TOCTOU double-fetch bugs introduced by these patches.

## (c) Path, Filename & Filesystem Safety
- **Checked**:
  - `0006:132-148`: hardcoded `open("/dev/mem", O_RDWR)` fallback (only reached on legacy Xen lacking `XENFEAT_dm_msix_all_writes`; skipped on Qubes R4.3/R4.4 Xen 4.19+).
  - `0004:72-75, 186`: static build-time Meson paths (`ui/gui-agent/include`, `subdir('gui-agent')`).
  - `0009:25, 37`: removes `efi-e1000.rom` / `efi-rtl8139.rom` file loads.
- **Found**: Clean. No attacker-controlled paths, filenames, symlinks, or temp files exist in any of the 8 patches.

## (d) Protocol Framing & Escaping
- **Checked**:
  - `0004:90-142` (`qapi/ui.json`): QAPI JSON schema for `DisplayQubesGUI` (`log-level`, `domid`) and `DisplayType` (`qubes-gui`).
  - `0006:73-74`: `XEN_PT_LOG` format string `"reading PBA, addr %#lx, offset %#lx\n"` (64-bit `hwaddr` matches `%#lx` on x86_64 stubdom; no user-controlled format string).
- **Found**: Clean. `DisplayQubesGUI` QAPI options come exclusively from dom0 XenStore `dm-argv` (`rootfs/init:18, 178-181`).

## (e) Command & Option Injection (Shell/C/Python)
- **Checked**:
  - All 8 files are C/Meson/QAPI patches (no shell or Python code).
  - Checked `0004:70-75` (`meson.build` `add_project_arguments`) and `0004:107-109` (`qapi/ui.json`), plus how `rootfs/init:178-181` invokes QEMU with `-sandbox on,...` (context for `0011`).
- **Found**: Clean within the 8 patch files. No command execution or option injection surfaces introduced.

## (f) Policy, Authorization & State Machine
- **Checked**:
  - `0005:43, 51, 61-76` (`xen_pt_pci_write_config`): interaction between XenPT custom register handlers (`ro_mask`, `rw1c_mask`) and delayed `pci_default_write_config()` save-back.
  - `0006:50-62, 127` (`xen_pt_msi.c`): MSI-X mask bit latch state when `phys_iomem_base == NULL`, and `XENFEAT_dm_msix_all_writes` feature gate.
  - `0007:27-34` (`xen_pt_config_init.c`): MSI-X capability hiding state under `#ifdef CONFIG_STUBDOM`.
  - `0011:24-60` (`system/qemu-seccomp.c`): seccomp denylist enforcement via `rootfs/init:178` (`-sandbox on,obsolete=deny,elevateprivileges=deny,spawn=deny,resourcecontrol=deny`) and stubdom kernel configs (`linux/config/05-base`, `20-qemu`).
- **Found**:
  - **LEAD Q44-G-0083-03 (`0005:51-76`)**: `xen_pt_pci_write_config()` state machine breaks `d->config` / `pci_update_mappings()` synchronization on 4-byte BAR writes and non-dword-aligned config writes, and writes raw guest `val` back through `pci_default_write_config()` instead of `ro_mask`-filtered `d->config` values.
  - **Dead code note (`0007:27-34`)**: `#ifdef CONFIG_STUBDOM` is never defined in `Makefile.stubdom`, `xen-hvm-stubdom-linux.spec.in`, or QEMU Meson config, so `0007` is compiled out (`not-built`). Harmless on Qubes R4.3/R4.4 because Xen 4.19+ advertises `XENFEAT_dm_msix_all_writes`.
  - **Defense-in-depth note (`0011:24-60`)**: `0011` cleanly extends QEMU's seccomp denylist (`umount2`, `kcmp`, `perf_event_open`, `process_vm_readv`, `process_vm_writev`, `ptrace`, `nfsservctl`, `execveat`). As a defense-in-depth observation (not a cross-boundary vulnerability since QEMU and sibling daemons `vchan-socket-proxy`/`pulseaudio`/`qrexec-agent` all run in the same untrusted `<qube>-dm` domain as UID 0 with `CONFIG_MULTIUSER` disabled and `/proc` mounted), newer Linux 5.2+/6.x sibling syscalls such as `pidfd_open`, `pidfd_getfd`, and the new mount API (`open_tree`, `move_mount`, `fsopen`, `fsconfig`, `fsmount`) are not added by `0011` (and `/proc/<pid>/mem` remains reachable via `openat`).

## (g) Network & Firewall
- **Checked**:
  - `0009:19-43` (`hw/net/e1000.c`, `hw/net/rtl8139.c`): only removes option ROM filenames (`efi-e1000.rom`, `efi-rtl8139.rom`); does not modify packet TX/RX, bridging, or firewalling.
  - No other patch in Q44-G-0083 touches networking or firewall rules.
- **Found**: Clean.

## (h) Error Paths & Resource Exhaustion
- **Checked**:
  - `0003:44-47`: foreign-mapping retention on DMA unlock without `pentry == NULL` bound.
  - `0004:167-174`: `qubesgui_alloc_surface_data()` failure (`assert(data != NULL)`), `pixman_image_create_bits()` `NULL` return leaking `data` + `surface->xen_refs` and crashing in `pixman_image_set_destroy_function()`, and permanent leak of `surface->xen_refs` on every surface destruction.
  - `0006:93-94, 132-153`: early `return -1` before `s->msix` allocation on `xc_version() < 0` (clean); `close(fd)` always runs after `mmap()` before `MAP_FAILED` check (`0006:148-153`, clean; pre-existing upstream `goto error_out` QOM cleanup is untouched by `0006` and unreachable on Xen 4.19+).
  - `0005:48`: pre-existing `return;` context inside `memory_region_transaction_begin()` is untouched by `0005` (`exp-u47` verified no guest write reaches that error path).
- **Found**:
  - **LEAD Q44-G-0083-01 (`0003:44-47`)**: Unbounded chained foreign DMA mapping retention past `mc->max_mcache_size` inside a 144 MiB stubdomain.
  - **LEAD Q44-G-0083-02 (`0004:167-174`)**: Guest-triggerable `surface->xen_refs` heap exhaustion (OOM), `assert(data != NULL)` `SIGABRT` via 128 MiB VBE 4bpp mode, and `NULL` dereference + grant/heap leak if `pixman_image_create_bits()` returns `NULL`.

## (i) Historical QSB & Duplicate Check
- **Checked**: `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (advisories `ADV:30`, `ADV:38`, `ADV:RETRACTED-00b`, `audit/tcb/linux-xen-vchan-qemu-tcb.md`, `docs/audits/exp-u47-2026-12-14.md`, `docs/submissions.md`, `verification/adversarial-review/fourth-pass/v-w2-qstub-verdict.json`, `proofs/t6-live__stubdom-xen-pt-patch0005/`).
- **Found**:
  - **Patch `0003` (`LEAD Q44-G-0083-01`)**: Missing `pentry == NULL` guard is **new** (earlier `linux-xen-vchan-qemu-tcb.md:244` marked `0003` clean while missing chained entries; related upstream QEMU `xen-mapcache` bugs were tracked under `QubesOS/qubes-issues#11326` / `QSTUB-03` / `03-xen-mapcache-chained-address-match.diff`).
  - **Patch `0004` (`LEAD Q44-G-0083-02`)**: `xen_refs` leak via `NULL` destroy_data was tracked as `LXV-05` (`linux-xen-vchan-qemu-tcb.md:168-179`); `assert(data != NULL)` VBE 4bpp abort was tracked in `ADV:30` / `QSTUB-05`; unchecked `NULL` return from `pixman_image_create_bits()` into `pixman_image_set_destroy_function()` is **new in `r44`**. All three remain unfixed in `r44`.
  - **Patch `0005` (`LEAD Q44-G-0083-03`)**: `1 << 32` BAR save-back bug was filed as `QubesOS/qubes-issues#11403` (`bug:low`, open) and the misalignment / unbounded loop / `write_val >>= 32` / `d->config` defects were documented in `exp-u47-2026-12-14.md:79` and `proofs/t6-live__stubdom-xen-pt-patch0005/xen_pt-patch0005-fix.diff`; still unfixed in both `r44` and `r43`.
  - **Patch `0007`**: Dead `#ifdef CONFIG_STUBDOM` was previously noted in `exp-u47-2026-12-14.md:81`.
  - **Patches `0006`, `0008`, `0009`, `0011`**: No historical QSBs or open defects found against these patches.
