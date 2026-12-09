# Independent Opposite-Family Review: QEMU `9.0.2` Stubdomain Round-2 Changes (`0007`, `0013`, `0017`, `0018`) and Open `P3` Items (`095c08a7ba68` Multi-Range TRIM & `usb-uas` Aborts)

Reviewer: gemini/gemini-4-carbon

| Field | Detail |
|---|---|
| **Reviewer** | `gemini/gemini-4-carbon` |
| **Date** | 2026-12-09 (UTC) |
| **Reviewed series (read-only)** | `/srv/qubes-lab/tracker/patches/verified/post-saturation/p3-qemu-902/0001..0018*.patch` (published Round-2 series, final tree `1d6b7d59dcccc1ba4e454a0e3db8acfd3fe3fdf9`, `sha256sum -c SHA256SUMS.txt` `18/18 OK`), with deep opposite-family focus on Round-2 patches `0007`, `0013`, `0017`, `0018` |
| **Open items evaluated** | (1) Upstream QEMU `095c08a7ba68` (`hw/ide`: multi-range DSM TRIM vs drain deadlock); (2) `hw/usb/dev-uas.c` guest-triggerable packet-tracking assertion aborts |
| **Isolated workspace** | `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-p1-and-p3/` |
| **Verdict on published Round-2 `0007`, `0013`, `0017`, `0018`** | **4 of 4 PASS (18/18 series PASS)** — provides independent `gemini-4-carbon` opposite-family sign-off on the three Round-2 code changes (`0007`, `0013`, `0018` slave-CD reset) that `claude-fable-5-2` had authored in Round 1 and previously only self-retested, as well as the final `0017` |
| **Tested candidate patches (`patches/p3-candidates/`)** | `0019-block-hw-ide-fix-deadlock-between-multi-range-TRIM-a.patch` (SHA-256 `f272d390f4c45f49f05004ef7855f6c6b1791ba3a88e240ab14c910e56956a05`) and `0020-hw-usb-dev-uas-complete-attached-data-packet-on-requ.patch` (SHA-256 `3a1ad353ca08372838f6a3920343c4ecd4379919c4b2540f5e2255b478328714`), proven `0/6` FAIL -> `6/6` PASS (`17/17` full suite + `34/34` upstream `qtest` + `22/22` `test-block-iothread`) |

---

## 1. Executive Summary in Plain English

Section 0 of `post-saturation/README.md` recorded two remaining open points on `P3` (QEMU `9.0.2` HVM device-model stubdomain, Advisory 46):
1. **Review independence on Round-2 code changes:** Three of the four Round-2 changes in the published `p3-qemu-902` series (`0007` EHCI schedule state-machine recovery, `0013` HDA timer replacement `626b39006d2f`, and `0018` slave-CD `buffered_requests` orphaning) originated from `claude-fable-5-2`'s Round-1 review proposals, making Fable's Round-2 addendum a re-test of its own code for those lines rather than an independent opposite-family audit.
2. **Two open defects outside the 18 patches:** The multi-range IDE DSM TRIM deadlock during reset/drain (upstream `095c08a7ba68`, not backported) and two `usb-uas` assertion aborts.

This `gemini-4-carbon` review resolves both items:

- **Independent opposite-family verdict on Round-2 `0007`, `0013`, `0017`, `0018`: 4 / 4 PASS.** We re-assembled the entire stack from `qemu-9.0.2.tar.xz` + 21 Qubes `v4.3.4` patches + 8 prior verified patches + 18 Round-2 patches (`git am --whitespace=error`, confirming tree `02a906266a90bf552b002ece43de1a5eb56ab364` at `0017`, `git patch-id --stable` `8d57c95ebf105b900b9643e306b2b5ca134619ff` for `0017`, and final tree `1d6b7d59dcccc1ba4e454a0e3db8acfd3fe3fdf9` at `0018`), built `--enable-sanitizers --enable-werror` binaries, audited every state transition and lock/drain invariant in surrounding QEMU 9.0.2 and Xen 4.19.6 source, and ran our own independent ASan+UBSan+LeakSanitizer `qtest` suite (`11/11` PASS) plus 7 upstream QEMU `qtest` binaries (`34/34` cases PASS).
- **Evaluation of Open Item A (`095c08a7ba68` multi-range DSM TRIM deadlock): Backport IS clean, minimal, regression-free, and proven pre-fix FAIL -> post-fix PASS (`0019`).** Earlier triage stopped at `095c08a7ba68` in isolation because it calls `blk_co_start_request()`, `blk_end_request()`, and `blk_co_pdiscard(..., BDRV_REQ_NO_QUEUE)`. Inspecting Kevin Wolf's upstream pull series (`20260421161132.99878-{3,4,5,6}-kwolf@redhat.com`) shows those helpers come from two tiny companion commits immediately preceding `095c08a7ba68` (`34a67637767d` and `53074ba0330a`), followed by `c1c71a7e167f` (which also eliminates `trim_aio_cancel()`'s fragile `niov - 1` index manipulation). All four commits backport cleanly to QEMU `9.0.2` (`105` insertions, `83` deletions across 9 files, adapting only `include/system/` -> `include/sysemu/`), turning deterministic `SRST` and `BM_CMD_START=0` main-loop deadlocks (`0/2` -> `2/2` PASS) into clean completions with zero regressions across `ide-test` (`13/13`) and `tests/unit/test-block-iothread` (`22/22`).
- **Evaluation of Open Item B (`usb-uas` assertion aborts): Fix IS clean, minimal (10 added lines), regression-free, and proven pre-fix FAIL -> post-fix PASS (`0020`), including a newly uncovered xHCI Port Reset trigger route.** While auditing `hw/usb/hcd-xhci.c`, we found that `xhci_port_reset()` (`PORTSC_PR`, line 2703) calls `usb_device_reset()` **directly** without calling `xhci_ep_nuke_xfers()` first — giving a third trigger route (alongside `UAS_TMF_ABORT_TASK` and `UAS_TMF_LOGICAL_UNIT_RESET`) that orphans an async `req->data` packet and aborts QEMU on a subsequent `Stop Endpoint` (`uas_03_port_reset_stop_ep`). Candidate `0020` closes all three `usb_uas_cancel_io()` abort routes plus the `usb_packet_check_state()` `req->data_async` abort (`0/4` -> `4/4` PASS). Because Qubes `libxl` never instantiates `-device usb-uas` (even though `usb-uas` is compiled into the stubdomain `qemu-system-i386` binary), `0020` is optional defense-in-depth / upstream-bound hardening, whereas `0019` fixes a real guest-reachable hang on `piix3-ide` (active before Linux PV unplug and throughout runtime on non-unplugging HVMs). Both belong in `02-outside-threat-model-worth-fixing` (per-VM stubdomain availability only; non-QSB).

---

## 2. Evidence Tiers

| Tier | What was performed | Artifact / Log |
|---|---|---|
| **Independent stack re-assembly** | `qemu-9.0.2.tar.xz` + 21 Qubes `qubes-vmm-xen-stubdom-linux` `v4.3.4` patches + 8 prior verified patches + 18 published Round-2 patches (`git am --whitespace=error`), plus candidate `0019` + `0020` (`git am --whitespace=error`, candidate tree `86b6190000425dc5a6e16a35819fca2da9f183c0`) | `tests/assemble_qemu.sh`, `logs/01-assemble-qemu.log` |
| **ASan/UBSan `--enable-werror` & production-like builds** | Three complete `qemu-system-i386` builds (`qubes-gui-agent` `397b35c` + `s2/01` + `11326e`, `--enable-xen --enable-xen-pci-passthrough --enable-werror`): (1) published Round-2 ASan+UBSan (`6b5c1ffe…`), (2) Round-2 + `0019` + `0020` ASan+UBSan (`bb0b9320…`), and (3) Round-2 + `0019` + `0020` production-like non-sanitizer build (`bbb8b626…`, Qubes `Makefile.stubdom` `--without-default-features`) | `logs/qemu-{r2,cand,cand-prod}-{configure,build}.log` |
| **`qtest` with grant/vchan shims (stubdomain model)** | Our own 17-scenario `run_p3_carbon_qtests.py` driver (`ASAN_OPTIONS=detect_leaks=1`, LeakSanitizer active on every scenario!) + 7 upstream QEMU `qtest` programs (`34` TAP cases) across both `published-r2` and `candidates` builds | `tests/run_p3_carbon_qtests.py`, `logs/p3-carbon-qtests-r2-vs-cand.log`, `logs/qtest-{r2,cand}-*.log` |
| **Block-layer unit tests** | QEMU `tests/unit/test-block-iothread` (`22/22` TAP cases under ASan/UBSan) on `bld-cand` | `logs/unit-cand-test-block-iothread.log` |
| **Source audit** | Full state-machine, lock, coroutine-drain, and caller audit across QEMU `9.0.2`, upstream QEMU `master`, and Xen `4.19.6` (`xen/arch/x86/hvm/emulate.c`) | Section 3 & Section 4 below |

*Not performed:* No live Xen stubdomain or Qubes `dom0` run (`dom0` untouched per brief). In particular, `0017`'s Xen mapcache / ioreq code paths require a live Xen hypervisor and were verified by source audit and `--enable-werror` compilation only.

---

## 3. Independent Audit of the Four Round-2 Patches (`0007`, `0013`, `0017`, `0018`)

### 3.1 `0007` (`hw/usb/hcd-ehci.c`, `hw/usb/host-libusb.c`) — **PASS**

- **Hostile state-machine audit (`ehci_advance_state()`):**
  We walked all 11 states in `ehci_advance_state(EHCIState *ehci, int async)` (`hcd-ehci.c:2059–2156`) under every possible `get_dwords()` and `put_dwords()` failure (`!= MEMTX_OK`, including `.memory = 1` rejections against device MMIO BARs):
  1. **Four intermediate fetch exits (`again == 0`):** `ehci_state_waitlisthead()` (`EST_WAITLISTHEAD`), `ehci_state_fetchqh()` (`EST_FETCHQH`), `ehci_state_fetchsitd()` (`EST_FETCHSITD`), and `ehci_state_fetchqtd()` (`EST_FETCHQTD`) all call `get_dwords()`, which raises `USBSTS_HSE` and clears `USBCMD_RUNSTOP`, and return `0`/`NULL` (`again = 0`) without advancing state. The Round-2 post-loop `switch` resets any non-`EST_INACTIVE`/`EST_ACTIVE` state back to `EST_ACTIVE`.
  2. **`again < 0` exits (`EST_FETCHITD`, `ehci_fill_queue()`):** `ehci_state_fetchitd()` and `ehci_fill_queue()` return `-1` on `get_dwords()` failure. Inside the `do { ... } while (again)` loop, `if (again < 0 || itd_count > 16)` calls `ehci_reset(ehci)`, which transitions both `astate` and `pstate` to `EST_INACTIVE` and sets `again = 0`. The post-loop `switch` preserves `EST_INACTIVE`.
  3. **`put_dwords()` failures (`EST_WRITEBACK`, `EST_EXECUTE`, `EST_EXECUTING`, `EST_FETCHITD`):** `put_dwords()` raises `USBSTS_HSE` and clears `USBCMD_RUNSTOP`; the state machine either reaches `EST_ACTIVE` normally at end-of-list or hits a subsequent `get_dwords()` failure and resets to `EST_ACTIVE` / `EST_INACTIVE`.
  4. **No leaked `EHCIQueue` or infinite loop:** In `ehci_state_fetchqh()`, `ehci_alloc_queue()` allocates `q` before `get_dwords()`. When `get_dwords()` clears `USBCMD_RUNSTOP`, `ehci_work_bh()` has already incremented `need_timer++` for that tick, so the next frame tick enters `ehci_advance_async_state()` / `ehci_advance_periodic_state()` in `EST_ACTIVE` (note: `ehci_advance_periodic_state()` is only ever called when `(ehci->frindex & 7) == 0` at `hcd-ehci.c:2331`, so `!(ehci->frindex & 7)` at line 2231 is guaranteed true!), sees `!ehci_async_enabled(ehci)` / `!ehci_periodic_enabled(ehci)`, calls `ehci_queues_rip_all()`, and enters `EST_INACTIVE`. If QEMU exits before the next frame timer, `usb_ehci_unrealize()` (`hcd-ehci.c:2582`) also calls `ehci_queues_rip_all(s, 0)` and `ehci_queues_rip_all(s, 1)`.
  5. **Adversarial edge cases tested (`ehci_03`, `ehci_04`, `ehci_05`):** We tested aiming `ASYNCLISTADDR` at EHCI's own MMIO BAR (`ehci_03`, `.memory = 1` rejection), setting `USBCMD_IAAD` (async doorbell) simultaneously with a failing `EST_FETCHQTD` descriptor fetch and then resuming transfers **without** `USBCMD_HCRESET` (`ehci_04`), and failing both `EST_FETCHQH` and `EST_FETCHSITD` on the periodic frame list (`ehci_05`) — all with **LeakSanitizer enabled** (`5/5` PASS, `0` leaks, `usb-hcd-ehci-test` `6/6` PASS).

### 3.2 `0013` (`hw/audio/hda-codec.c`, `hw/audio/intel-hda.c`, `audio/audio.c`, `hw/audio/sb16.c`) — **PASS**

- **Upstream fidelity & lifecycle audit:** Replacing the reverted `6d6e23361fc7` (`e125d9835b`, GitLab `#2639`) with upstream's maintained `f27206ceedbe` + `626b39006d2f` allocates `st->buft` once per stream in `hda_audio_init()`, calls `timer_del(st->buft)` in `hda_audio_setup()` on `SET_STREAM_FORMAT` (`use_timer == true`), and calls `timer_free(st->buft)` unconditionally for initialized streams in `hda_audio_exit()` (in QEMU 9.0.2, `timer_free()` internally calls `timer_del()` before `g_free()`, so an armed timer at device exit is safely disarmed first; `vmstate_hda_audio_stream_buf` also uses `VMSTATE_TIMER_PTR(buft, ...)` which expects `st->buft` to be pre-allocated at init).
- **CORB/BDL DMA checks (`intel-hda.c`):** On failed `.memory = 1` `ldl_le_pci_dma()` in `intel_hda_corb_run()`, setting `ICH6_CORBSTS_CMEI`, clearing `ICH6_CORBCTL_RUN`, and calling `intel_hda_update_irq(d)` without incrementing `d->corb_rp` matches the Intel HDA specification; on failed `pci_dma_rw()` in `intel_hda_parse_bdl()`, freeing `st->bpl`, setting `st->bpl = NULL`, and zeroing `st->bentries = 0` prevents stale or zeroed BDL entries from being transferred by `intel_hda_xfer()` (which checks `if (st->bpl == NULL) return false;`).
- **Dynamic verification (`hda_01`, `intel-hda-test`):** `hda_01` verified bad CORB (`corbsts=0x1, corbctl=0x1`), bad BDL outside RAM, and 25 running `SET_STREAM_FORMAT` changes followed by stream stop/restart (`lpib=8064 > 0`) with **LeakSanitizer enabled** (`0` leaked bytes; `intel-hda-test` `3/3` PASS).

### 3.3 `0017` (`hw/xen/xen-hvm-common.c`, `hw/xen/xen-mapcache.c`, `system/physmem.c`) — **PASS**

- **`337265dbf2c3` + `596ccccdbfa1` pairing & lock audit:** In `xen_ram_addr_from_mapcache()` (`xen-mapcache.c:378`), `mapcache_lock()` is acquired at line 386. On `!found` (lines 396–399), `mapcache_unlock()` is called before returning `RAM_ADDR_INVALID`; on `!entry` (lines 410–418), `raddr = RAM_ADDR_INVALID` falls through to `mapcache_unlock()` at line 417 before returning `raddr`. No lock leak is possible. Its sole caller `qemu_ram_block_from_host()` (`system/physmem.c:2235`) immediately returns `NULL` on `ram_addr == RAM_ADDR_INVALID` (`RCU_READ_LOCK_GUARD()` auto-unlocks via `__attribute__((cleanup))`).
- **Caller audit of `qemu_ram_block_from_host()`:** In stubdomain builds (`virtio-balloon`/`hv-balloon`/`virtio-gpu-udmabuf` are not instantiated), `qemu_ram_block_from_host()` is reached through `memory_region_from_host()` (`address_space_unmap()`) and `qemu_ram_addr_from_host()`. Returning `NULL` turns a missing cache entry on a locked mapping from a silent GPA-0 corruption (`raddr = 0`) into a clean assertion stop in `address_space_unmap()`.
- **Commit-message verification against Xen 4.19.6:** We checked `xen/arch/x86/hvm/emulate.c` in our assembled Xen 4.19.6-7 tree: the `4096`-repetition clip on guest `rep` string/PIO/MMIO batches is indeed enforced in `hvmemul_linear_to_phys()` and `hvmemul_virtual_to_linear()` before `hvmemul_do_pio_addr()` / `hvmemul_do_mmio_addr()` send the `ioreq_t`. The corrected Round-2 `0017` commit message (`git patch-id --stable` `8d57c95ebf105b900b9643e306b2b5ca134619ff`, tree `02a906266a90bf552b002ece43de1a5eb56ab364`) is completely accurate.

### 3.4 `0018` (`hw/ide/core.c`, `hw/ide/atapi.c`, `hw/ide/pci.c`, `include/hw/ide/ide-dma.h`) — **PASS**

- **Hostile check for cross-drive `cmd_device_reset()` (`0x08`) interference:**
  We specifically asked whether orphaning `s->bus->ifs[i].buffered_requests` for **both** drives (`i = 0, 1`) inside `ide_cancel_dma_sync(IDEState *s)` could mishandle an ATAPI `DEVICE RESET` (`0x08`) sent to one drive while the companion drive on the same IDE channel has an unbuffered multi-PRD ATA DMA transfer in flight (since `cmd_device_reset(s)` only calls `ide_transfer_halt(s)` on `s`, not on the companion drive!).
  - **Result of source audit (`hw/ide/core.c:1323–1391` and `git grep -e '->unit' hw/ide/`):** Safe! The **only** runtime guest write that changes `bus->unit` is `case ATA_IOPORT_WR_DEVICE_HEAD:` (`reg_num == 6`) in `ide_ioport_write()`. Line 1332 of `ide_ioport_write()` enforces:
    ```c
    /* ignore writes to command block while busy with previous command */
    if (reg_num != 7 && (s->status & (BUSY_STAT|DRQ_STAT))) {
        return;
    }
    ```
    While either drive is executing an active DMA transfer, that drive is the currently selected `s = ide_bus_active_if(bus)` and has `BUSY_STAT` or `DRQ_STAT` set, which blocks `reg_num == 6` (`DEVICE_HEAD`) from switching `bus->unit` to the companion drive! Therefore `cmd_device_reset()` (`reg_num == 7`, command `0x08`) can **only** execute on the drive that owns the in-flight DMA (whose `DRQ_STAT` was just cleared by `ide_transfer_halt(s)` at line 1476), whereas `ide_bus_perform_srst()` (`0x3f6` control register) resets the entire channel (`ifs[0]` then `ifs[1]`), where two-drive `buffered_requests` orphaning in `ide_cancel_dma_sync()` is essential so draining `ifs[1]` during `ide_perform_srst(&ifs[0])` cannot re-arm `bus->dma->aiocb`!
- **Dynamic verification (`ide_01`, `ide_02a`, `ide_02b`, `ide-test`):** Verified armed-unstarted BMDMA across `SRST`, SFF-8038i pre-started BMDMA (`prestart_word=0xcafe0002`), and 6 back-to-back cycles of 400 KiB (`200` CD sectors, multi-chunk) slave-CD ATAPI DMA `READ(10)` + immediate `SRST` in **both** Qubes HVM (`ide-hd` master + `ide-cd` slave) and Linux post-unplug (`no master` + `ide-cd` slave) layouts under ASan+UBSan+LeakSanitizer (`3/3` PASS, `0` leaks; `ide-test` `13/13` PASS).

---

## 4. Evaluation & Candidate Patches for the Two Open `P3` Items (`patches/p3-candidates/`)

### 4.1 Candidate `0019`: Multi-Range IDE DSM TRIM vs Drain Deadlock (`095c08a7ba68` Series Backport)

- **File:** `patches/p3-candidates/0019-block-hw-ide-fix-deadlock-between-multi-range-TRIM-a.patch`
- **SHA-256:** `f272d390f4c45f49f05004ef7855f6c6b1791ba3a88e240ab14c910e56956a05`
- **Root cause on QEMU `9.0.2`:** `ide_issue_trim()` increments `blk_inc_in_flight(s->blk)` once for the entire multi-range TRIM macro-operation (decremented only in `ide_trim_bh_cb()`) and chains each discard range asynchronously via `blk_aio_pdiscard()`. When a guest triggers `ide_cancel_dma_sync()` (via `SRST` or clearing `BM_CMD_START`) while range 0 is in flight, `blk_drain(s->blk)` increments `blk->quiesce_counter` and spins in `aio_poll()` waiting for `blk->in_flight == 0`. Range 0 completes and `ide_issue_trim_cb()` submits range 1, which enters `blk_wait_while_drained()` and yields waiting for `blk->quiesce_counter == 0` — a classic AB-BA main-loop deadlock that freezes the qube's device model permanently.
- **Why taking all 4 commits (`34a67637767d`, `53074ba0330a`, `095c08a7ba68`, `c1c71a7e167f`) is cleaner and safer than `095c08a7ba68` alone:**
  - `34a67637767d` + `53074ba0330a` add `blk_co_start_request()`, `blk_end_request()`, `BDRV_REQ_NO_QUEUE`, and the `flags` parameter on `blk_co_pdiscard()` with minimal footprint (`47` lines touched in `block/block-backend.c`), protected by `assert(qatomic_read(&blk->start_request_count))` whenever `BDRV_REQ_NO_QUEUE` is used.
  - While inspecting `095c08a7ba68` adversarially, we noticed that `095c08a7ba68` left the old callback-era `trim_aio_cancel()` arithmetic (`iocb->j = iocb->qiov->niov - 1; iocb->i = (iocb->qiov->iov[iocb->j].iov_len / 8) - 1;`), which underflows `iocb->j = -1` (`iov[-1]` OOB) if `niov == 0` or skips `block_acct_done()` if the final iovec has `< 8` bytes. Including Kevin Wolf's immediate companion commit `c1c71a7e167f` from the same series replaces `iocb->i`/`iocb->j` mutation in `trim_aio_cancel()` with `bool canceled`, matching upstream `master` identically.

### 4.2 Candidate `0020`: `usb-uas` Packet-Tracking Assertion Aborts (`dev-uas.c`)

- **File:** `patches/p3-candidates/0020-hw-usb-dev-uas-complete-attached-data-packet-on-requ.patch`
- **SHA-256:** `3a1ad353ca08372838f6a3920343c4ecd4379919c4b2540f5e2255b478328714`
- **Root causes & newly discovered trigger route:**
  1. `usb_uas_scsi_free_request()` frees a cancelled `UASRequest` without completing an attached async `req->data` `USBPacket`, leaving the `XHCITransfer` orphaned on the endpoint queue so a later `Stop Endpoint` / slot disable hits `assert(!"canceled usb packet not found")` in `usb_uas_cancel_io()`. Beyond `UAS_TMF_ABORT_TASK` (`uas_01`) and `UAS_TMF_LOGICAL_UNIT_RESET` (`uas_02`), our audit of `hw/usb/hcd-xhci.c:2703` (`xhci_port_reset()`) revealed that writing `PORTSC_PR` resets the USB device directly via `usb_device_reset()` -> `usb_uas_handle_reset()` -> `scsi_req_cancel()` **without** nuking xHCI endpoint transfers first (`uas_03_port_reset_stop_ep`)! Calling `usb_uas_complete_data_packet(req)` before `g_free(req)` in `usb_uas_scsi_free_request()` closes all three routes.
  2. `usb_uas_cancel_io()` sets `req->data = NULL` without clearing `req->data_async = false`, causing the next synchronous data packet for that command to call `usb_packet_complete()` while in `USB_PACKET_SETUP` state and hit `assert(!"usb packet state check failed")` (`uas_04`). Clearing `req->data_async = false` closes it cleanly.

### 4.3 Pre-Fix FAIL -> Post-Fix PASS Results (`logs/p3-carbon-qtests-r2-vs-cand.log`)

All 17 scenarios below were run with **ASan + UBSan + LeakSanitizer enabled** (`detect_leaks=1`) on the sanitizer builds, and repeated on the production-like non-sanitizer build:

```text
==================== published-r2 (p3-0018, ASan+UBSan+LSan) ====================
  [R2]   trim_00_functional_complete       | PASS | rc=0 san=None bm_st=0x4 ide_st=0x50
  [R2]   uas_00_functional_hs_io           | PASS | rc=0 san=None read_word=0xcafe0003
  [R2]   ehci_01_ctrl_get_desc             | PASS | rc=0 san=None desc=1201000200000040
  [R2]   ehci_02_async_unmapped_qh         | PASS | rc=0 san=None usbsts=0x3014 usbcmd=0x80020
  [R2]   ehci_03_async_mmio_self_dma       | PASS | rc=0 san=None usbsts=0x3014
  [R2]   ehci_04_bad_qtd_iaad_and_resume   | PASS | rc=0 san=None usbsts1=0x1034 resumed_desc=1201000200000040
  [R2]   ehci_05_periodic_bad_qh_sitd      | PASS | rc=0 san=None sts_qh=0x1014 sts_sitd=0x1010
  [R2]   hda_01_format_churn_corb_bdl      | PASS | rc=0 san=None corbsts=0x1 corbctl=0x1 lpib=8064
  [R2]   ide_01_unstarted_srst_prestart    | PASS | rc=0 san=None prestart_word=0xcafe0002
  [R2]   ide_02a_slave_cd_srst_master      | PASS | rc=0 san=None cycles=6 layout=with_master
  [R2]   ide_02b_slave_cd_srst_nomaster    | PASS | rc=0 san=None cycles=6 layout=no_master
  [OPEN] trim_01_multirange_srst           | FAIL | deadlocked=True rc=-9 san=None
  [OPEN] trim_02_multirange_bmstop         | FAIL | deadlocked=True rc=-9 san=None
  [OPEN] uas_01_abort_task_stop_ep         | FAIL | mode=abort_task aborted=True rc=79 san=qemu-system-i386: ../src-r2/hw/usb/dev-uas.c:709: usb_uas_cancel_io: Assertion `!"canceled usb packet not found"' failed.
  [OPEN] uas_02_lun_reset_stop_ep          | FAIL | mode=lun_reset aborted=True rc=79 san=qemu-system-i386: ../src-r2/hw/usb/dev-uas.c:709: usb_uas_cancel_io: Assertion `!"canceled usb packet not found"' failed.
  [OPEN] uas_03_port_reset_stop_ep         | FAIL | mode=port_reset aborted=True rc=79 san=qemu-system-i386: ../src-r2/hw/usb/dev-uas.c:709: usb_uas_cancel_io: Assertion `!"canceled usb packet not found"' failed.
  [OPEN] uas_04_stop_ep_then_sync_datain   | FAIL | aborted=True rc=79 san=qemu-system-i386: ../src-r2/hw/usb/core.c:573: usb_packet_check_state: Assertion `!"usb packet state check failed"' failed.
SUMMARY [published-r2 (p3-0018, ASan+UBSan+LSan)]: Round-2=11/11  Open-Items=0/6

==================== candidates   (p3-0020, ASan+UBSan+LSan) ====================
  [R2]   trim_00_functional_complete       | PASS | rc=0 san=None bm_st=0x4 ide_st=0x50
  [R2]   uas_00_functional_hs_io           | PASS | rc=0 san=None read_word=0xcafe0003
  [R2]   ehci_01_ctrl_get_desc             | PASS | rc=0 san=None desc=1201000200000040
  [R2]   ehci_02_async_unmapped_qh         | PASS | rc=0 san=None usbsts=0x3014 usbcmd=0x80020
  [R2]   ehci_03_async_mmio_self_dma       | PASS | rc=0 san=None usbsts=0x3014
  [R2]   ehci_04_bad_qtd_iaad_and_resume   | PASS | rc=0 san=None usbsts1=0x1034 resumed_desc=1201000200000040
  [R2]   ehci_05_periodic_bad_qh_sitd      | PASS | rc=0 san=None sts_qh=0x1014 sts_sitd=0x1010
  [R2]   hda_01_format_churn_corb_bdl      | PASS | rc=0 san=None corbsts=0x1 corbctl=0x1 lpib=8064
  [R2]   ide_01_unstarted_srst_prestart    | PASS | rc=0 san=None prestart_word=0xcafe0002
  [R2]   ide_02a_slave_cd_srst_master      | PASS | rc=0 san=None cycles=6 layout=with_master
  [R2]   ide_02b_slave_cd_srst_nomaster    | PASS | rc=0 san=None cycles=6 layout=no_master
  [OPEN] trim_01_multirange_srst           | PASS | deadlocked=False rc=0 san=None
  [OPEN] trim_02_multirange_bmstop         | PASS | deadlocked=False rc=0 san=None
  [OPEN] uas_01_abort_task_stop_ep         | PASS | mode=abort_task aborted=False rc=0 san=None
  [OPEN] uas_02_lun_reset_stop_ep          | PASS | mode=lun_reset aborted=False rc=0 san=None
  [OPEN] uas_03_port_reset_stop_ep         | PASS | mode=port_reset aborted=False rc=0 san=None
  [OPEN] uas_04_stop_ep_then_sync_datain   | PASS | aborted=False rc=0 san=None
SUMMARY [candidates   (p3-0020, ASan+UBSan+LSan)]: Round-2=11/11  Open-Items=6/6

==================== candidates   (p3-0020, prod-no-san) ====================
SUMMARY [candidates   (p3-0020, prod-no-san)]: Round-2=11/11  Open-Items=6/6
```

In addition, on both `published-r2` and `candidates (p3-0020)`, all 7 upstream QEMU `qtest` suites passed with **0 sanitizer errors**: `ide-test` (`13/13`), `usb-hcd-ehci-test` (`6/6`), `usb-hcd-xhci-test` (`3/3`), `intel-hda-test` (`3/3`), `display-vga-test` (`6/6`), `test-filter-mirror` (`1/1`), `test-filter-redirector` (`2/2`), plus `tests/unit/test-block-iothread` (`22/22`) on `candidates`.

---

## 5. Sign-Off & Recommendations

1. **Published Round-2 series (`p3-qemu-902/0001`–`0018`, tree `1d6b7d59dcccc1ba4e454a0e3db8acfd3fe3fdf9`):** **18 / 18 PASS** (`0007`, `0013`, `0017`, `0018` independently verified by `gemini-4-carbon`; the three Fable-originated Round-2 code changes now have full opposite-family review).
2. **Candidate `0019` (`095c08a7ba68` multi-range TRIM deadlock fix) & Candidate `0020` (`usb-uas` packet-tracking fix):** Both are clean, minimal, regression-free, and proven pre-fix FAIL -> post-fix PASS in `patches/p3-candidates/`. If promoted into `p3-qemu-902` as `0019` and `0020`, they should receive a `claude-fable-5-2` cross-check to maintain dual-family sign-off on every staged commit (`0020`'s diff is identical in logic to Fable's own Round-1 optional `0003` proposal; `0019` is a faithful 4-commit upstream backport).

Reviewer: `gemini/gemini-4-carbon`
2026-12-09
