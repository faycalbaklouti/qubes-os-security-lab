# QEMU 9.0.2 Stubdomain Post-Saturation Verified 18-Patch Series (`p3-qemu-902`)

Final, conflict-free 18-patch QEMU `9.0.2` stubdomain series combining `gemini-4-carbon` ([`verify-carbon-p3.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-carbon-p3.md)), `claude-opus-5-5` ([`verify-opus-p3.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-opus-p3.md)), and `Cross-Signoff` Rounds 1–2 ([`cross-signoff-rounds-1-2-3.md`](../../../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md) Target 3) QA fixes. All 18 patches are classified non-QSB in [`46-MEDIUM`](../../../../advisories/02-outside-threat-model-worth-fixing/46-MEDIUM-qemu-902-stubdom-stdvga-cve-ide-uas-xhci-and-scsi-hardening.md): default-instantiated HVM stubdomain devices (`VGA`, `piix3-ide`, `usb-ehci`/`usb-tablet`, plus `lsi53c895a`/`scsi-hd` for RO `xvdd` — confirmed live on `sys-net` `dm-argv`, unplugged at boot on Linux HVMs and live at runtime on non-unplugging HVMs) include Stage-1 guest-to-stubdomain heap/grant-surface memory-corruption fixes (`std VGA` `CVE-2026-17516`/`CVE-2026-77913`, `lsi53c895a` `0009`, `scsi-disk` `0010`) alongside `piix3-ide` stale BMDMA callback (`0018`), `usb-uas` (`0008`), xHCI, and SCSI; every HVM runs its QEMU `9.0.2` device model inside a dedicated per-VM Linux stubdomain (`<vmname>-dm`), and no escape to `dom0`, `gui-daemon`, NetVM, or another VM is demonstrated (though compromising a PCI stubdomain exposes its `XSM_DM_PRIV` / DMOP / `pciback` / QMP surface).

## Exact Conflict-Free Application Order (from Upstream `qemu-9.0.2`)

1. **Upstream tarball:** `qemu-9.0.2.tar.xz` (`v9.0.2`).
2. **Qubes OS R4.3 `qubes-vmm-xen-stubdom-linux` `v4.3.4` (`45b6b86`):** all `21` patches from `qemu/patches/series` in exact order. *(At build time, `ui/gui-agent` is populated from `qubes-gui-agent-xen-hvm-stubdom@397b35c` plus [`../../saturation/s2-qemu-stubdom/01-qubes-gui-agent-xen-hvm-stubdom-r43.patch`](../../saturation/s2-qemu-stubdom/01-qubes-gui-agent-xen-hvm-stubdom-r43.patch) and [`../../xen-qemu/11326e-qubes-stubdom-double-buffer.patch`](../../xen-qemu/11326e-qubes-stubdom-double-buffer.patch).)*
3. **Prior verified QEMU 9.0.2 patches (`8` patches, `git am --whitespace=error` clean):**
   - [`../../xen-qemu/`](../../xen-qemu/README.md) (`4` patches):
     `11326a-qemu-902-xen-hvm-dirty-bitmap.patch`,
     `11326b-qemu-902-xen-mapcache-invalidation.patch`,
     `11326c-qemu-902-lsi53c895a-unplug-msgout.patch`,
     `11326d-qemu-902-xen-pt-usb-hardening.patch`.
   - [`../../saturation/s2-qemu-stubdom/`](../../saturation/s2-qemu-stubdom/) (`4` patches):
     `01c-qemu-902-qubesgui-console-free.patch`,
     `03-qemu-xen-pt-and-backends.patch`,
     `04-qemu-usb-xhci-uas-libusb.patch`,
     `05-qemu-net-audio-ide-virtio.patch`.
4. **This sequential 18-patch series (`0001..0018*.patch`, `git am --whitespace=error` clean):**

| # | Patch File | Provenance & Merged QA Fixes |
|---|---|---|
| `0001`–`0003` | `0001-...` .. `0003-...` | From `verify-carbon-p3` (VGA `CVE-2026-17516`, `CVE-2026-77913`, `CVE-2026-97889`) |
| `0004` | `0004-ui-console-hw-display-vga-handle-Qubes-GUI-surface-a.patch` | Code identical to `verify-carbon-p3`; commit message rewritten honestly per `verify-opus-p3` (states explicitly that the 4-write `YRES=6145` `assert(data != NULL)` trigger requires our `s2/01` `MAX_WINDOW_HEIGHT` bounds check, whereas on stock Qubes R4.3 `v4.3.4` the same `assert(data != NULL)` is only reachable upon grant/surface allocation failure) |
| `0005` | `0005-hw-usb-core-avoid-assert-in-do_parameter-when-setup_.patch` | From `verify-carbon-p3` |
| `0006` | `0006-hw-usb-hcd-xhci-check-sgl-error-modulo-MSI-vector-va.patch` | Code identical to `verify-carbon-p3`; corrected `Original-author` email for `aca4967567aa` to `Akihiko Odaki <akihiko.odaki@daynix.com>` |
| `0007` | `0007-hw-usb-hcd-ehci-host-libusb-check-EHCI-DMA-errors-an.patch` | From `verify-carbon-p3` |
| `0008` | `0008-hw-usb-dev-uas-fix-heap-OOB-in-command-task-mgmt-IUs.patch` | From `verify-carbon-p3` (includes upstream `b7520c9a5912` + `15700a66ecb5`, `usb_uas_task()` twin fix, HighSpeed non-zero stream cancel `SIGABRT` fix, and SuperSpeed reserved `tag == 0` queue-wedge fix) |
| `0009`–`0010` | `0009-...` .. `0010-...` | From `verify-carbon-p3` |
| `0011` | `0011-hw-ide-fix-cancel-DMA-NULL-deref-prepare_buf-assert-.patch` | Code identical to `verify-carbon-p3`; removed erroneous `Original-author: Philippe Mathieu-Daude` trailer (committing maintainer; `f2a3eb6bcf80` was authored by `Denis V. Lunev <den@openvz.org>`, already credited) |
| `0012`–`0015` | `0012-...` .. `0015-...` | From `verify-carbon-p3` (`0015` includes `CVE-2026-118490` short-packet padding) |
| `0016` | `0016-tests-qtest-Make-netfilter-tests-accept-padded-ether.patch` | Inserted from `verify-opus-p3` (`0015a`, upstream `f996ee991c` companion for `0015`, keeping QEMU 9.0.2 `test-filter-mirror` and `test-filter-redirector` passing) |
| `0017` | `0017-hw-xen-system-physmem-bound-ioreq-rep-count-avoid-bu.patch` | From `verify-carbon-p3` (`0016`, renumbered sequentially after inserting `0016`) |
| `0018` | `0018-hw-ide-drop-unstarted-BMDMA-callback-on-reset-and-gu.patch` | **Cleanly merged `verify-opus-p3` (`0017-v2`) + `verify-carbon-p3` (`0017`) + `Cross-Signoff` Target 3B fix:** removes regressive `ide_transfer_start_norecurse()` PIO hook; uses `IDEDMAOps.cancel_unstarted` / `bmdma_cancel_unstarted()` on SRST and ATAPI DEVICE RESET (preserving SFF-8038i pre-started ATAPI DMA `S6`/`qa_17a`, stay-active `S13`, and pre-SRST Start `S14`); adds `bm->dma_cb = NULL` in `bmdma_reset()` (fixing PCI/system-reset `qa_17b`); checks `!s->blk`, `drive_kind`, and `dma_cmd` at entry to `ide_dma_cb()` and `ide_atapi_cmd_read_dma_cb()`, and checks `!(s->status & DRQ_STAT)` **after** `dma_buf_commit()` / `s->nsector == 0` (and `s->packet_transfer_size <= 0`) before starting a new PRD transfer / `readv` so draining an in-flight `aiocb` after `ide_transfer_halt()` in `cmd_device_reset()` / `ide_perform_srst()` frees `s->sg` with zero leak; replaces `abort()` in `ide_dma_cb()` with `ide_dma_error()`; guards CHS division in `ide_set_sector()` |

## Verification Performed

- **Full-stack `git am --whitespace=error`:** `21` Qubes `v4.3.4` patches + `8` prior verified patches + `18` exported sequential patches applied cleanly (reapply tree match `3c9186156d7a9970d77e9ff5c9f635fe555c1f51`; summarized in [`cross-signoff-rounds-1-2-3.md`](../../../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md) Target 3B).
- **Full Qubes-tree ASan/UBSan `--enable-werror` build (`-j2`):** `qemu-system-i386` + `tests/qtest/{ide-test,test-filter-mirror,test-filter-redirector}` compiled cleanly (`QEMU_FIXED_BUILD_RC=0`, peak RSS `442.5 MiB`).
- **Deterministic LSan `s->sg` drain A/B proof (SRST on in-flight ATA `WIN_READDMA` + ATAPI `DEVICE RESET` on in-flight `READ(10)` DMA):**
  - Previous `0018` (`!(s->status & DRQ_STAT)` before `dma_buf_commit()`): **FAIL (`rc=1`)** — `LeakSanitizer: Direct leak of 1632 byte(s) in 6 object(s) allocated from qemu_sglist_init (system/dma-helpers.c:32)`.
  - Updated `0018` (`!(s->status & DRQ_STAT)` after `dma_buf_commit()` / `eot`): **PASS (`rc=0`)** — `0` bytes leaked (`has_sg_leak=False`, `has_any_lsan=False`).
- **Upstream qtests against built binary (`0` sanitizer reports, no live Xen stubdomain):**
  - `ide-test`: `13/13` PASS
  - `test-filter-mirror`: `1/1` PASS with `0016`
  - `test-filter-redirector`: `2/2` PASS with `0016`
- **Opus functional IDE regression suite (`ide_regress.py`, `S1..S16` + `S6b`):** **`17/17` PASS**, `0` sanitizer reports, confirming `S6`, `S10`, `S11`, `S13`, and `S14` all pass simultaneously.
- **Carbon full QA matrix (`run_full_qa_matrix.py`, `18` P3 + `7` QA edge-case tests):** **`25/25` PASS (0 FAIL)**, `0` ASan/UBSan/LSan reports, confirming `qa_04_vga_modes_lsan`, `qa_11_ide_hd_bmdma`, `qa_11_atapi_dma_standard`, `qa_17a_atapi_dma_prestart`, `qa_17b_ide_bmdma_reset_cb`, `qa_08a_uas_hs_stream_cancel`, and `qa_08b_uas_ss_tag0_wedge` all pass simultaneously.

## Checksums

Verify with `sha256sum -c SHA256SUMS.txt` (`18/18 OK`).
