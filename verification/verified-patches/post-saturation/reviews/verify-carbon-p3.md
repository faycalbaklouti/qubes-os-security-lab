# Independent Technical QA & Threat-Model Verification (`gemini-4-carbon`) — Lane P3 QEMU 9.0.2 Stubdomain Patch Series (`0001..0017`)

- **Reviewer:** `gemini/gemini-4-carbon` (independent adversarial QA & threat-model verifier)
- **Reviewed Target (read-only):** `/srv/qubes-lab/runs/post-sat-20261204/p3-qemu/`
- **Verification Workspace:** `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p3/`
- **Baseline Verified Against:** `s2` Qubes OS R4.3 stubdomain QEMU `9.0.2` (`453651a3b33e866b2bf4215af1cefd4fc35108fb`)
- **Resource Envelope:** Build executed with `nice -n 10 ninja -j2` (`198%` CPU, peak RSS `432 MiB < 1 GiB`); stateful fuzz smoke capped at `<= 415.2 MB` RSS (`< 512 MB`). Zero modifications outside `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p3/`.

---

## 1. Executive Summary & Overall Verdict

1. **Patch Integrity & Baseline Application (`17/17 OK`):**
   - `sha256sum -c SHA256SUMS.txt` in `/srv/qubes-lab/runs/post-sat-20261204/p3-qemu/patches/final/` passed `17/17 OK`.
   - All 17 patches (`0001..0017*.patch`) applied cleanly with `git am --whitespace=error` onto the `s2` QEMU 9.0.2 baseline (`453651a3b33e866b2bf4215af1cefd4fc35108fb`) with zero whitespace or hunk warnings.
   - **15 of the 17 patches (`0001..0007` and `0009..0016`) passed technical QA with zero defects, leaks, or regressions**, including deep scrutiny of **Patch `0004`** (`ui/console.c` + `hw/display/vga.c` + `qubes-gui`).
2. **Real Issues Caught in Patches `0017` and `0008` (Fixed & Verified in `patches-fixed/`):**
   - **Patch `0017` (`hw/ide` stale BMDMA callback) — 1 live functional regression + 2 incomplete reset/guard gaps:**
     - **Regression (`qa_17a_atapi_dma_prestart`, FAIL -> PASS):** Calling `s->bus->dma->ops->set_inactive(s->bus->dma, false)` inside `ide_transfer_start_norecurse()` clears `BM_STATUS_DMAING` (`0x1 -> 0x0`) while leaving `bm->cmd & BM_CMD_START == 1`. When a guest pre-starts BMDMA (`BM_CMD_START | BM_CMD_READ`) *before* issuing `WIN_PACKETCMD` (`0xA0` with `DMA=1`)—a valid SFF-8038i ordering explicitly supported by `bmdma_start_dma()`—receiving the 12-byte ATAPI CDB via PIO clobbers `BM_STATUS_DMAING`, causing valid pre-started ATAPI DMA commands (`INQUIRY`, `READ(10)`, etc.) to **hang permanently**. Furthermore, clearing `dma_cb` inside `ide_transfer_start_norecurse()` is unnecessary because `DRQ_STAT | BUSY_STAT` already blocks drive-select (`0x1f6` in `ide_ioport_write()`) and non-reset commands (`ide_bus_exec_cmd()`) while `bm->dma_cb` is armed.
     - **Incomplete Reset Cleanup (`qa_17b_ide_bmdma_reset_cb`, FAIL -> PASS):** Patch `0017` cleared `bm->dma_cb` in `cmd_device_reset()` and `ide_perform_srst()`, but missed **`bmdma_reset()` (`hw/ide/pci.c:352`)**, where `bmdma_cancel()` only calls `bmdma_set_inactive()` when `BM_STATUS_DMAING` is set. An unstarted `WIN_READDMA`/`WIN_WRITEDMA`/ATAPI DMA (`BM_STATUS_DMAING == 0`) survived `ide_bus_reset()` / `system_reset`, executing unsolicited post-reset DMA once a non-DMA command (`WIN_FLUSH_CACHE`) set `bus->retry_unit` and `BM_CMD_START` was written.
     - **Asymmetric Callback Guard:** Patch `0017` guarded `ide_dma_cb()` (`hw/ide/core.c`) but omitted the matching `drive_kind` / `dma_cmd` / `DRQ_STAT` check in `ide_atapi_cmd_read_dma_cb()` (`hw/ide/atapi.c`).
   - **Patch `0008` (`hw/usb/dev-uas.c`) — 1 live `SIGABRT` crash + 1 SuperSpeed `tag == 0` queue wedge:**
     - **HighSpeed Stream Cancel `SIGABRT` (`qa_08a_uas_hs_stream_cancel`, FAIL -> PASS):** `usb_uas_handle_data()` checked `if (p->stream)` rather than `uas_using_streams(uas)` on `STATUS` and `DATA_IN`/`DATA_OUT` pipes. Attaching `usb-uas` at USB 2.0 HighSpeed (`uas_using_streams(uas) == false`), submitting a stream TRB (`p->stream = 1`), and issuing `CR_STOP_ENDPOINT` stored `p` in `uas->status3[1]` and then aborted QEMU at `hw/usb/dev-uas.c:709: usb_uas_cancel_io: Assertion '!"canceled usb packet not found"' failed`.
     - **SuperSpeed `tag == 0` Status Queue Wedge (`qa_08b_uas_ss_tag0_wedge`, FAIL -> PASS):** Both upstream `b7520c9a5912` and Patch `0008` checked `tag > UAS_MAX_STREAMS` without rejecting reserved `tag == 0` (UAS 1.0r04 Table 10). At SuperSpeed, `tag == 0` enqueues `st->stream == 0` onto `uas->results`; because `uas->status3[0]` is never populated (`if (p->stream)` skips `0`), `usb_uas_send_status_bh()` permanently wedges at the head of `uas->results` for all valid streams `1..16`.
   - Updated drop-in series exported in `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p3/patches-fixed/` (`0001..0017*.patch` + `SHA256SUMS.txt`), verified with `git am --whitespace=error`, compiled cleanly with `--enable-sanitizers --enable-werror` (`-j2`), and proven **`25/25 PASS`** across all 18 P3 tests + 7 new functional/adversarial QA tests (vs `21/25 PASS, 4 FAIL` on P3's original binary) plus 0-crash stateful fuzzing.
3. **Reachability & Threat-Model Confirmation (`02-outside-threat-model-worth-fixing`):**
   - All 17 patches are confirmed **non-QSB (`advisories/02-outside-threat-model-worth-fixing/`)**: every Qubes OS 4.3.2 HVM runs its QEMU 9.0.2 device model inside a dedicated, per-VM unprivileged Linux stubdomain (`<vmname>-dm`) with `-sandbox on,obsolete=deny,elevateprivileges=deny,spawn=deny,resourcecontrol=deny`, and no guest -> `dom0`, guest -> `gui-daemon`, guest -> NetVM, or cross-VM escape is demonstrated.
   - Accurate Qubes OS 4.3.2 device instantiation reachability is documented below (including an important precision note on `lsi53c895a` + `scsi-hd` and `intel-hda` from `libxl_dm.c` and `qubes-vmm-xen-stubdom-linux/rootfs/init`).

---

## 2. Deep Technical Scrutiny of Patches `0004`, `0008`, and `0017`

### 2.1 Patch `0004` (`ui/console.c`, `hw/display/vga.c` + `qubes-gui`) — **PASS (No Defects)**

- **Allocation failure & `xen_refs` lifetime (`ui/console.c`):**
  - When `qubesgui_alloc_surface_data(width, height, &surface->xen_refs)` rejects `width > MAX_WINDOW_WIDTH (16384)` or `height > MAX_WINDOW_HEIGHT (6144)` (or grant allocation fails), it frees `*refs` internally and returns `NULL`. Patch `0004` cleanly frees `surface` and returns `NULL` instead of aborting on `assert(data != NULL)`.
  - When `allocated_xen_refs` is true and `pixman_image_create_bits()` succeeds, `f3cbcbfaa` (`s2`) registers `qubesgui_free_image_data` so unreferencing the previous surface during valid mode switches unshares all grant pages (`xengntshr_unshare`) and frees `xen_refs`.
- **Interaction with Patches `0001..0003` and valid/rejected VBE mode transitions (`hw/display/vga.c`):**
  - **Valid VBE switches (`640x480x32` -> `1024x768x32` -> `1280x720x16` -> `1024x768x32`):** `qemu_console_resize()` allocates the exact new grant-backed surface, `surface_width`/`surface_height` match `disp_width`/`height`, and full frames render normally.
  - **Rejected VBE mode (`1024x6145x32`) -> Screen Blanking (`GMODE_BLANK`):** `vga_draw_graphic()` sets `s->last_scr_height = 6145` before `qemu_console_resize()` fails and retains the `1024x768` surface. When the guest subsequently blanks the screen (`PAS=0`), `vga_draw_blank()` is safe **specifically because Patch `0003` (`35164929cfa3`) replaced `s->last_scr_width`/`s->last_scr_height` with `surface_width(surface)`/`surface_height(surface)`**, zeroing only the retained `1024x768` surface rather than overflowing `6145` lines into the `PROT_NONE` grant guard page.
  - **Fallback to identical prior valid mode (`1024x768` -> rejected `1024x6145` -> fallback `1024x768`):** Because Patch `0004` resets `s->last_width = -1; s->last_height = -1;` (and `s->last_text_width = -1; s->last_text_height = -1;` in `vga_draw_text()`) on resize failure, falling back to the exact retained `1024x768` dimensions still triggers `full_update = 1` and repaints cleanly.
  - **Empirical proof (`qa_04_vga_modes_lsan`):** Verified live under ASan + LeakSanitizer + `P3_SHIM_VERBOSE=1` (`logs/qa_vga_modes_lsan-p3-orig.log`): 0 crashes, 0 guard-page hits, 0 leaked grant/heap allocations.

### 2.2 Patch `0017` (`hw/ide`: BMDMA Callback & ATAPI DMA) — **DEFECTS FOUND & FIXED**

- **Defect 17-A — Regression on Valid SFF-8038i Pre-Started ATAPI DMA (`qa_17a_atapi_dma_prestart`):**
  - **Root cause:** Patch `0017` added `s->bus->dma->ops->set_inactive(s->bus->dma, false)` to `ide_transfer_start_norecurse()` (`hw/ide/core.c:573`). In `hw/ide/pci.c:325`, `bmdma_set_inactive(dma, false)` clears both `bm->dma_cb = NULL` and `bm->status &= ~BM_STATUS_DMAING`. Under SFF-8038i (and `bmdma_start_dma()` in `hw/ide/pci.c:208`), a guest driver may write `BM_CMD_START | BM_CMD_READ` (`0x09`) *before* issuing `WIN_PACKETCMD` (`0xA0`, `feature = 0x01` `DMA=1`). Because `cmd_packet()` receives the 12-byte SCSI CDB via PIO (`ide_transfer_start()`), Patch `0017` cleared `BM_STATUS_DMAING` (`0x1 -> 0x0`) while leaving `bm->cmd == 0x09`. Once the 12-byte CDB completed, `ide_start_dma()` saw `BM_STATUS_DMAING == 0` and never started DMA, and re-writing `BM_CMD_START` was ignored by `bmdma_cmd_writeb()` (`(val & BM_CMD_START) == (bm->cmd & BM_CMD_START)`).
  - **Why the `ide_transfer_start_norecurse()` hunk was also redundant:** Whenever `bm->dma_cb` is armed (`ide_sector_start_dma`, `ide_atapi_cmd_reply`, `ide_atapi_cmd_read_dma`), `DRQ_STAT` is set on the active `IDEState`. `ide_ioport_write()` (`hw/ide/core.c:1314`) ignores writes to `reg_num != 7` (blocking drive-select `0x1f6`) while `BUSY_STAT | DRQ_STAT` is set, and `ide_bus_exec_cmd()` (`hw/ide/core.c:2190`) rejects all commands except `WIN_DEVICE_RESET`. Thus `DRQ_STAT` cannot be cleared or bypassed without a reset.
- **Defect 17-B — Stale `bm->dma_cb` Surviving `bmdma_reset()` (`qa_17b_ide_bmdma_reset_cb`):**
  - **Root cause:** In `hw/ide/pci.c:344-358`, `bmdma_reset()` calls `bmdma_cancel(bm)`, which only invokes `bmdma_set_inactive()` if `bm->status & BM_STATUS_DMAING` is set. An unstarted `WIN_READDMA`/`WIN_WRITEDMA`/ATAPI DMA (`BM_STATUS_DMAING == 0`) left `bm->dma_cb` non-NULL across `ide_bus_reset()` / `system_reset`, allowing a post-reset non-DMA `WIN_FLUSH_CACHE` + `BM_CMD_START` to fire stale DMA on an idle drive.
- **Defect 17-C — Symmetric Guard in `ide_atapi_cmd_read_dma_cb()` (`hw/ide/atapi.c`):**
  - Added `!s->blk || s->drive_kind != IDE_CD || !(s->status & DRQ_STAT) || s->dma_cmd != IDE_DMA_ATAPI` to `ide_atapi_cmd_read_dma_cb()` and added `!(s->status & DRQ_STAT)` to `ide_dma_cb()`, ensuring neither DMA callback can ever run on an idle (`DRQ_STAT == 0`) or mismatched drive.

### 2.3 Patch `0008` (`hw/usb/dev-uas.c`) — **EDGE CASES FOUND & FIXED**

- **Defect 08-A — HighSpeed Stream Cancel `SIGABRT` (`qa_08a_uas_hs_stream_cancel`):**
  - **Root cause:** `usb_uas_handle_data()` gated `uas->status3[p->stream]` and `uas->data3[p->stream]` on `if (p->stream)` rather than `uas_using_streams(uas)`. On a HighSpeed-attached `usb-uas` device (`uas_using_streams(uas) == false`), configuring xHCI streams (`max_pstreams = 1`), queuing a TRB on Stream `1`, and issuing `CR_STOP_ENDPOINT` aborted QEMU with:
    `qemu-system-i386: ../../src/qemu/hw/usb/dev-uas.c:709: usb_uas_cancel_io: Assertion '!"canceled usb packet not found"' failed.` (`logs/check-uas-hs.log`).
  - **Fix:** Reject `(!uas_using_streams(uas) && p->stream)` via `goto err_stream` (`USB_RET_STALL`) on `UAS_PIPE_ID_STATUS` and `UAS_PIPE_ID_DATA_IN`/`DATA_OUT`.
- **Defect 08-B — SuperSpeed Reserved `tag == 0` Status Queue Wedge (`qa_08b_uas_ss_tag0_wedge`):**
  - **Root cause:** UAS 1.0r04 Section 6.2.1 Table 10 reserves Tag `0`. Allowing `tag == 0` at SuperSpeed (`uas_using_streams(uas) == true`) queues `st->stream == 0` at `QTAILQ_FIRST(&uas->results)`, while `uas->status3[0]` is never populated (`if (p->stream)` skips `0`), permanently wedging `usb_uas_send_status_bh()` so subsequent valid Stream `1..16` responses are never delivered (`ffffffffffffffff` in `qa_08b_uas_ss_tag0_wedge`).
  - **Fix:** Reject `tag == 0 || tag > UAS_MAX_STREAMS` when `uas_using_streams(uas)` is true in both `usb_uas_command()` and `usb_uas_task()`, and tighten the status assertions to `assert(st->stream >= 1 && st->stream <= UAS_MAX_STREAMS)`.

---

## 3. Qubes OS 4.3.2 Reachability & Threat-Model Classification (`0001..0017`)

### 3.1 Threat-Model Placement (`02-outside-threat-model-worth-fixing`, Non-QSB)

In Qubes OS 4.3.2, every HVM's QEMU 9.0.2 device model runs inside a **dedicated, single-purpose unprivileged Linux stubdomain (`<vmname>-dm`)** launched by `qubes-vmm-xen-stubdom-linux/rootfs/init` with `-sandbox on,obsolete=deny,elevateprivileges=deny,spawn=deny,resourcecontrol=deny`.
- **Self-DoS findings (`abort()`, `SIGFPE`, NULL deref, ioreq spin/livelock, heap leak):** Crashing or stalling `<vmname>-dm` affects only the attacking HVM itself.
- **Intra-stubdomain memory corruption / overread (`panning_buf` OOB, text-mode OOB past page-exact `gntalloc` surface, `lsi53c895a` UAF, `scsi-disk` 60 KiB heap overread to guest disk, `i8257` verify buffer, `CVE-2026-118490` short-frame padding):** Xen grant tables strictly bound shared GUI pages to the granted page count (so `vga_draw_text` OOB hits stubdomain virtual memory / unmapped guard VMA, not ungranted `gui-daemon` memory), `gui-daemon` parses stubdomain messages as untrusted (`untrusted_len`), and `<vmname>-dm` holds backends only for that single HVM. Because **no guest -> `dom0`, guest -> `gui-daemon`, guest -> NetVM, or cross-VM escape is demonstrated**, **all 17 patches are non-QSB hardening (`advisories/02-outside-threat-model-worth-fixing/`)**.

### 3.2 Per-Patch Qubes OS 4.3.2 Reachability Audit

Verified directly against Xen `4.19.6-6` `tools/libs/light/libxl_dm.c` and `qubes-vmm-xen-stubdom-linux` (`rootfs/init`, `helpers/qusb.sh`):

| Patch | Component / Files | Qubes OS 4.3.2 Instantiation & Reachability | QA Verdict |
|---|---|---|---|
| `0001` | `hw/display/vga.c` (`CVE-2026-17516`) | **Default-instantiated in every HVM** (`libxl_dm.c`: `-device VGA,vgamem_mb=...` + `-display qubes-gui`) | **PASS** |
| `0002` | `hw/display/vga.c`, `vga_int.h` (`CVE-2026-77913`) | **Default-instantiated in every HVM** (`std VGA` + page-exact `qubes-gui` grant surface) | **PASS** |
| `0003` | `hw/display/vga.c` (`CVE-2026-97889`) | **Default-instantiated (`std VGA`)** — defense-in-depth (also essential to bound `vga_draw_blank` after Patch `0004` surface rejection!) | **PASS** |
| `0004` | `ui/console.c`, `hw/display/vga.c` | **Default-instantiated in every HVM** (`std VGA` VBE `YRES > 6144` / double-width `> 16384` + `qubes-gui`) | **PASS** |
| `0005` | `hw/usb/core.c` (`do_parameter`) | **Default-instantiated** (`nec-usb-xhci` added by `rootfs/init` whenever `/bin/qrexec-agent` exists; `usb-ehci` + `usb-tablet` added by `libxl_dm.c`) | **PASS** |
| `0006` | `hw/usb/hcd-xhci.c`, `hcd-xhci-pci.c` | **Default-instantiated in standard HVMs** (`rootfs/init` adds `-device nec-usb-xhci,id=xhci` in `stubdom-linux-full`) | **PASS** |
| `0007` | `hw/usb/hcd-ehci.c`, `host-libusb.c` | **`usb-ehci`: default-instantiated** (`usb-tablet` bus); **`usb-host` (`host-libusb.c`): dynamically attached** via `helpers/qusb.sh` on `qvm-usb` attach | **PASS** |
| `0008` | `hw/usb/dev-uas.c` | **Compiled-in-only (NOT instantiated)** — neither `libxl_dm.c`, `rootfs/init`, nor `qusb.sh` instantiates `usb-uas` unless custom `dm-args` are configured | **FIXED** (`patches-fixed/0008*`) |
| `0009` | `hw/scsi/lsi53c895a.c` | **Default-instantiated on Linux HVMs / read-only block attaches** (`libxl_dm.c:1367` adds `-device lsi53c895a` whenever any disk is `sd*` or `!readwrite`, which includes Qubes' default read-only `xvdd` kernel-modules disk; omitted only on `kernel=''` HVMs with all-RW `hd*` disks) | **PASS** |
| `0010` | `hw/scsi/scsi-disk.c` | **Default-instantiated on Linux HVMs / read-only block attaches** (`libxl_dm.c:1983` adds `scsi-hd` alongside `lsi53c895a`; note P3's test drove `scsi-hd` via `usb-uas`, but `scsi-hd` itself is reachable via `lsi53c895a`) | **PASS** |
| `0011` | `hw/ide/{core,atapi,trace-events}`, `ide-dev.h` | **`piix3-ide` + `ide-hd`: default-instantiated in every HVM** (`xenfv`/`pc`); **`ide-cd`: instantiated when CD-ROM/ISO is attached** (`qvm-start --cdrom` / `hdc:cdrom`); `post_load` hunk is migration-only | **PASS** |
| `0012` | `hw/display/cirrus_vga_rop2.h` | **Compiled-in-only / non-default** (`cirrus-vga` requires explicit non-default video model override; Qubes R4.3 uses `std VGA`) | **PASS** |
| `0013` | `hw/audio/{hda-codec,intel-hda,sb16}.c`, `audio/audio.c` | **`intel-hda` + `hda-duplex`: default-instantiated when audio is enabled** (`audiovm` set, default on Qubes HVMs/AppVMs); **`sb16.c` `post_load`: non-default & migration-only** | **PASS** |
| `0014` | `hw/dma/i8257.c`, `mc146818rtc.c`, `pci_host.c`, `msix.c` | **Default-instantiated core PC/PCI devices** on every `xenfv` HVM (`i8257` verify read requires an ISA DMA consumer such as `fdc` or `sb16`) | **PASS** |
| `0015` | `net/{net,eth}.c`, `include/net/eth.h` | **Default-instantiated in every networked HVM** (`rtl8139` default NIC + `tap` on `br0`) | **PASS** |
| `0016` | `hw/xen/{xen-hvm-common,xen-mapcache}.c`, `system/physmem.c` | **Default-active in every Xen HVM stubdomain** (core Xen ioreq, buffered iopage, and foreign RAM mapcache paths) | **PASS** |
| `0017` | `hw/ide/{core,atapi,pci}.c` | **`piix3-ide` + `ide-hd`: default-instantiated in every HVM**; cross-drive `ide-hd` + `ide-cd` path reachable when CD-ROM is attached (`--cdrom`), and `bmdma_reset` path affects single-disk `ide-hd` as well | **FIXED** (`patches-fixed/0017*`) |

---

## 4. Deterministic Pre/Post Verification Matrix (`p3-final` vs `carbon-fixed`)

Executed via `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p3/run_full_qa_matrix.py` under ASan + UBSan (+ LSan on leak tests) with `-display qubes-gui,domid=0` and `libgntshr_shim.so`:

| Test ID | Target / Scenario | `p3-final` (`p3-qemu/patches/final`) | `carbon-fixed` (`patches-fixed/`) |
|---|---|---|---|
| `p3_01_vga_pan` .. `p3_17_ide_stale_dma_cb` (18 tests) | All 18 original Lane P3 reproducers (`0001..0017`) | **18/18 PASS** | **18/18 PASS** |
| `qa_04_vga_modes_lsan` | Valid VBE switches -> rejected `YRES=6145` -> blank -> identical `1024x768` fallback -> text (ASan+LSan) | **PASS** | **PASS** |
| `qa_11_ide_hd_bmdma` | Valid `ide-hd` BMDMA `WIN_WRITEDMA` + pre-started `WIN_READDMA` 512B integrity | **PASS** | **PASS** |
| `qa_11_atapi_dma_standard` | Valid standard ATAPI DMA (`WIN_PACKETCMD` `DMA=1` `READ(10)` 2048B, `BM_CMD_START` after CDB) | **PASS** | **PASS** |
| `qa_17a_atapi_dma_prestart` | Valid SFF-8038i ATAPI DMA (`BM_CMD_START` written *before* `WIN_PACKETCMD` `DMA=1` `INQUIRY`) | **FAIL** (hung: `BM_STATUS_DMAING` `0x1 -> 0x0`) | **PASS** (`QEMU DVD` 36B DMA verified) |
| `qa_17b_ide_bmdma_reset_cb` | Unstarted `WIN_READDMA` -> `system_reset` (`bmdma_reset`) -> `WIN_FLUSH_CACHE` -> `BM_CMD_START` | **FAIL** (unsolicited post-reset DMA executed) | **PASS** (`bm->dma_cb` cleared on reset) |
| `qa_08a_uas_hs_stream_cancel` | HighSpeed `usb-uas` + xHCI Stream `1` async status + `CR_STOP_ENDPOINT` | **FAIL** (`SIGABRT` in `usb_uas_cancel_io:709`) | **PASS** (rejected with `USB_RET_STALL`) |
| `qa_08b_uas_ss_tag0_wedge` | SuperSpeed `usb-uas` `tag=0` Task Mgmt IU followed by valid `tag=1` on Stream `1` | **FAIL** (`uas->results` wedged; Stream `1` starved) | **PASS** (`tag=0` dropped; Stream `1` `0400000100000009` delivered) |
| **Total** | **25 deterministic `qtest` checks** | **21/25 PASS (4 FAIL)** | **25/25 PASS (0 FAIL)** |

Additional stateful ASan/UBSan fuzzing smoke test on `carbon-fixed` (`build-asan/qemu-system-i386`):
- `fuzz:vga`: `1,807` iterations, `12.0s`, `379.9 MB` RSS, **0 crashes / 0 sanitizer hits**
- `fuzz:xhci`: `126,287` iterations, `12.0s`, `415.2 MB` RSS, **0 crashes / 0 sanitizer hits**
- `fuzz:ide`: `73,283` iterations, `12.0s`, `403.8 MB` RSS, **0 crashes / 0 sanitizer hits**

---

## 5. Updated Patch Series (`patches-fixed/`) & `SHA256SUMS.txt`

All 17 patches in `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p3/patches-fixed/` apply cleanly with `git am --whitespace=error` onto `453651a3b33e866b2bf4215af1cefd4fc35108fb` (`0001..0007` and `0009..0016` have identical code diffs to `p3-qemu/patches/final/`; `0008` and `0017` carry the verified fixes above):

```text
1a948cd6a1039fdc2b7757a84b3d12d7908e1b82c39ff09de7c9c2c92da487ff  0001-hw-display-vga-fix-panning_buf-OOB-after-text-graphi.patch
5d5f9b89e6220fbcf923bcdf0200652c0f10cf19e956f2e89b4fa4c1903b365e  0002-hw-display-vga-fix-text-mode-OOB-write-after-a-graph.patch
797494b58352a980d6c3fe9874cc0eec694d517742833723f22daed99ddca298  0003-hw-display-vga-check-surface-size-before-drawing-gra.patch
b84f28fff434dc29c066b9b6b6b0ae7863dfc67efa5cbcfb7605f67470d52230  0004-ui-console-hw-display-vga-handle-Qubes-GUI-surface-a.patch
46672ad330f8c45bd766d99650019a5ef9b9eac6367f66af0c296ff41a1898f7  0005-hw-usb-core-avoid-assert-in-do_parameter-when-setup_.patch
4ead35888ff399198926d1740917362a5b0449a2c35d2228a46795bc1b651779  0006-hw-usb-hcd-xhci-check-sgl-error-modulo-MSI-vector-va.patch
2f235f3edd13fc3f08d7953a46437cbd92bc5e8ce5a4f4b22e7e989478731453  0007-hw-usb-hcd-ehci-host-libusb-check-EHCI-DMA-errors-an.patch
7c7c8b3e03dc5f659272215d1a20795a5dae3470ee1c4e36f09c771be04ea923  0008-hw-usb-dev-uas-fix-heap-OOB-in-command-task-mgmt-IUs.patch
d7a0117b406480d6e74e40539c057ed009587b86896b7e4d9a31745ebbe920af  0009-hw-scsi-lsi53c895a-fix-cancelled-request-UAF-in-MSGO.patch
78a26b4a35f3e64015fdcf986207e5ec06dc4e429c22040639f32f7f575e3862  0010-hw-scsi-scsi-disk-fix-WRITE-SAME-60-KiB-heap-OOB-rea.patch
bc78494624f72f5e275120a69caf8a3993d7bc6a0a2dd293015b65833511878e  0011-hw-ide-fix-cancel-DMA-NULL-deref-prepare_buf-assert-.patch
4001e2ba13470e2a072dee9a0d19072dcdf3df42f3ab422cb25bc54422a4f576  0012-hw-display-cirrus_vga-fix-packed-24-color-expansion-.patch
b6d9c5e633df32f9e183758ea8e28e995bc46400420ed80d65c2a8926f8ee53e  0013-hw-audio-audio-fix-HDA-timer-leak-check-CORB-BDL-DMA.patch
b8991cf92db80c90a542cfbdd179c1b3d848d2947a1b99243856cc744f9d591a  0014-hw-dma-i8257-hw-rtc-mc146818rtc-hw-pci-zero-verify-D.patch
6fbebb6ee9bdc4fc8540c008b522e6334bda640eb5b1b4f81d60aa68ac69e20c  0015-net-pad-short-packets-consistently-across-backends-C.patch
b3cf46ed4e9dbbefec6b7b8885e24b452fc424231e0805d8e6deb4dd5ea62c47  0016-hw-xen-system-physmem-bound-ioreq-rep-count-avoid-bu.patch
1448f1af59f50589c52c13d88b3d03c27e7330aed95e0d31dfae50c1dcb80532  0017-hw-ide-clear-stale-BMDMA-callback-across-resets-and-.patch
```
