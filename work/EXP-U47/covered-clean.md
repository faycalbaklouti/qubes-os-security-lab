# EXP-U47: surfaces audited that held up

## 1. Source review: paths checked and found clean, or covered elsewhere

Code read in the patched trees: QEMU 9.0.2 + Qubes `release4.3` queue (`45b6b8687b08`), QEMU 11.1.3 +
Qubes `main` queue (`33cfacfd50a1`) and upstream master `20c0565dea`.

| Area | What was checked | Result |
|---|---|---|
| `xen-platform` IDE unplug (`hw/i386/xen/xen_platform.c` `ide_dev_unplug()`, all three trees) | After the guest unplugs IDE disks, the `ide-hd` device is unparented but `IDEBus.master`/`slave` still point at it (`hw/ide/ide-dev.c` has no unrealize hook). The only readers are `ide_identify()` (`hw/ide/core.c:132` in 9.0.2) and `ide_issue_trim()` (`core.c:518`). Both run only for a drive with a block backend: `cmd_identify()` and the DMA/TRIM commands check `s->blk` first, and the unplug sets `idebus->ifs[unit].blk = NULL` before it unparents the device. | clean: the stale pointers are never read after an unplug. The `xenplat` fuzz target exercises the same paths dynamically. |
| `xen-platform` I/O handlers, 11.1.3 and master | Same handlers as 9.0.2 (EXP-U20 reviewed those, `covered-clean.md` section 2); 11.1.3 and master differ only in includes and, on master, `.secure = true` on the device type. | clean |
| Qubes patch 0005 (`xen_pt_pci_write_config()` save-back) | Besides the undefined `1 << 32` already reported in `qubes-issues#11403`, the same loop (a) counts emulated bytes from the start of the dword while it walks from the access address, so registers at dword offsets 2 and 3 are never written back, and (b) writes back `val` after the handlers merged host bits into it, so COMMAND's I/O and memory enable bits read back as the host's. (b) is in #11403; (a) is fixed by the same patch (T6-live `pt5.diff`). All three stay inside the 4096-byte config array of `xen-pci-passthrough` devices (always `QEMU_PCI_CAP_EXPRESS`), so `pci_default_write_config()`'s bound assert cannot fire. | functional only, covered by #11403; no memory-safety effect |
| Qubes patch 0007 ("Conditionally disable MSI-X cap") | Its code is inside `#ifdef CONFIG_STUBDOM`, and nothing defines `CONFIG_STUBDOM`: not `Makefile.stubdom` (its extra CFLAGS are `-DXEN_PT_LOGGING_ENABLED=1` plus include paths) and not QEMU's generated `config-host.h` (checked in all three fuzz builds, 0 matches). The MSI-X capability is therefore never hidden. | dead code; no effect on R4.3 (Xen 4.19) or R4.4, whose Xen reports `XENFEAT_dm_msix_all_writes`, so patch 0006 never needs `/dev/mem`. Tracker note only. |
| MSI-X table emulation (`pci_msix_read()`/`pci_msix_write()`, `xen_pt_msi.c`) | Writes bound `entry_nr` by `total_entries`; reads past the table go to the PBA branch, which returns `0xffffffff` in the stubdomain (patch 0006, no `/dev/mem` mapping); `.valid.min_access_size = 4` plus `.accepts` (aligned only) keep the `offset % 4` asserts unreachable. | clean |
| MSI-X BIR in `xen_pt_msix_init()` (11.1.3, master) | `bar_index = table_off & 7` indexes `io_regions[]` and `bar[]` without a bound check. The value comes from the host device's read-only MSI-X capability during realize. | not guest-reachable; same as advisory 30's QSTUB-04 (refuted as guest-reachable). The tracker's `11326d` adds the check on 9.0.2. |
| `xen_pt` VPD and hardwired capability groups (`xen_pt_emu_reg_grps[]`) | Audited the remaining groups not present on our captured xHCI/X550 devices: VPD (`0x08`) emulates only `PCI_CAP_LIST_NEXT` and 2-byte `PCI_VPD_ADDR` via `xen_pt_word_reg_read`/`write`; AGP, SLOTID, PCI-X, SHPC, SSVID and AGP3 are `XEN_PT_GRP_TYPE_HARDWIRED` (return 0, drop writes). | clean |
| `lsi53c895a` unplug from SCRIPTS (QSTUB-02) | not clean: reproduced, see `SUMMARY.md` and `proof-for-publish/qstub02-lsi53c895a-unplug-uaf/`. | already published as advisory 30 / QSTUB-02 |
| `xen_pt` config register alignment and `rc < 0` error returns (`xen_pt.c`, `xen_pt_config_init.c`) | Checked every `XenPTRegInfo` table: all 4-byte registers sit at 4-byte-aligned offsets and all 2-byte registers at 2-byte-aligned offsets, so `ptr_val = (uint8_t *)&val + (real_offset & 3)` never overflows `uint32_t val`. Checked every `return -1` in read/write callbacks: `xen_pt_msgctrl_reg_write()` keeps `PCI_MSI_FLAGS_64BIT` and `MASKBIT` in `ro_mask` (`0x018e`), and `xen_pt_bar_reg_write()` only runs on `PCI_BASE_ADDRESS_0..5`, so no guest write can reach `xen_shutdown_fatal_error()`. | clean |
| `xen_pt` ACPI PCI hot-unplug teardown (`xen_pt_destroy()`, `xen_pt_msix_delete()`, `qom/object.c`) | On 11.1.3 and master, `xen_pt_msix_delete()` drops `object_unparent(&msix->mmio)`, but `object_finalize()` runs `object_property_del_all()` before `object_deinit()`, so `&msix->mmio` is unparented before `g_free(s->msix)`. Tested dynamically with MSI enable/disable, MSI-X enable, and ACPI eject (`0xae08`) on `r43`, `r43f2`, `main2`, and `master` under ASan/UBSan: clean on all four. | clean |
| Qubes IGD passthrough patches (`0016`, `0017`, `0018`, `0021`) | `0016` fixes an uninitialized ROM size bug; `0017`'s `MAP_ANONYMOUS` on `/dev/mem` and `rom->pcioffset` truncation are already covered in advisory 30 (`QSTUB-08`); `0018` removes `xc_domain_iomem_permission()` from stubdom; `0021` adds `PCI_CLASS_DISPLAY_OTHER` to `is_igd_vga_passthrough()`. | covered by advisory 30 (`QSTUB-08`) / clean |
| EXP-U20 open item 3: IDE shared `bus->dma->aiocb` across units 0 and 1 (`hw/ide/core.c`) | `ide_sector_start_dma()` sets `DRQ_STAT` on unit 0 and leaves it set until `eot:` or `ide_dma_error()` clears `aiocb`. `ide_ioport_write()` (`core.c:1322`) drops all register writes except `reg_num == 7` while `BUSY_STAT\|DRQ_STAT` is set, so a guest cannot select unit 1 (`reg_num == 6`) while unit 0's DMA is in flight; `ide_bus_exec_cmd()` (`core.c:2210`) drops all commands except `WIN_DEVICE_RESET` on `IDE_CD`, which cancels DMA synchronously (`cmd_device_reset()` `core.c:1467`). | clean (cannot switch units while DMA is active) |

## 2. Fuzzing: what ran and what held up

Harness: QEMU's `generic-fuzz` target with EXP-U47's test-only changes (`harness/expu47_harness.py`):
fork-per-input mode for targets that unplug devices, a watchdog that turns hangs into stack traces
(libFuzzer's `-timeout` never fires inside QEMU), Xen hypercall stand-ins (`harness/expu47_xen_stubs.c`),
a `xen-platform` realize switch, and a fake host PCI device served from configuration space captured
on perf3bm (`fakedev/`, xHCI `00:14.0` and Intel X550 `03:00.0`). One job per core, `-timeout=25`,
`-rss_limit_mb=3072`, ASan + UBSan, clang 18.1.3. Builds: `r43f2` = QEMU 9.0.2 + Qubes `release4.3`
queue + the tracker's QEMU fixes + EXP-U20 finding-02 patches + T6-live's Patch0005 fix; `main2` =
QEMU 11.1.3 + Qubes `main` queue + finding-02 + Patch0005 fix; `master` = upstream `20c0565dea`.
Hosts: wave 1 on aws2 (8 cores, KSM on), waves 2 and 3 on aws4 (cores 24-31, KSM on). Every row
in `campaign-stats.md`. No crash in a limited campaign is negative evidence, not proof.

### IDE rerun (the hole EXP-U20 left)

EXP-U20's IDE jobs all stopped early on finding-02's hang. With finding-02's patches every IDE job
ran its full budget, with no hang and no timeout:

| Target | Build | EXP-U20 fuzz time / executions | EXP-U47 fuzz time / executions | Result |
|---|---|---|---|---|
| `ide-hd` | 9.0.2 (+ fixes) | 23 min / 1.34 M (r43fix), hang | 75 min / 3.90 M, ended normally | 5 aborts, all finding-01 (new) |
| `ide-hd` | 11.1.3 | 3.6 min / 0.11 M, hang | 76 min / 2.19 M, ended normally | clean |
| `ide-cd` | 9.0.2 (+ fixes) | 6.5 min / 0.39 M, hang | 60 min / 3.20 M, ended normally | clean |
| `ide-cd` | 11.1.3 | 16 min / 0.45 M, hang | 61 min / 1.80 M, ended normally | clean |
| `default-all` | 9.0.2 (+ fixes) | 60 min / 0.87 M | 60 min / 0.97 M | clean (EXP-U20's 5 fuzzer-only asserts are gone with the harness's unplug liveness check) |
| `default-all` | 11.1.3 | 61 min / 0.47 M | 61 min / 0.53 M | clean |

libFuzzer's `cov` figures are not comparable between the two campaigns (different harness builds
and instrumentation; EXP-U20's own `ide-hd` values for one build range from 3,426 to 10,166), so the
comparison is executions, fuzzing time and how each job ended.

Not reached by the IDE jobs and so not covered: real block-device latency (the disks are `null-co`),
and the IDE CD-ROM with a medium change.

### xen-pci-passthrough (`hw/xen/xen_pt*.c`)

Configuration-space reads and writes through every emulated register group the two captured devices
have (header, BARs, expansion ROM, PM, MSI 64-bit with mask, MSI-X with table and PBA, PCIe), BAR
remapping, MSI and MSI-X setup and update, and ACPI hot-unplug of the device. Functions reached
(from `NEW_FUNC` lines): `xen_pt_pci_read_config`/`write_config`, every `xen_pt_*_reg_read`/`write`,
`xen_pt_cmd_reg_write`, `xen_pt_bar_reg_write`, `xen_pt_exp_rom_bar_reg_write`,
`xen_pt_msgctrl_reg_write`, `xen_pt_msgaddr32/64_reg_write`, `xen_pt_msgdata_reg_write`,
`xen_pt_mask_reg_write`, `xen_pt_msixctrl_reg_write`, `xen_pt_msi_setup/update/disable`,
`xen_pt_msix_update(_one, _remap)`, `pci_msix_read`/`write`/`accepts`, `xen_pt_region_add/del/update`,
`xen_pt_check_bar_overlap`. Jobs: xHCI, X550 and X550 with `permissive=on,power_mgmt=on`, on both
`r43f2` and `main2` (75 min each in wave 2, the X550 jobs continued in wave 3). Result: no ASan,
UBSan or assertion report. The Patch0005 functional issue (qubes-issues#11403) is fixed in both
builds by T6-live's patch, so the fuzzer ran past it.

Live confirmation on perf3bm (T6-live's method) was not needed: there was no result to confirm.

### xen-platform (`hw/i386/xen/xen_platform.c`)

The fixed I/O port block (`platform_fixed_ioport_*`, including the unplug port `0x10` and the
`UNPLUG_*` bits for IDE, AUX IDE, NICs and SCSI), the PCI I/O BAR (`xen_platform_ioport_*`) and
MMIO BAR, with every device class the unplug removes present (three `ide-hd`, `ide-cd`, `rtl8139`,
`lsi53c895a` + `scsi-hd`). Jobs on `r43f2`, `main2` and `master` (75 min each in wave 2 or wave 1,
plus 60 min in wave 3 for `r43f2` and `main2`). Result: no report. The stale `IDEBus.master` pointer
after an IDE unplug is never read (section 1).

### lsi53c895a with unplug (QSTUB-02)

Jobs `lsi-unplug` on `master` (75 min, wave 1, plus 60 min, wave 3), `main2` and `r43f2` (60 min
each, wave 3), with `lsi53c895a`, the `xen-platform` unplug port and the ACPI hot-plug eject register
in the I/O set, fork per input. The fuzzer reached `lsi_scsi_exit`, `acpi_pcihp_eject_slot` and
`unplug_disks` but did not produce the SCRIPTS-driven unplug (that needs a SCRIPTS memory move whose
destination is the unplug port). QSTUB-02 itself was reproduced with a hand-written qtest instead; see
`SUMMARY.md` and `proof-for-publish/qstub02-lsi53c895a-unplug-uaf/`.
