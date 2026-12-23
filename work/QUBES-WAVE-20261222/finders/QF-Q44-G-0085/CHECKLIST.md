# Bug-Class Sweep Checklist: Q44-G-0085

Chunk: `Q44-G-0085` (`r44`, class `G`, 80 lines, 1 function/block)
File: `qubes-vmm-xen-stubdom-linux/qemu/patches/seabios-svgamodes-Add-all-HD-and-QXGA-resolutions.patch:1-80`
Target patched file: `roms/seabios/vgasrc/svgamodes.c` (lines 7-80 of patch, unified diff hunk `@@ -100,5 +100,71 @@`)
Comparison with `r43`: byte-for-byte identical (`diff -u` exit 0; `r43-delta.tsv:178`).

Build and execution context verified:
- Applied at stubdom build time via quilt (`qubes-vmm-xen-stubdom-linux/qemu/patches/series:18`, `Makefile.stubdom:191-196`).
- Compiled into `vgabios-stdvga.bin` (`Makefile.stubdom:291`: `$(MAKE) $(MAKE_PARALLEL) -C build/qemu/roms seavgabios-{cirrus,stdvga}`).
- Packaged into the stubdom initramfs at `/share/qemu/vgabios-stdvga.bin` (`rootfs/gen:79`), which QEMU loads as a PCI option ROM into the HVM guest's address space.
- Executed exclusively inside the HVM guest (real-mode/VBE INT 10h BIOS code running on the guest vCPU), never inside the stubdomain QEMU process, dom0, or GuiVM.

## Second Whole-Chunk Sweep by Bug Class

### (a) C memory & integer safety
- Checked: `seabios-svgamodes-Add-all-HD-and-QXGA-resolutions.patch:1-80` (all 60 added `struct generic_svga_mode` initializers in `svga_modes[]` and context lines 10-13, 79-80).
- Findings (security): None across any Qubes OS trust boundary. The patch contains only static compile-time array initializers (`{ mode, { MM_DIRECT, width, height, depth, 8, 16, SEG_GRAPH } }`) and leaves `svga_mcount = ARRAY_SIZE(svga_modes)` untouched at line 80.
- Non-security intra-guest defects noted:
  1. `patch:50` (`{ 0x1cb, { MM_DIRECT, 17280, 4320, 32, 8, 16, SEG_GRAPH } }`): `width * (bpp / 8) = 17280 * 4 = 69120`, which exceeds 16-bit unsigned `u16` (`65535`) used for VBE `bytes_per_scanline` (`69120 mod 65536 = 3584`), and requires ~284.77 MiB of framebuffer (exceeding default QEMU stdvga VRAM of 16 MiB and `VBE_DISPI_MAX_XRES` of 16000). Modes `0x1c9` (`patch:48`) and `0x1ca` (`patch:49`) also have `width = 17280 > 16000` and framebuffer sizes 142.38 MiB and 213.57 MiB. However, SeaBIOS filters modes against reported Bochs VBE VRAM/hardware capabilities at boot, and even if selected or written directly to VBE I/O ports by a malicious guest, the guest already controls those ports directly without needing any ROM entry. QEMU's `stdvga` validates VBE writes independently, and `qubes-gui-daemon` clamps window dimensions to `MAX_WINDOW_WIDTH=16384` and `MAX_WINDOW_HEIGHT=6144` (`qubes-gui-common/include/qubes-gui-protocol.h:119-120`, `qubes-gui-daemon/gui-daemon/xside.c:2176,2416,3271`).
  2. `patch:18-23`: Duplicate VBE mode numbers `0x1a2`, `0x1a3`, `0x1a4` are assigned to both `1280x1080` (`patch:18-20`) and `2048x1080` (`patch:21-23`), making the second set unreachable by linear mode-number lookup and leaving a gap from `0x1b9` (`patch:44`) to `0x1c6` (`patch:45`). This is a purely intra-guest functional bug (missing 2048x1080 VBE modes).

### (b) Shared memory & double-fetch
- Checked: `seabios-svgamodes-Add-all-HD-and-QXGA-resolutions.patch:1-80`.
- Result: Clean. No vchan, Xen grant ring, X11 SHM, QubesDB, XenStore, or concurrent memory access code exists in this patch. The ROM table is read-only static data mapped into guest firmware space.

### (c) Path, filename & filesystem safety
- Checked: `seabios-svgamodes-Add-all-HD-and-QXGA-resolutions.patch:7-8` (`--- a/roms/seabios/vgasrc/svgamodes.c`, `+++ b/roms/seabios/vgasrc/svgamodes.c`), `qemu/patches/series:18`, `rootfs/gen:79`.
- Result: Clean. Standard relative quilt patch path with no traversal, symlinks, or runtime filesystem access.

### (d) Protocol framing & escaping
- Checked: `seabios-svgamodes-Add-all-HD-and-QXGA-resolutions.patch:1-80`.
- Result: Clean. No protocol parser, serializer, escaping logic, or IPC framing exists in this patch. Cross-domain GUI framing happens separately in `qubes-gui-daemon` / `qubes-gui-agent-xen-hvm-stubdom`.

### (e) Command & option injection (Shell/C/Python)
- Checked: `seabios-svgamodes-Add-all-HD-and-QXGA-resolutions.patch:1-80` and its build integration in `Makefile.stubdom:191-196,291` and `rootfs/gen:79`.
- Result: Clean. Pure C struct initializer data; no shell commands, `system()`/`popen()`, format strings, or dynamic option handling.

### (f) Policy, authorization & state machine
- Checked: `seabios-svgamodes-Add-all-HD-and-QXGA-resolutions.patch:1-80`.
- Result: Clean. No qrexec policy, `qubesd` admin API, privilege check, or cross-domain state machine. The only state-table anomaly (duplicate mode IDs `0x1a2`-`0x1a4` at `patch:18-23`) affects only guest-internal VBE mode enumeration.

### (g) Network & firewall
- Checked: `seabios-svgamodes-Add-all-HD-and-QXGA-resolutions.patch:1-80`.
- Result: Clean (not applicable). No networking, routing, nftables/iptables, DNS, or proxy logic.

### (h) Error paths & resource exhaustion
- Checked: `seabios-svgamodes-Add-all-HD-and-QXGA-resolutions.patch:1-80`, `qemu/patches/0004-QubesGUI-display-options.patch:21-33,145-177`, `qubes-core-admin/templates/libvirt/xen.xml:231-247`.
- Result: Clean for cross-boundary DoS. Adding 60 `struct generic_svga_mode` entries adds ~600 bytes to the static SeaBIOS VGA option ROM (`vgabios-stdvga.bin`), which is bounded at build time and fits well inside the option ROM image. Guest-triggered resolution changes do not gain any new capability from the ROM table over direct guest I/O writes to Bochs VBE registers; any oversized framebuffer allocation is bounded by QEMU's emulated VRAM size and `qubes-gui-daemon`'s `MAX_WINDOW_WIDTH`/`MAX_WINDOW_HEIGHT`.

### (i) Historical QSB & duplicate check
- Checked: `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs`, `/srv/lanes/qubeswave/ref/tracker/`.
- Findings:
  - `history.tsv:187` (`ADV:46-MEDIUM-qemu-902-stubdom-stdvga-cve-ide-uas-xhci-and-scsi-hardening`) covers QEMU 9.0.2 `stdvga` emulation bugs in the stubdomain itself (host/stubdom-side device emulation), not SeaBIOS `svgamodes.c`.
  - `history.tsv:237` / `history.tsv:286` (`ADV:05-LOW-seabios-cbfs-payloads-run-unmeasured`) covers coreboot/SeaBIOS host firmware TPM measurement, unrelated to guest `vgabios-stdvga.bin`.
  - `history.tsv:246` (`ADV:RETRACTED-00b-CRITICAL-qemu-stubdom-vram-overflow-and-mapcache-uaf`) was retracted on 2 Dec 2026 and concerned QEMU VRAM/mapcache, not `svgamodes.c`.
  - No QSB in `ref/qubes-secpack/QSBs` or tracker advisory covers `seabios-svgamodes-Add-all-HD-and-QXGA-resolutions.patch` or `svgamodes.c`.
  - Cross-repo `qubesidx.py` checks (`callers`, `callees`, `similar`, `query`) returned zero direct callers/callees in Qubes repos (upstream QEMU submodule `roms/seabios` is extracted from tarball at build time) and no sibling SeaBIOS mode-table patches in `r44` or `r43`.
