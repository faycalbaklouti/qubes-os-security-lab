# QEMU 9.0.2 stubdomain: 20 patches for graphics, disk and USB emulation (`p3-qemu-902`)

An HVM qube can crash or corrupt its own QEMU stubdomain through default Qubes devices. Most of the 20 QEMU `9.0.2` patches for R4.3 are upstream backports (55 `Upstream:` trailers). They fix guest-triggered corruption of the stubdomain's heap and grant surface: `std VGA` (`CVE-2026-17516` / `CVE-2026-77913`), `lsi53c895a` (`0009`) and `scsi-disk` (`0010`). They also fix the stale BMDMA callback of `piix3-ide` (`0018`), `usb-uas` (`0008`), xHCI and SCSI.

None meets the Qubes security bulletin bar ([`46-MEDIUM`](../../../../advisories/02-outside-threat-model-worth-fixing/46-MEDIUM-qemu-902-stubdom-stdvga-cve-ide-uas-xhci-and-scsi-hardening.md)). Each HVM runs QEMU `9.0.2` in its own Linux stubdomain (`<vmname>-dm`). No escape to dom0, the GUI daemon, a net qube or another qube was demonstrated. Compromising the stubdomain of a qube with PCI devices does expose its `XSM_DM_PRIV`, DMOP, `pciback` and QMP surface.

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
| [0016](0016-tests-qtest-Make-netfilter-tests-accept-padded-ether.patch) | Test-only fix for two QEMU network-filter tests affected by `0015` |
| [0017](0017-hw-xen-system-physmem-bound-ioreq-rep-count-avoid-bu.patch) | Xen I/O requests: bound a corrupted repeat count (hardening; Xen 4.19 already clips it to 4096), stop buffered requests from starving the main loop, fix map-cache searches |
| [0018](0018-hw-ide-drop-unstarted-BMDMA-callback-on-reset-and-gu.patch) | IDE: a DMA command armed on one drive survives a reset and later runs against the other drive, which for a CD means a divide-by-zero or `abort()` |
| [0019](0019-block-hw-ide-fix-deadlock-between-multi-range-TRIM-a.patch) | A deadlock between a multi-range `TRIM` and a channel reset, a cleared bus-master Start bit or a host QMP `stop` |
| [0020](0020-hw-usb-dev-uas-complete-attached-data-packet-on-requ.patch) | `usb-uas`: a cancelled command leaves its data packet behind, and a stale flag completes the next packet the wrong way; Qubes never creates this device |

## Where they were sent

QEMU asks for commit messages, cover letters and replies written by humans and for a real-name sign-off, so the backports weren't sent to `qemu-devel`. No R4.3 backport PR was sent because nothing escapes the qube's own stubdomain and Qubes maintainers asked for fewer minor PRs. Qubes `main` (R4.4) now uses QEMU 11.1.3 (`v4.4.0`) in the stubdomain. [Advisory 46](../../../../advisories/02-outside-threat-model-worth-fixing/46-MEDIUM-qemu-902-stubdom-stdvga-cve-ide-uas-xhci-and-scsi-hardening.md#fix-and-upstream) and the [record of unsent patches](../../../../docs/not-sent-accounting-2026-12-12.md#3-b-qemu) give the reasons.

## How to apply

Start from upstream `qemu-9.0.2`:

1. The upstream tarball `qemu-9.0.2.tar.xz` (`v9.0.2`).
2. Qubes OS R4.3 `qubes-vmm-xen-stubdom-linux` `v4.3.4` (`45b6b86`): all `21` patches of `qemu/patches/series`, in exact order. At build time, `ui/gui-agent` is filled from `qubes-gui-agent-xen-hvm-stubdom@397b35c` plus [`../../saturation/s2-qemu-stubdom/01-qubes-gui-agent-xen-hvm-stubdom-r43.patch`](../../saturation/s2-qemu-stubdom/01-qubes-gui-agent-xen-hvm-stubdom-r43.patch) and [`../../xen-qemu/11326e-qubes-stubdom-double-buffer.patch`](../../xen-qemu/11326e-qubes-stubdom-double-buffer.patch).
3. The `8` earlier verified QEMU 9.0.2 patches, clean with `git am --whitespace=error`:
   - [`../../xen-qemu/`](../../xen-qemu/README.md), `4` patches: `11326a-qemu-902-xen-hvm-dirty-bitmap.patch`, `11326b-qemu-902-xen-mapcache-invalidation.patch`, `11326c-qemu-902-lsi53c895a-unplug-msgout.patch`, `11326d-qemu-902-xen-pt-usb-hardening.patch`.
   - [`../../saturation/s2-qemu-stubdom/`](../../saturation/s2-qemu-stubdom/), `4` patches: `01c-qemu-902-qubesgui-console-free.patch`, `03-qemu-xen-pt-and-backends.patch`, `04-qemu-usb-xhci-uas-libusb.patch`, `05-qemu-net-audio-ide-virtio.patch`.
4. The 18 patches `0001..0018*.patch` in order, clean with `git am --whitespace=error`, then `0019` and `0020`.

<details>
<summary>Patch sources and QA changes</summary>

The first 18 patches combine the QA fixes of `gemini-4-carbon` ([`verify-carbon-p3.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-carbon-p3.md)), `claude-opus-5-5` ([`verify-opus-p3.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-opus-p3.md)) and Cross-Signoff rounds 1–2 ([`cross-signoff-rounds-1-2-3.md`](../../../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md), Target 3). They include the four round-2 changes requested by `claude-fable-5-2` ([`fable-5-2-p3-qemu-902-review.md`](../../../../verification/verified-patches/post-saturation/reviews/fable-5-2-p3-qemu-902-review.md): round 1 14 PASS / 4 NEEDS-CHANGE; **round 2 18/18 PASS** after a one-sentence correction to the `0017` commit message). The changes were implemented and audited on `gemini-4-carbon` and cross-checked by a final `gemini-4-carbon` cross-signoff ([Rounds 4 and 6](../../../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md)). The corrected `0017` (SHA-256 `3708c5db…`) has the same `git patch-id --stable` `8d57c95ebf105b900b9643e306b2b5ca134619ff`; the tree is `02a906266a90` after `0017` and `1d6b7d59dcccc1ba4e454a0e3db8acfd3fe3fdf9` after `0018`.

| Patch | Provenance and merged QA fixes |
|---|---|
| `0001`–`0003` | From `verify-carbon-p3` (VGA `CVE-2026-17516`, `CVE-2026-77913`, `CVE-2026-97889`) |
| `0004` | Code identical to `verify-carbon-p3`. The revised commit message follows `verify-opus-p3`: the 4-write `YRES=6145` trigger of `assert(data != NULL)` needs our `s2/01` `MAX_WINDOW_HEIGHT` bounds check, while on stock Qubes R4.3 `v4.3.4` the same assertion requires a failed grant or surface allocation. |
| `0005` | From `verify-carbon-p3` |
| `0006` | Code identical to `verify-carbon-p3`, with the `Original-author` email for `aca4967567aa` corrected to `Akihiko Odaki <akihiko.odaki@daynix.com>` |
| `0007` | From `verify-carbon-p3`, plus (round 2) a 16-line recovery of our own in `ehci_advance_state()`. If a descriptor read fails in any of the 4 intermediate states (`EST_WAITLISTHEAD`, `EST_FETCHQH`, `EST_FETCHQTD`, `EST_FETCHSITD`), it restores `EST_ACTIVE`, so the controller raises Host System Error and halts instead of QEMU aborting. `12/12` EHCI `qtest` scenarios pass; the first published `0007` passed `5/12`. |
| `0008` | From `verify-carbon-p3`. Includes upstream `b7520c9a5912` + `15700a66ecb5`, the twin fix in `usb_uas_task()`, the fix for the `SIGABRT` on cancelling a non-zero HighSpeed stream, and the fix for the queue wedge on a reserved SuperSpeed `tag == 0`. |
| `0009`–`0010` | From `verify-carbon-p3` |
| `0011` | Code identical to `verify-carbon-p3`. Removed `Original-author: Philippe Mathieu-Daude`: he committed `f2a3eb6bcf80`, but the already credited `Denis V. Lunev <den@openvz.org>` wrote it. |
| `0012`–`0015` | From `verify-carbon-p3`; `0015` includes the short-packet padding of `CVE-2026-118490`. **`0013`, round 2:** the reverted `6d6e23361fc7` hunk is replaced by upstream's final form `626b39006d2f` (the revert of `e125d9835b`), so `hw/audio/hda-codec.c` equals upstream `f27206ceedbe` + `626b39006d2f` (`5/5` HDA LeakSanitizer scenarios pass). |
| `0016` | Inserted from `verify-opus-p3` (`0015a`, the upstream companion `f996ee991c` of `0015`), which keeps the QEMU 9.0.2 tests `test-filter-mirror` and `test-filter-redirector` passing |
| `0017` | From `verify-carbon-p3` (`0016`, renumbered after `0016` was inserted). Round 2 adds upstream `337265dbf2c3` next to `596ccccdbfa1`, whose check could not trigger without it, and states correctly that Xen 4.19 clips repeat counts to 4096 in `hvmemul_virtual_to_linear()` and `hvmemul_linear_to_phys()` before the rep handlers send the request. So the repeat-count bound is hardening that a guest cannot reach through Xen 4.19. |
| `0018` | **A clean merge of `verify-opus-p3` (`0017-v2`), `verify-carbon-p3` (`0017`) and the Cross-Signoff Target 3B fix.** It removes the regressive `ide_transfer_start_norecurse()` PIO hook. It uses `IDEDMAOps.cancel_unstarted` / `bmdma_cancel_unstarted()` on SRST and ATAPI DEVICE RESET, which keeps SFF-8038i ATAPI DMA started before the reset (`S6` / `qa_17a`), stay-active (`S13`) and a Start before SRST (`S14`). It adds `bm->dma_cb = NULL` in `bmdma_reset()`, which fixes the PCI and system reset of `qa_17b`. Both `ide_dma_cb()` and `ide_atapi_cmd_read_dma_cb()` first check `!s->blk`, `drive_kind` and `dma_cmd`. It checks `!(s->status & DRQ_STAT)` **after** `dma_buf_commit()` / `s->nsector == 0` (and `s->packet_transfer_size <= 0`) before it starts a new PRD transfer or `readv`, so that draining an in-flight `aiocb` after `ide_transfer_halt()` in `cmd_device_reset()` / `ide_perform_srst()` frees `s->sg` with zero leak. It replaces `abort()` in `ide_dma_cb()` with `ide_dma_error()` and guards the CHS division in `ide_set_sector()`. **Round 2:** `ide_cancel_dma_sync()` orphans the `buffered_requests` of both drives of the channel before it waits, so a channel reset during a long read from a slave CD no longer asserts (`24/24` passing IDE scenarios clean under LeakSanitizer). `0019`, not `0018`, fixes the multi-range TRIM hang of upstream `095c08a7ba68` (scenarios `s19` / `s21`). In both stock and patched QEMU: a channel reset while a DMA buffer points into emulated MMIO such as VGA `0xa0000` still hits `ide_cancel_dma_sync` with `aiocb == NULL`, see [`fable-5-2-p1-0019-and-p3-0019-0020-review.md`](../../../../verification/verified-patches/post-saturation/reviews/fable-5-2-p1-0019-and-p3-0019-0020-review.md). |
| `0019` | A backport of 4 upstream commits by Kevin Wolf (`34a67637767d`, `53074ba0330a`, `095c08a7ba68`, `c1c71a7e167f`; tree `d318b486a080`) that fixes the drain deadlock of multi-range `DSM_TRIM` across a channel reset, a cleared BMDMA Start and a host QMP `stop`. Built by `gemini-4-carbon` ([review](../../../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p3-round2-and-trim-uas-review.md)) and verified `PASS` across 27 TRIM scenarios plus `qemu-iotests` by [`claude-fable-5-2`](../../../../verification/verified-patches/post-saturation/reviews/fable-5-2-p1-0019-and-p3-0019-0020-review.md). |
| `0020` | Completes the attached `req->data` packet before freeing `UASRequest`, and clears a stale `data_async` on `usb_uas_cancel_io()` across USB2 and USB3 streams, unplug and reset (tree `86b619000042`). Dual `PASS` ([Carbon](../../../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p3-round2-and-trim-uas-review.md), [Fable](../../../../verification/verified-patches/post-saturation/reviews/fable-5-2-p1-0019-and-p3-0019-0020-review.md)). Qubes `libxl` never creates `usb-uas`. The Fable review documents a pre-existing upstream reset use-after-free, an assert on a second stream packet, and a note on the 32-byte COMMAND IU of `s2/04`. |

</details>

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

Compared with the first published series, ten scenarios went from FAIL to PASS and none regressed.

<details>
<summary>Review records</summary>

`claude-fable-5-2` ran the round-2 re-test. The IDE regression suite `ide_regress.py` comes from the `claude-opus-5-5` review, and the full QA matrix `run_full_qa_matrix.py` from the `gemini-4-carbon` review.

On 9 December 2026 an independent, opposite-family [`gemini-4-carbon` round-2 review](../../../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p3-round2-and-trim-uas-review.md) audited and re-tested all four round-2 patches (`0007`, `0013`, `0017`, `0018`: `4/4` PASS). That gives opposite-family sign-off for the three round-1 follow-up lines that Fable had written.

</details>

## Checksums

Check the files with `sha256sum -c SHA256SUMS.txt` (`20/20 OK`).

Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.
