# Security Audit Findings: Q43-D-0035

## LEAD Q43-D-0035-01 | qubes-vmm-xen-stubdom-linux/qemu/patches/0004-QubesGUI-display-options.patch:159 | Missing DisplaySurface destroy callback leaks Xen grant pages and xen_refs and assert(data != NULL) aborts stubdom QEMU

- **Trust boundary & call chain:** `guest -> stubdom` (untrusted HVM guest attacking its Linux stubdomain QEMU device model).
  - Guest writes VGA / Bochs VBE display-mode registers -> QEMU `hw/display/vga.c:vga_draw_graphic()` (with `share_surface = false` forced at `qubes-vmm-xen-stubdom-linux/qemu/patches/0004-QubesGUI-display-options.patch:30`) or `vga_draw_text()` -> `ui/console.c:qemu_console_resize()` -> `qemu_create_displaysurface(width, height)` -> `ui/console.c:qemu_create_displaysurface_from()` (`qubes-vmm-xen-stubdom-linux/qemu/patches/0004-QubesGUI-display-options.patch:155-165`) -> `qubesgui_alloc_surface_data(width, height, &surface->xen_refs)`.
  - Subsequent mode change replaces the active surface via `dpy_gfx_replace_surface()` -> `qemu_free_displaysurface()` -> `pixman_image_unref(surface->image)` without invoking any Qubes GUI destroy callback.

- **Attacker control, vulnerable code, and defect:**
  The untrusted HVM guest controls both the display dimensions (`width`, `height`, up to Bochs VBE limits `16000x12000`) and the frequency of video mode changes. Vulnerable hunk in `qubes-vmm-xen-stubdom-linux/qemu/patches/0004-QubesGUI-display-options.patch:155-165`:
  ```c
   DisplaySurface *qemu_create_displaysurface_from(int width, int height,
       DisplaySurface *surface = g_new0(DisplaySurface, 1);

       trace_displaysurface_create_from(surface, width, height, format);
  +    if (!data)
  +        data = qubesgui_alloc_surface_data(width, height, &surface->xen_refs);
  +    assert(data != NULL);
  +
       surface->image = pixman_image_create_bits(format,
                                                 width, height,
                                                 (void *)data, linesize);
  ```
  Two defects occur in this hunk:
  1. **Permanent Xen grant-page and `xen_refs` memory leak:** When `data == NULL`, `qubesgui_alloc_surface_data()` allocates grant-shared pages via `xengntshr_share_pages()` and a heap array for `surface->xen_refs`, then hands `data` to `pixman_image_create_bits()`. Because `pixman` does not free caller-supplied pixel buffers and no `pixman_image_set_destroy_function()` callback is registered on `surface->image` in R4.3, every display mode change permanently leaks both the grant-shared framebuffer pages and the `surface->xen_refs` heap buffer in the stubdomain until stubdomain RAM (~128-144 MiB) or grant table capacity is exhausted.
  2. **Hard abort on allocation failure:** `assert(data != NULL)` at line 161 immediately terminates stubdomain QEMU with `SIGABRT` whenever `qubesgui_alloc_surface_data()` returns `NULL` (either after repeated mode switches exhaust grants/RAM, or on a single oversized VBE resolution request such as `16000x2097` requiring ~128 MiB of grant pages inside the stubdomain).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Triggerable under Qubes OS 4.3 defaults by any HVM qube with standard VGA graphics (including default HVM templates/standalones and `sys-net`/`sys-usb` if HVM with graphics attached).
  - Under the Qubes OS threat model, each HVM runs QEMU inside its own isolated PV stubdomain, so exhausting grants/RAM or hitting `assert(data != NULL)` only kills or wedges that guest's own stubdomain (self-DoS / stubdom availability); no dom0 or cross-qube impact was shown (GuiVM `qubes-gui-daemon` unmaps old window grants when a newer `MSG_WINDOW_DUMP` arrives).
  - Unverified live in this source-only session (no live stubdom execution performed).

- **Decisive verification observation (description only):**
  - On an R4.3 stubdomain QEMU build, repeatedly switching guest VGA/VBE resolution between two valid modes and checking the stubdomain's active `xen_gntalloc` grant count and QEMU RSS should show monotonically growing grant-page count and RSS across switches (never dropping when old `DisplaySurface` objects are replaced), ending in `qubesgui_alloc_surface_data()` returning `NULL` and QEMU aborting at the `assert(data != NULL)` site in `ui/console.c`. Requesting a single valid VBE mode whose 32-bpp framebuffer exceeds available stubdomain grant/RAM budget should trigger the `assert(data != NULL)` abort immediately. After registering a destroy callback that unshares grant pages and frees `surface->xen_refs`, plus handling `NULL` cleanly in `qemu_create_displaysurface_from()` / `qemu_console_resize()` / `vga.c`, grant count and RSS should stay bounded across mode switches and oversized requests should fail gracefully without aborting QEMU.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **Already reported and tracked** in `ref/tracker/advisories/02-outside-threat-model-worth-fixing/38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md` (`ADV:38`), `30-MEDIUM-UPSTREAM-qemu-lsi-unplug-uaf-xen-pt-and-qubes-gui-stubdom.md` (`ADV:30`), `audit/tcb/linux-xen-vchan-qemu-tcb.md` (`LXV-05`), and `work/EXP-U16/covered-clean.md`. Tracker patches already exist at `patches/verified/saturation/s2-qemu-stubdom/01c-qemu-902-qubesgui-console-free.patch` and `patches/verified/post-saturation/p3-qemu-902/0004-ui-console-hw-display-vga-handle-Qubes-GUI-surface-a.patch`, but the R4.3 tree (`trees/r43`) remains unpatched.

- **Comparison with `r44`:**
  - **Partially fixed in `r44`:** `/srv/lanes/qubeswave/trees/r44/qubes-vmm-xen-stubdom-linux/qemu/patches/0004-QubesGUI-display-options.patch:167-175` (`ui/display-surface.c`) registers `pixman_image_set_destroy_function(surface->image, qubesgui_free_image_data, NULL)`, fixing the grant-page leak in `r44`. However, `r44` still passes `NULL` as the destroy callback's opaque argument (so `surface->xen_refs` is still leaked unless freed elsewhere, as noted in `LXV-05`) and still retains `assert(data != NULL)` at `r44` `0004:168`.

- **Cross-repo variant check (`qubesidx.py`):**
  - Ran `qubesidx.py similar r43:qubes-vmm-xen-stubdom-linux/qemu/patches/0004-QubesGUI-display-options.patch:<patch:ui/console.c>` and `qubesidx.py query --tree all -k 8 "grant page leak missing destroy callback DisplaySurface assert NULL allocation failure"`.
  - Checked hits:
    - `r44:qubes-vmm-xen-stubdom-linux/qemu/patches/0004-QubesGUI-display-options.patch:<patch:ui/display-surface.c>` (lines 145-177): confirmed grant-unshare callback added, `NULL` opaque and `assert(data != NULL)` still present.
    - `r43:qubes-gui-daemon/gui-daemon/xside.c:handle_shmimage` (lines 2973-2990) and `xside.h:put_shm_image` (lines 307-337): checked; `gui-daemon` validates window dimensions in `handle_create`/`do_shm_update` and detaches old SHM/grant segments on replacement (`xside.c:cleanup`), no matching leak pattern there.
    - Sibling hunks in `0004-QubesGUI-display-options.patch` and `0020-Add-stubdom-xengt-support.patch`: checked; no other surface allocation hooks.

- **Confidence:** `medium` — the missing destroy callback and hard `assert(data != NULL)` on guest-triggered VGA/VBE mode changes are indisputable from the R4.3 patch and confirmed by the R4.4 fix and prior tracker verification, rated `medium` rather than `high` security impact because impact stays inside the attacking guest's own stubdomain under the Qubes threat model (no cross-domain break) and it is a known/tracked R4.3 issue.

---

## LEAD Q43-D-0035-02 | qubes-vmm-xen-stubdom-linux/qemu/patches/0017-IGD-improve-legacy-vbios-handling.patch:90 | Opt-in IGD VBIOS fallback re-initializes parented dev->rom after wrong unref, maps /dev/mem with MAP_ANONYMOUS, and uses host BDF

- **Trust boundary & call chain:** `guest -> stubdom` (or dom0-driven stubdom QEMU device realize/unrealize during opt-in Intel IGD PCI passthrough; NOT reachable under Qubes OS defaults).
  - Dom0 toolstack attaches an IGD PCI device with `gfx_passthru=1` (`-machine igd-passthru=on`) -> `xen_pt_realize()` -> `hw/xen/xen_pt_graphics.c:xen_pt_setup_vga()` (`0017-IGD-improve-legacy-vbios-handling.patch:120-128`) -> `get_sysfs_vgabios()` (`0017:73-77`) -> `hw/xen/xen_pt_load_rom.c:pci_assign_dev_load_option_rom()` (with sibling patch `0016-IGD-fix-undefined-behaviour.patch:66-70`).
  - When `pci_assign_dev_load_option_rom()` returns `NULL` (either because `fread()` fails on polymorphic host IGD ROM after `memory_region_init_ram(&dev->rom, ...)` + `0016`'s `memory_region_unref(&dev->rom)`, or because sysfs lookup fails), `xen_pt_setup_vga()` invokes `xen_pt_direct_vbios_copy(s, errp)` (`0017:79-112`).

- **Attacker control, vulnerable code, and defect:**
  An untrusted guest does not directly invoke this path under Qubes defaults; it runs during dom0-initiated realize/unrealize of opt-in IGD passthrough. Vulnerable code in `qubes-vmm-xen-stubdom-linux/qemu/patches/0017-IGD-improve-legacy-vbios-handling.patch:73-112`:
  ```c
  +static void *get_sysfs_vgabios(XenPCIPassthroughState *s, int *size,
                          XenHostPCIDevice *dev)
   {
       return pci_assign_dev_load_option_rom(&s->dev, size,
                                             dev->domain, dev->bus,
                                             dev->dev, dev->func);
   }
  +
  +static void xen_pt_direct_vbios_copy(XenPCIPassthroughState *s, Error **errp)
  +{
  ...
  +    fd = open("/dev/mem", O_RDONLY);
  +    if (fd == -1) {
  +        error_setg(errp, "Can't open /dev/mem: %s", strerror(errno));
  +        return;
  +    }
  +    host_vbios = mmap(NULL, bios_size,
  +            PROT_READ, MAP_ANONYMOUS | MAP_PRIVATE, fd, vbios_addr);
  +    close(fd);
  ...
  +    memory_region_init_ram(&s->dev.rom, OBJECT(&s->dev),
  +            "legacy_vbios.rom", bios_size, &error_abort);
  +    guest_bios = memory_region_get_ram_ptr(&s->dev.rom);
  +    memcpy(guest_bios, host_vbios, bios_size);
  ...
  +    cpu_physical_memory_rw(vbios_addr, guest_bios, bios_size, 1);
  +    memory_region_set_address(&s->dev.rom, vbios_addr);
  +    pci_register_bar(&s->dev, PCI_ROM_SLOT, PCI_BASE_ADDRESS_SPACE_MEMORY, &s->dev.rom);
  +    s->dev.has_rom = true;
  +    XEN_PT_LOG(&s->dev, "Legacy VBIOS registered\n");
  +}
  ```
  Three coupled defects appear here:
  1. **QOM double-initialization and device refcount corruption (with patch `0016`):** When `pci_assign_dev_load_option_rom()` opens and stats `/sys/bus/pci/devices/.../rom`, it initializes `&s->dev.rom` as a QOM child of `OBJECT(&s->dev)` via `memory_region_init_ram()`. If `fread()` then fails (documented in patch `0016` as the normal laptop IGD case), `0016` executes `memory_region_unref(&dev->rom)` — which drops a reference on the owner `OBJECT(&s->dev)` without unparenting `&s->dev.rom` — and returns `NULL`. `xen_pt_direct_vbios_copy()` then calls `memory_region_init_ram(&s->dev.rom, OBJECT(&s->dev), "legacy_vbios.rom", bios_size, &error_abort)` in-place on the already-parented `MemoryRegion`, overwriting its struct while the earlier QOM child property still points to it and leaving `OBJECT(&s->dev)` with a decremented refcount. On device unrealize/unplug, QOM teardown hits double-finalization / heap use-after-free or assertion abort in stubdom QEMU.
  2. **Broken `/dev/mem` fallback (`MAP_ANONYMOUS`):** Passing `MAP_ANONYMOUS | MAP_PRIVATE` with `fd` causes Linux `mmap()` to ignore `fd` and `vbios_addr` (`0xc0000`) and return 128 KiB of anonymous zero bytes, silently copying zeros as the VBIOS (note: inside a PV stubdom with `CONFIG_STRICT_DEVMEM=y`, host physical `0xc0000` is not even exposed through stubdom `/dev/mem`, so simply removing `MAP_ANONYMOUS` would also need architectural review).
  3. **Stubdom BDF mismatch with patch `0002`:** `get_sysfs_vgabios()` passes host `dev->domain, dev->bus, dev->dev, dev->func` rather than `dev->local_domain, dev->local_bus, dev->local_dev, dev->local_func` introduced by `0002-xen-fix-stubdom-PCI-addr.patch`, so in a stubdomain with `xen-backend.passthrough=0`, sysfs lookup opens the wrong BDF.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - **Not reachable under Qubes OS defaults:** Requires opt-in Intel IGD passthrough (`gfx_passthru=1` / `-machine igd-passthru=on`).
  - Runs inside the qube's own stubdomain during dom0-driven PCI realize/unrealize, not triggered directly by an unprivileged guest.
  - Note that the `MAP_ANONYMOUS` defect is a functional bug (it accidentally avoids reading `/dev/mem`), whereas the `0016` + `0017` `dev->rom` double-init + refcount underflow is a genuine memory-safety bug on the fallback path when `fstat()` succeeds and `fread()` fails.
  - Unverified live in this source-only session.

- **Decisive verification observation (description only):**
  - Under an ASan-instrumented stubdom QEMU build with `igd-passthru=on`, simulating a sysfs PCI `rom` file where `fstat()` reports a valid non-zero ROM size (e.g. 128 KiB) while `fread()` returns `0` (error/EOF) triggers `0016`'s `memory_region_unref(&dev->rom)` followed by `0017`'s second `memory_region_init_ram(&s->dev.rom, ...)`; unplugging/unrealizing the `xen-pci-passthrough` device should then trigger an ASan heap-use-after-free or QOM assertion failure. Inspecting guest physical memory at `0xc0000` after `xen_pt_direct_vbios_copy()` completes should also observe 128 KiB of all-zero bytes despite `/dev/mem` being opened.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **Already reported and tracked** in `ref/tracker/advisories/02-outside-threat-model-worth-fixing/30-MEDIUM-UPSTREAM-qemu-lsi-unplug-uaf-xen-pt-and-qubes-gui-stubdom.md` (`ADV:30`, Finding 6), `audit/phase2/stubdom-virt.md` (F6), `audit/tcb/linux-xen-vchan-qemu-tcb.md` (line 223), and `work/EXP-U16/covered-clean.md` (`QSTUB-08`).

- **Comparison with `r44`:**
  - **Same vulnerable code in `r44`:** `/srv/lanes/qubeswave/trees/r44/qubes-vmm-xen-stubdom-linux/qemu/patches/0017-IGD-improve-legacy-vbios-handling.patch` is functionally identical (lines 73-112 contain the same `get_sysfs_vgabios()` host-BDF call, `MAP_ANONYMOUS | MAP_PRIVATE` `mmap()`, and second `memory_region_init_ram(&s->dev.rom, ...)` after `0016`'s `memory_region_unref(&dev->rom)`; the only diff vs `r43` is renaming `cpu_physical_memory_rw(..., 1)` to `physical_memory_write(...)` for QEMU 11.1.3).

- **Cross-repo variant check (`qubesidx.py`):**
  - Ran `qubesidx.py similar r43:qubes-vmm-xen-stubdom-linux/qemu/patches/0017-IGD-improve-legacy-vbios-handling.patch:<patch:hw/xen/xen_pt_graphics.c>` and `qubesidx.py query --tree all -k 8 "memory_region_init_ram memory_region_unref mmap MAP_ANONYMOUS dev mem vbios PCI ROM"`.
  - Checked hits:
    - `r44:qubes-vmm-xen-stubdom-linux/qemu/patches/0017-IGD-improve-legacy-vbios-handling.patch:<patch:hw/xen/xen_pt_graphics.c>` (lines 58-136): confirmed same bug in `r44`.
    - `r43:qubes-vmm-xen-stubdom-linux/qemu/patches/0006-Do-not-access-dev-mem-in-MSI-X-PCI-passthrough-on-Xe.patch`: checked; explicitly removes `/dev/mem` usage in MSI-X handling for stubdom compatibility, no `MAP_ANONYMOUS` or `memory_region_unref` misuse.
    - `r43:qubes-vmm-xen-stubdom-linux/qemu/patches/0016-IGD-fix-undefined-behaviour.patch`: checked; holds the paired `memory_region_unref(&dev->rom)` root cause.
    - `r43:qubes-vmm-xen-stubdom-linux/qemu/patches/power_mgmt.patch` and `0020-Add-stubdom-xengt-support.patch`: checked; no `MemoryRegion` lifecycle or `/dev/mem` code.

- **Confidence:** `low` — the QOM double-init/refcount defect (with `0016`), `MAP_ANONYMOUS` zero-copy bug, and host-vs-local BDF mismatch are clearly present in source, rated `low` security confidence because the path is disabled under Qubes OS defaults (opt-in IGD passthrough only), driven by dom0 PCI realize/unrealize rather than an untrusted guest, confined to that qube's own stubdomain, and already recorded in `ADV:30` / F6.
