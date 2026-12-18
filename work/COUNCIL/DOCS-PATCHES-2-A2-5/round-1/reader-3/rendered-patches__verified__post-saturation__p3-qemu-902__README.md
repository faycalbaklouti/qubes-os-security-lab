# QEMU 9.0.2 stubdomain: 20 patches for graphics, disk and USB emulation (`p3-qemu-902`)

An HVM qube can crash or corrupt its own QEMU stubdomain through devices that Qubes creates by default. The 20 patches for R4.3's QEMU `9.0.2` are mostly upstream backports, with 55 `Upstream:` trailers. They fix guest-triggered corruption of the stubdomain's heap and grant surface: `std VGA` (`CVE-2026-17516` / `CVE-2026-77913`), `lsi53c895a` (`0009`) and `scsi-disk` (`0010`). They also fix the stale BMDMA callback of `piix3-ide` (`0018`), `usb-uas` (`0008`), xHCI and SCSI.

None meet the Qubes security bulletin criteria; see [`46-MEDIUM`](../../../../advisories/02-outside-threat-model-worth-fixing/46-MEDIUM-qemu-902-stubdom-stdvga-cve-ide-uas-xhci-and-scsi-hardening.md). Every HVM runs its QEMU `9.0.2` device model inside its own Linux stubdomain (`<vmname>-dm`), and no escape to dom0, the GUI daemon, a net qube or another qube was demonstrated. Compromising the stubdomain of a qube with PCI devices does expose its `XSM_DM_PRIV`, DMOP, `pciback` and QMP surface.

Default HVM devices: `VGA`, `piix3-ide`, `usb-ehci` / `usb-tablet`, and `lsi53c895a` / `scsi-hd` for the read-only `xvdd`. A live check of `sys-net`'s `dm-argv` confirmed this. Linux HVMs unplug them at boot. They stay active on HVMs that don't.

## The patches

| Patch | What it fixes |
|---|---|
| [0001](0001-hw-display-vga-fix-panning_buf-OOB-after-text-graphi.patch) | VGA: an out-of-bounds heap write after switching between text and graphics modes (`CVE-2026-17516`) |
| [0002](0002-hw-display-vga-fix-text-mode-OOB-write-after-a-graph.patch) | VGA: text mode writes past the Qubes GUI surface after a graphics-mode resize (`CVE-2026-77913`) |
| [0003](0003-hw-display-vga-check-surface-size-before-drawing-gra.patch) | VGA: check the surface size before drawing graphics or blanking (`CVE-2026-97889`) |
| [0004](0004-ui-console-hw-display-vga-handle-Qubes-GUI-surface-a.patch) | Qubes GUI: if surface allocation fails, QEMU keeps the old surface and skips drawing instead of aborting |
| [0005](0005-hw-usb-core-avoid-assert-in-do_parameter-when-setup_.patch) | USB core, through xHCI only: a malformed control request trips an assertion |
| [0006](0006-hw-usb-hcd-xhci-check-sgl-error-modulo-MSI-vector-va.patch) | xHCI: scatter-list errors, MSI vectors out of range, the device-context table read and cancelled packets |
| [0007](0007-hw-usb-hcd-ehci-host-libusb-check-EHCI-DMA-errors-an.patch) | EHCI and USB pass-through: DMA errors and the interface number; a failed descriptor read no longer aborts QEMU |
| [0008](0008-hw-usb-dev-uas-fix-heap-OOB-in-command-task-mgmt-IUs.patch) | `usb-uas`: heap out-of-bounds reads and writes through bad tags in command and task-management requests |
| [0009](0009-hw-scsi-lsi53c895a-fix-cancelled-request-UAF-in-MSGO.patch) | `lsi53c895a`: a use-after-free of a cancelled request, and re-entrant DMA |
| [0010](0010-hw-scsi-scsi-disk-fix-WRITE-SAME-60-KiB-heap-OOB-rea.patch) | `scsi-disk`: `WRITE SAME` reads 65,024 bytes past a heap buffer and writes them to the disk, and a truncated `MODE SELECT` over-reads |
| [0011](0011-hw-ide-fix-cancel-DMA-NULL-deref-prepare_buf-assert-.patch) | IDE and ATAPI: a NULL dereference when DMA is cancelled, a negative buffer size, PIO retry, migration bounds and CD reads at LBA 2^31 or above |
| [0012](0012-hw-display-cirrus_vga-fix-packed-24-color-expansion-.patch) | `cirrus-vga`: a negative shift in 24-bit colour expansion |
| [0013](0013-hw-audio-audio-fix-HDA-timer-leak-check-CORB-BDL-DMA.patch) | HDA audio leaks a timer on every stream-format change, so stubdomain memory grows; also DMA error checks |
| [0014](0014-hw-dma-i8257-hw-rtc-mc146818rtc-hw-pci-zero-verify-D.patch) | A stack leak in ISA DMA verify mode, plus RTC and PCI fixes |
| [0015](0015-net-pad-short-packets-consistently-across-backends-C.patch) | Network: pad short frames the same way on every backend (`CVE-2026-118490`), plus bounds checks in `net/eth.c` |
| [0016](0016-tests-qtest-Make-netfilter-tests-accept-padded-ether.patch) | Test-only companion to `0015` that keeps two QEMU network-filter tests passing |
| [0017](0017-hw-xen-system-physmem-bound-ioreq-rep-count-avoid-bu.patch) | Xen I/O requests: bound a corrupted repeat count (hardening; Xen 4.19 already clips it to 4096), stop buffered requests from starving the main loop, fix map-cache searches |
| [0018](0018-hw-ide-drop-unstarted-BMDMA-callback-on-reset-and-gu.patch) | IDE: a DMA command armed on one drive survives a reset and later runs against the other drive, which for a CD means a divide-by-zero or `abort()` |
| [0019](0019-block-hw-ide-fix-deadlock-between-multi-range-TRIM-a.patch) | A deadlock between a multi-range `TRIM` and a channel reset, a cleared bus-master Start bit or a host QMP `stop` |
| [0020](0020-hw-usb-dev-uas-complete-attached-data-packet-on-requ.patch) | `usb-uas`: a cancelled command leaves its data packet behind, and a stale flag completes the next packet the wrong way; Qubes never creates this device |

## Where they were sent

 QEMU asks for commit messages, cover letters and replies written by humans and for a real-name sign-off, so the backports weren't sent to `qemu-devel`. No R4.3 backport PR was sent because nothing escapes the qube's own stubdomain and Qubes maintainers asked for fewer minor PRs. On Qubes `main`, the R4.4 branch, the stubdomain has moved to QEMU 11.1.3 (`v4.4.0`). [Advisory 46](../../../../advisories/02-outside-threat-model-worth-fixing/46-MEDIUM-qemu-902-stubdom-stdvga-cve-ide-uas-xhci-and-scsi-hardening.md#fix-and-upstream) and the [record of unsent patches](../../../../docs/not-sent-accounting-2026-12-12.md#3-b-qemu) give the reasons.

## How to apply

Start from upstream `qemu-9.0.2`:

1. The upstream tarball `qemu-9.0.2.tar.xz` (`v9.0.2`).
2. Qubes OS R4.3 `qubes-vmm-xen-stubdom-linux` `v4.3.4` (`45b6b86`): all `21` patches of `qemu/patches/series`, in exact order. At build time, `ui/gui-agent` is filled from `qubes-gui-agent-xen-hvm-stubdom@397b35c` plus [`../../saturation/s2-qemu-stubdom/01-qubes-gui-agent-xen-hvm-stubdom-r43.patch`](../../saturation/s2-qemu-stubdom/01-qubes-gui-agent-xen-hvm-stubdom-r43.patch) and [`../../xen-qemu/11326e-qubes-stubdom-double-buffer.patch`](../../xen-qemu/11326e-qubes-stubdom-double-buffer.patch).
3. The `8` earlier verified QEMU 9.0.2 patches, clean with `git am --whitespace=error`:
   - [`../../xen-qemu/`](../../xen-qemu/README.md), `4` patches: `11326a-qemu-902-xen-hvm-dirty-bitmap.patch`, `11326b-qemu-902-xen-mapcache-invalidation.patch`, `11326c-qemu-902-lsi53c895a-unplug-msgout.patch`, `11326d-qemu-902-xen-pt-usb-hardening.patch`.
   - [`../../saturation/s2-qemu-stubdom/`](../../saturation/s2-qemu-stubdom/), `4` patches: `01c-qemu-902-qubesgui-console-free.patch`, `03-qemu-xen-pt-and-backends.patch`, `04-qemu-usb-xhci-uas-libusb.patch`, `05-qemu-net-audio-ide-virtio.patch`.
4. The 18 patches `0001..0018*.patch` in order, clean with `git am --whitespace=error`, then `0019` and `0020`.

[collapsed: Patch sources and QA changes]

## How they were tested

None of these tests ran in a live Xen stubdomain or dom0.

| Check | Result |
|---|---|
| Full stack with `git am --whitespace=error` | The `21` Qubes `v4.3.4` patches, the `8` earlier verified patches and the `18` sequential patches of this series applied cleanly. The round-2 final tree is `1d6b7d59dcccc1ba4e454a0e3db8acfd3fe3fdf9`, assembled independently by two reviews; the first published series gave `3c9186156d7a9970d77e9ff5c9f635fe555c1f51` ([`cross-signoff-rounds-1-2-3.md`](../../../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md), Target 3B). |
| ASan and UBSan build of the full Qubes tree with `--enable-werror` (`-j2`) | `qemu-system-i386` and `tests/qtest/{ide-test,test-filter-mirror,test-filter-redirector}` compiled cleanly (`QEMU_FIXED_BUILD_RC=0`, peak RSS `442.5 MiB`) |
| LSan A/B proof of the `s->sg` drain: SRST during an in-flight ATA `WIN_READDMA`, and ATAPI `DEVICE RESET` during an in-flight `READ(10)` DMA | The previous `0018`, which checks `!(s->status & DRQ_STAT)` before `dma_buf_commit()`: **FAIL (`rc=1`)**, `LeakSanitizer: Direct leak of 1632 byte(s) in 6 object(s) allocated from qemu_sglist_init (system/dma-helpers.c:32)`. The updated `0018`, which checks it after `dma_buf_commit()` / `eot`: **PASS (`rc=0`)**, `0` bytes leaked (`has_sg_leak=False`, `has_any_lsan=False`). |
| Upstream qtests against the built binary (`0` sanitizer reports) | `ide-test` `13/13` PASS; `test-filter-mirror` `1/1` PASS with `0016`; `test-filter-redirector` `2/2` PASS with `0016` |
| Functional IDE regression suite (`ide_regress.py`, `S1..S16` + `S6b`) | **`17/17` PASS**, `0` sanitizer reports; `S6`, `S10`, `S11`, `S13` and `S14` all pass together |
| Full QA matrix (`run_full_qa_matrix.py`, `18` P3 + `7` QA edge-case tests) | **`25/25` PASS (0 FAIL)**, `0` ASan, UBSan or LSan reports; `qa_04_vga_modes_lsan`, `qa_11_ide_hd_bmdma`, `qa_11_atapi_dma_standard`, `qa_17a_atapi_dma_prestart`, `qa_17b_ide_bmdma_reset_cb`, `qa_08a_uas_hs_stream_cancel` and `qa_08b_uas_ss_tag0_wedge` all pass together |

The initial LSan A/B proof, upstream qtests and both suites ran on the first published series.

### Round-2 re-test (6 December 2026)

On the round-2 tree, with ASan and UBSan `--enable-werror` and a production-like build, and `qtest` with shims:

| Area | Result |
|---|---|
| EHCI | `12/12` |
| IDE | `24/26`; `24/24` again with LeakSanitizer, `0` leak reports. The 2 failures are the TRIM hang that `0019` fixes. |
| HDA | `5/5` |
| VGA and GUI | `4/4` |
| `usb-uas` | `3/5`: `u4` and `u5` are two further aborts in a device Qubes never creates |
| IDE regression suite | `17/17` |
| Full QA matrix | `25/25`; one test, `qa_11_ide_hd_bmdma`, is timing-dependent |
| QEMU's own tests | `174/174` cases, `0` sanitizer reports |

Since the first published series, ten scenarios went from FAIL to PASS and none from PASS to FAIL.

[collapsed: Review records]

## Checksums

Check the files with `sha256sum -c SHA256SUMS.txt` (`20/20 OK`).

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
