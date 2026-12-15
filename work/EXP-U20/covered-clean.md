# EXP-U20: surfaces checked that held up (or are not reachable)

Scope: the QEMU device models a Qubes OS 4.3.2 HVM gets from its Linux stubdomain
(`xen-hvm-stubdom-linux` 4.3.4, QEMU 9.0.2 + 21 Qubes patches) and the `main` branch
(4.4.0, QEMU 11.1.3 + 19 Qubes patches). The device list and how it was confirmed live are in
`devset/DEVICE-SET.md`. Campaign numbers per target are in `SUMMARY.md` and `campaign-stats.md`.

## 1. Devices that exist in QEMU but cannot be reached by a guest

| Device | Why not reachable | Evidence |
|---|---|---|
| `mc146818rtc`, `hpet`, `ioapic` (and the PIT/PIC) in the `xenfv` machine | Xen emulates these in the hypervisor for HVM guests, so guest accesses never reach the ioreq server (QEMU). They were left out of every fuzz target. | `devset/live-perf3bm/v1-hvm-default/hmp-info_qtree.txt` lists them; Xen 4.19 `xen/arch/x86/hvm/{rtc,hpet,vioapic,i8254,vpic}.c` handle them |
| `lsi53c895a` + read-only `scsi-hd` on HVMs that boot the dom0-provided kernel (default `sys-net`, `sys-usb`) | The kernel unplugs them through `xen-platform` port 0x10 at the start of boot, before any guest code that an attacker could control runs; unplugged devices are destroyed (`object_unparent`) and a reboot destroys the domain (`on_reboot=destroy`) | `devset/live-perf3bm/v4-appvm-hvm-kernel/dm-argv.txt` has `-device lsi53c895a`; the v4 `hmp-info_qtree.txt` has no `lsi53c895a`, `scsi-hd`, `rtl8139` or `ide-hd`. The `lsi-scsi` target was still fuzzed for StandaloneVM HVMs with read-only disks. |
| `xen_pt` (PCI passthrough) | needs real Xen and a real device; covered by `qubes-issues#11403` and lane EXP-U16 | not fuzzed |

## 2. Source review of code the fuzzer cannot run

- `hw/i386/xen/xen_platform.c` (QEMU 9.0.2 as shipped; realize needs Xen, so it cannot run
  under qtest). Guest-facing handlers: the debug log port (`log_writeb()`, lines 80-90) keeps
  `log_buffer_off` below `sizeof(log_buffer) - 1` and terminates the string before tracing; the
  unplug handlers (`platform_fixed_ioport_writew()` case 0, lines 265-283, and the SUSE/VMDP
  aliases in `xen_platform_ioport_writeb()`, lines 442-480) only remove `ide-hd` devices
  (`ide_dev_unplug()`, lines 177-215, which drains and flushes the block backend before
  detaching it, so CD-ROMs stay), unparent SCSI-class and network-class PCI devices except
  passthrough ones, and are idempotent (a second unplug finds nothing to remove). The reentrant
  case where an `lsi53c895a` SCRIPTS transfer writes the unplug port is already published as
  advisory 30 (`QSTUB-02`). Nothing new found.
- Qubes GUI surface allocation (`ui/console.c:519-520` after Qubes patch `0004`, and
  `qubesgui_alloc_surface_data()` in `qubes-gui-agent-xen-hvm-stubdom` `397b35c`): the page count
  is computed in `int` as `width * height * 4`. The largest surface a guest can request is bounded
  by `vbe_fixup_regs()` (`hw/display/vga.c:556`, limit checks at lines 588-606: x resolution at most `VBE_DISPI_MAX_XRES`
  16000, virtual width at most 16000, y resolution limited so that a frame fits in the 16 MiB VRAM),
  by VGA CRTC register widths for legacy modes, and by Cirrus' 8 MiB; the worst case
  (16000 x 12000 x 4 = 768,000,000) stays below `INT_MAX`, so the arithmetic cannot overflow. A
  failed allocation hits `assert(data != NULL)`, which only stops the attacking qube's own
  stubdomain. The missing unshare of old surfaces on R4.3 is already published (advisory 38).
- Upstream `b1cf266c82` ("stdvga: fix screen blanking", memory corruption when the display surface
  shares VGA VRAM) is not in QEMU 9.0.2, but it cannot happen in Qubes: Qubes patch `0004` sets
  `share_surface = false` unconditionally (`hw/display/vga.c:1620`).

## 3. Upstream fixes after the shipped versions that touch the device set

Commits in upstream QEMU (`gitlab.com/qemu-project/qemu`, master `20c0565dea`, v11.2.0-rc4,
2026-12-11) after v9.0.2 (Qubes R4.3) or v11.1.3 (Qubes `main`) that touch the confirmed device
set and carry `Cc: qemu-stable`, `Fixes:`, `Resolves:` or a CVE tag were compared with the fixes
already published in the tracker (advisories 30, 38 and 46 and their patch sets). Full lists:
`logs/upstream-fixgap.txt`, `logs/fixgap2.txt`, `logs/fixgap3.txt`.

| Upstream commit | Device | Status for Qubes |
|---|---|---|
| `911788a279` EHCI `get_dwords()` failures in async writeback | `usb-ehci` (all HVMs) | covered by tracker p3 `0007` (advisory 46) |
| `35164929cf` VGA OOB writes after external surface resize | `VGA` (all HVMs) | covered by tracker p3 `0003` (advisory 46) |
| `418396be80`, `95687639e6` VGA text-mode / panning OOB | `VGA` | covered by tracker p3 `0002`, `0001` |
| `a525551d86`, `68809288c7` USB core parameter transfers | USB core | covered by tracker p3 `0005` |
| `9b899ddb27`, `443e024106`, `6c712a86f6`, `095c08a7ba` IDE | `piix3-ide` | covered by tracker p3 `0011`, `0019` and advisory 38 |
| `4ffa12178c` / stable `522408e194` rtl8139 DMA to non-RAM (CVE-2026-128868) | `rtl8139` | covered by advisory 38 (s2 `05`); upstream trigger needs Q35 PCIe hotplug, no i440FX/`xenfv` trigger |
| `f448e6d9cf`, `a01344d9d7`, `b1e73b2ddb` short-packet padding | net core | covered by p3 `0015` and advisory 38 |
| `e1b7f5e2a6`, `59cb510910`, `a86338565c`, `322894eed3` usb-host | `usb-host` (opt-in) | covered by p3 `0007` / advisory 38 |
| `d149a11c6c`, `d30254aec9` scsi-disk MODE SELECT / WRITE SAME | `scsi-hd` (unplugged by default) | covered by p3 `0010` |
| `aca4967567`, `92abc3c51e`, `f91b0544fe`, `cfa70f3a82`, `4daeaa2fe0`, `5257259428`, `45684127cd`, `12d8ee9d53` xHCI | `nec-usb-xhci` (opt-in) | covered by p3 `0006` / s2 `04` / advisory 38 |
| `27d14251b9`, `aefeecb413` Cirrus packed-24 colour expansion | `cirrus-vga` (opt-in) | covered by p3 `0012` |
| `c257745248` intel-hda DMA restricted to memory | `intel-hda` (opt-in) | covered by advisory 38 |
| `a67cc2d476`, `ea3ce90aaa` i8257 group-disable bit / RWAMB mask read | `i8257` (all HVMs) | functional correctness only (register semantics), no memory-safety effect |
| `d00567f7fb` floppy READ ID selects the named drive | `isa-fdc` (no drives in Qubes) | functional only |
| `0846740652` PS/2 mouse answers unknown commands with resend | `ps2-mouse` | functional only |
| `1ec51a500b` USB transfer direction must match the endpoint | USB core via xHCI | the leaking sinks named upstream (`usb-uas`, `usb-mtp`) are never created by Qubes; only reachable with the opt-in full stubdomain |
| `fb0331402b`, `ab46596975` usb-host stale state / retry count | `usb-host` (opt-in, `qvm-usb`) | needs a device to be re-opened; contained in the stubdomain |
| `735d540467` / `8b60473224` xHCI unreadable DCBAA entry | `nec-usb-xhci` (opt-in) | QEMU writes the slot context to guest address 0 (guest's own memory); correctness fix |
| `b1cf266c82` stdvga blanking with shared surface | `VGA` | not applicable to Qubes (`share_surface = false`, see section 2) |
| `f2a3eb6bcf` / stable `7b52779a50` ATAPI read past LBA 2^31 | `ide-cd` (opt-in) | needs a CD medium larger than 4 TiB, which dom0 chooses; not guest-controlled |

`main` (QEMU 11.1.3) is one stable release behind v11.1.4 (tagged 2026-11-28), whose device fixes are
`522408e194`, `301fe35972`, `7b52779a50`, `735d540467`, `27775ff442` and two PCI/SR-IOV
registration fixes; none of them has a Qubes trigger beyond what is noted above.

## 4. Fuzzing: devices that produced no new bug

Each row is one fuzz target; `devset/DEVICE-SET.md` maps targets to devices and
`campaign/scripts/targets.sh` has the exact QEMU arguments. "Time" is fuzzing time up to the job's
last libFuzzer stats line, and "executions" is libFuzzer's own count (`campaign-stats.md`, built
from `campaign/jobs/*/*/fuzz.log` by `campaign/scripts/campaign-stats.py`). No crash in a limited
campaign is negative evidence, not proof: it says these inputs found nothing in this time.

| Device(s) | Time per build | Executions | Result |
|---|---|---|---|
| `VGA` (std VGA, Bochs VBE, EDID), with display refreshes | r43fix 75 min, main 76 min, release4.3 60 min | 2.37 M, 1.27 M, 1.50 M | no crash. release4.3 hit 72 out-of-memory reports: the R4.3 surface leak already published as advisory 38, gone on r43fix and main |
| `cirrus-vga` (opt-in) | r43fix 75 min, main 75 min | 2.87 M, 1.57 M | no crash |
| `usb-ehci` + `usb-tablet` | r43fix 76 min, main 76 min | 3.84 M, 1.59 M | finding-01 only |
| PC platform: `isa-fdc` (no drives), 2x `i8257`, `i8042` + PS/2, fw_cfg I/O ports and DMA interface, `port92`, `PIIX4_PM` (ACPI, SMBus), PIIX3 reset control, `piix3-ide` controller registers | r43fix 75 min, main 75 min | 4.20 M, 1.77 M | no crash |
| `rtl8139` | r43fix 77 min, main 75 min | 2.84 M, 1.40 M | no crash |
| `intel-hda` + `hda-duplex` (opt-in audio) | r43fix 75 min, main 75 min | 3.97 M, 1.92 M | no crash |
| `nec-usb-xhci` + `usb-tablet` + `usb-storage` as stand-ins for `usb-host` (opt-in full stubdomain) | r43fix 75 min, main 75 min | 3.78 M, 1.70 M | no crash |
| `lsi53c895a` + read-only `scsi-hd` | r43fix 60 min, main 61 min | 0.93 M, 0.71 M | no crash. 9 timeouts on r43fix are slow inputs (SCRIPTS memory moves over the fuzzer's sparse memory under ASan, bounded by `LSI_MAX_INSN`), not hangs |
| every default device at once (`default-all`) | r43fix 60 min, main 61 min | 0.87 M, 0.47 M | no QEMU crash. 5 assertions on r43fix are in the fuzzer itself (`generic_fuzz.c` keeps a PCI device that an ACPI hot-unplug removed) |
| `piix3-ide` + `ide-hd` / `ide-cd` | ide-hd: r43fix 23 min, main 3.6 min, release4.3 11 min; ide-cd: r43fix 6.5 min, main 16 min | 1.34 M, 0.11 M, 0.60 M; 0.39 M, 0.45 M | finding-02's hang stopped every one of these jobs early. Their other crashes are already published IDE bugs (advisory 46 / tracker p3-qemu-902 0011 and 0018, s2 05; see `SUMMARY.md`). **IDE coverage is thin; a re-run on a build with finding-02's fix is still open.** |

Limits of the harness: `xenfv` needs Xen, so the targets use the `pc` machine that `xenfv` is built
on (i440FX/PIIX3); the devices Xen emulates itself were left out (section 1); `usb-host` is
replaced by emulated USB devices; `xen-platform` and `xen_pt` were not fuzzed (section 2 and lane
EXP-U16). The Qubes GUI backend is a test stand-in with the same size arithmetic
(`campaign/scripts/build.sh`).
