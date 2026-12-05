# Defensive QA review: P3's 17 QEMU 9.0.2 patches for the Qubes R4.3 stubdomain

- **Reviewer:** `verify-opus-p3` (`anthropic/claude-opus-5-5`), 2026-12-05
- **Inputs (read-only):** `p3-qemu/report.md`, `p3-qemu/patches/final/0001..0017*.patch` (`sha256sum -c`: 17/17 OK), `p3-qemu/build/asan/qemu-system-i386` (sha256 `7d56fbb1…60e2da`).
- **Workspace:** everything below lives in `/srv/qubes-lab/runs/post-sat-20261204/verify-opus-p3/`. Builds ran at `-j2`; peak RSS was 279 MB for the minimal builds and 443 MB for the full ASan builds, all under the 1 GiB limit. No live dom0, `/srv/qubes-lab/repos` or `/srv/qubes-lab/tracker` access. The only reads outside this directory were the P3 inputs and a read-only copy of the Xen sysroot (3.7 MB) that the P3 binary was linked against.

## 1. Bottom line

| # | Question | Answer |
|---|---|---|
| 1 | Are the 14 backports correctly attributed? | **Yes.** All 53 cited upstream commits exist on QEMU `master` (`1774f2209b91`, 2026-12-04). None is already in any 9.0.x release. Authors, subjects, CVE IDs and the stable-release claims for 0001–0003 match upstream. Two small credit nits (§3). |
| 2 | Are they faithful, with no missing prerequisite hunks? | **Yes for runtime code.** Deviations are API-rename ports, dropped comments, dropped non-x86 hunks, and two additions beyond upstream that P3 documents. **One companion commit is missing:** upstream shipped the test fix `f996ee991c` together with 0015's `f448e6d9cf0a`. Without it, QEMU 9.0.2's own `test-filter-mirror`/`test-filter-redirector` fail. Backport provided as `patches-fixed/0015a-…` (A/B tested). |
| 3 | Does new patch **0017** (IDE) regress normal guests? | **Yes, a functional regression.** It fixes the crash, but a guest that sets the bus-master Start bit *before* the ATAPI PACKET command (or before a software reset) never gets its DMA transfer. It also clears the bus-master "Active" status bit whenever a PIO transfer starts with no DMA request in flight. Mainstream drivers I checked (Linux libata, BSD, ReactOS/UniATA) use a different order. Windows was not checked. **Corrected `patches-fixed/0017-v2-…`** fixes the same crash without the regression (A/B/C tested on bit-exact IDE sources, and on a full Qubes-tree build, §5.3). |
| 4 | Does new patch **0008** (usb-uas) behave correctly? | **Yes.** The twin bug is real on upstream `master` (assertion abort) and on 9.0.2 (out-of-bounds access). The fix rejects bad tags before anything is allocated, so there's nothing to clean up. `tag == 0` and `tag == 16` stay in bounds as upstream intends. Functional task-management tests pass (§5.2). |
| 5 | Does new patch **0004** (VGA / Qubes GUI) regress normal guests? | **No regression found** for GETCAPS, common modes, 4K, 5K, dual-4K (7680×2160 and 3840×4320), the 6144-line limit, or text-mode fallback. **But its premise is wrong for shipping R4.3:** the "four VBE writes abort every R4.3 HVM" trigger only exists with the lab's *own* earlier gui-agent patch. On a full stock-R4.3 build (B2: 9.0.2 + Qubes `v4.3.4` + stock gui-agent), P3's exact trigger (VBE 8×6145) just gets a surface and QEMU keeps running. Stock code reaches the assert only through allocation failure, reproduced here with a grant-limit shim. Residual issues are listed in §5.1. |
| 6 | Do QEMU's own qtests still pass? | **Yes.** 22 upstream 9.0.2 suites against the P3 binary: all pass once `0015a` is applied, with **0 sanitizer reports** from patched code. One pre-existing, unrelated report shows up only when starting the PCI-less `isapc` machine (fixed upstream by `bd0e501e1a`, not guest-reachable). |
| 7 | Threat-model placement? | **All 17 belong in `02-outside-threat-model-worth-fixing`.** None meets the QSB bar: in every case the HVM can at most crash, corrupt or read its own stubdomain device model. |

## 2. Freshness and exact baseline

- **Upstream:** a fresh clone of `gitlab.com/qemu-project/qemu`. `master` = `1774f2209b91` (2026-12-04 08:23 −0800), the same commit the report audited.
- **What R4.3 ships:** `yum.qubes-os.org/r4.3/{current,current-testing}` carry `xen-hvm-stubdom-linux-4.3.4` (QEMU **9.0.2**). `security-testing` carries no stubdom package. Qubes `main` moved to **QEMU 11.1.3** (`v4.4.0`, 2026-11-29), but that is not in any R4.3 repository yet. So 9.0.2 is the correct baseline for R4.3 today.
  - Forward-looking: 37 of the 53 upstream fixes are already in 11.1.3 (31 via v11.1.0, 6 via stable-11.1 cherry-picks). Still needed on 11.1.3: `7e078153c7a8`, `8b604732242e`, `2b2a0e4f465a`, `911788a27918`, `1332990194b5`, `f2a3eb6bcf80`, the nine 0015 commits, `bc1237db3472`, plus the 0008 twin fix and 0017 (`logs/fixes-vs-qemu-11.1.3.txt`).
- **Bit-exact baseline reconstruction:**
  1. Start from the `qemu-9.0.2.tar.xz` release tarball. It matches the upstream `v9.0.2` tag: 10,104 files identical, and the 7 differences are subproject symlinks.
  2. Apply Qubes `qubes-vmm-xen-stubdom-linux` `v4.3.4` `qemu/patches/series` and add gui-agent `qubes-gui-agent-xen-hvm-stubdom@397b35c`.
  3. Apply the lab's published `11326a–d` and s2 `01c/03/04/05` patches.

  The result reproduces **31/31 pre-image blobs** named in the patches' `index` lines. `git am` of the 17 patches then reproduces **31/31 post-image blobs**. So every line reviewed below is the code P3 built (`src/base-exact`, branch `p3-series`).

## 3. Attribution (all 53 upstream SHAs; full table in `logs/attribution.tsv`)

| Patch | Upstream commits (first release containing them, author) | Verdict |
|---|---|---|
| 0001 | `95687639e647` (v11.1.0, Lureau; co-signed by Warisjeet Singh) | ✔. CVE-2026-17516 is in the upstream message. Cherry-picks verified in v10.0.13 and v11.0.4. |
| 0002 | `418396be8013` (v11.2.0-rc0, Singh) | ✔. CVE-2026-77913. Cherry-picks verified in v10.0.14, v11.0.5 and v11.1.2. |
| 0003 | `35164929cfa3` (v11.2.0-rc0, Lureau) | ✔. CVE-2026-97889. Cherry-picks verified in v10.0.15 and v11.1.3. |
| 0004 | `7e078153c7a8` (v11.2.0-rc0, Lureau) plus new Qubes code | ✔ for the upstream part. It is ported to 9.0.2's `dpy_gfx_update()` because upstream later renamed it `qemu_console_update()`. |
| 0005 | `68809288c7e5`, `a525551d86ae` (v11.1.0-rc2) | ✔ |
| 0006 | `92abc3c51ebb`, `bb5b7fced6b5`, `8b604732242e`, `aca4967567aa` | ✔. Nit: `aca4967567aa`'s author address is `akihiko.odaki@daynix.com`, not the one in the patch header. |
| 0007 | `2b2a0e4f465a`, `911788a27918`, `e1b7f5e2a671` | ✔ (see §4 for the adaptation) |
| 0008 | `b7520c9a5912`, `15700a66ecb5` plus the new twin fix | ✔ |
| 0009 | `64807c84e83f`, `1ca38f84e194`, `7c7aaaa342b5`, `d459131ff590`, `5297a0fc6531` (Bonzini) | ✔ |
| 0010 | `d149a11c6c82`, `e2da3d92744d`, `d30254aec931`, `0f410adf6b0d` (Bonzini) | ✔ |
| 0011 | `9b899ddb2706`, `443e02410695`, `59c1d3113668`, `1332990194b5`, `f2a3eb6bcf80` | ✔. Nit: on `f2a3eb6bcf80` Philippe Mathieu-Daudé is the *committing maintainer* (Signed-off-by), not an original author. |
| 0012 | `aefeecb413a8`, `27d14251b904` (Maydell) | ✔ |
| 0013 | `f27206ceedbe`, `6d6e23361fc7`, `5ddd6c8dc849`, `cb1e8c18df62` | ✔ |
| 0014 | `03071f99a3e1`, `4b6c088c88cc`, `c7209c567181`, `42e2a7a0ab23` | ✔ |
| 0015 | `f448e6d9cf0a` (CVE-2026-118490, #2362) plus 8 `net/eth.c` commits (v11.2.0-rc1) | ✔ attribution. ✘ missing companion `f996ee991c` (§4). |
| 0016 | `bc1237db3472`, `410b4d560dfa`, `a4b20f737cda`, `596ccccdbfa1`, `2dbaf58bbe78` | ✔ |

## 4. Backport fidelity (mechanical diff: upstream diff applied to the exact pre-patch tree vs P3's result; `work/fidelity/NNNN/deviation.diff`)

| Patch | Deviation from upstream | Assessment |
|---|---|---|
| 0001, 0005, 0009, 0016 | None, or whitespace, braces and comments only. | Faithful |
| 0002, 0003 | Hunks rejected only because of API renames (`qemu_console_text_*` ↔ 9.0.2 `dpy_text_*`; `allocate_surface`/`surface_is_allocated` ↔ `share_surface`/`is_buffer_shared`). P3's hand ports match line by line. | Faithful |
| 0006 | Keeps the s2 baseline's `.memory = 1` DMA attribute inside the new `xhci_read_dcbaa()`. | Faithful; consistent with the baseline |
| 0007 | (a) Upstream's `911788a27918` relies on the intermediate `cdc3840afd` ("make get_dwords() return bool"), which P3 did not take. P3 instead tests `get_dwords() < 0`, which is correct for 9.0.2's int-returning helper. (b) P3 *adds* `.memory = 1` to EHCI descriptor DMA (beyond upstream, documented). (c) `e1b7f5e2a671`'s bounds check is already in the lab's `848aea3be`, so only the `bInterfaceNumber` hunk is new. | Correct adaptation |
| 0010 | Drops upstream's `hw/m68k/q800.c` compat hunk (m68k is not built for i386). | Harmless for Qubes; restore it if reused for a multi-target build |
| 0011 | Drops a comment and the `hw/ide/macio.c` debug-format hunk (PowerMac-only, compiled out). Widening `IDEState.lba` to `int64_t` is safe: no VMState field references it, and the tree compiles with `-Werror`. | Harmless |
| 0012 | Upstream's explanatory comments dropped; code identical. | Faithful |
| 0013 | `intel-hda.c` CORB/BDL DMA-error handling is P3's own addition. The new `bpl = NULL` path is safe because `intel_hda_xfer()` returns early when `bpl == NULL`. | OK (P3 addition, documented) |
| 0014 | P3 fixes upstream's `PCI_DPRINTF` in `pci_host_config_read_common()`, which references a non-existent `val` and would break `DEBUG_PCI` builds. | Better than upstream |
| 0015 | `net.h`/`tap.c` hunks are N/A in 9.0.2 (`qemu_net_client_setup()` is static and tap uses `qemu_new_net_client()`). `SCTP_COMMON_HEADER_LEN` was moved between a doc comment and its prototype (cosmetic). **Missing companion `f996ee991c`**, see below. | Runtime faithful; tests break without 0015a |

**0015 companion evidence (deterministic A/B, unchanged P3 binary):** 9.0.2's `test-filter-mirror` fails `len == sizeof(send_buf)` with `(60 == 22)`, and `test-filter-redirector` fails with `(60 == 8)`. This is because 0015 now pads short frames before netfilters see them, which upstream considers correct. With `patches-fixed/0015a` (upstream `f996ee991c`, minus the `test-filter-buffer.c` hunk, since that test doesn't exist in 9.0.2) both pass. Logs: `logs/qtest/test-filter-*.{without,with}-0015a.tap`.

## 5. The three new patches

### 5.1 Patch 0004: std VGA / Bochs VBE vs the Qubes GUI surface allocator

**Root cause, corrected.** The commit message says `qubesgui_alloc_surface_data()` rejects heights above `MAX_WINDOW_HEIGHT` (6144).

- **Shipping R4.3** gui-agent `397b35c` has **no** such check. It returns NULL only when `calloc`, `xengntshr_open` or `xengntshr_share_pages` fail.
- The check, and the error string that P3's pre-fix log prints (`Invalid surface allocation dimensions 8x6145!`), come from the lab's own earlier patch `s2-qemu-stubdom/01-qubes-gui-agent-xen-hvm-stubdom-r43.patch` (`90b0c595`, 2026-12-04). So the demonstrated "four VBE writes abort the stubdomain" is a **regression introduced by the lab patch stack**, which 0004 then repairs.
- **Confirmed on a full stock-R4.3 ASan build (B2).** VBE 8×6145 and 1024×6145 both produce surfaces and QEMU keeps running (`logs/vga-regress/stock-r43/B2a_*`). The same build, *without* 0004, aborts with `Assertion 'data != NULL'` when a grant-limit shim refuses a 16375-page surface (`B2b_*`).
- In stock R4.3, `assert(data != NULL)` stays reachable only through real allocation failure. That is plausible with large VBE modes in the 144 MiB stubdomain (128 + 16 MiB): a 16 MiB VRAM allows a 16000×1048×8 bpp mode, which needs a 64 MiB surface. This is **not demonstrated live**; only emulated with a grant-limit shim (V8 below).

**Functional results on the P3 binary, repeated on B1** (`tests/vga_regress.py`, std VGA, P3 grant/vchan shims, `accel=qtest`; surface size taken from the `displaysurface_create` trace plus page-exact grant counts; `logs/vga-regress/p3-binary-final/`). Every case passed with 0 sanitizer hits:

| Case | Result |
|---|---|
| V1 GETCAPS | Reports 16000×12000×32, unchanged; VBE id `0xB0C5` |
| V2 640×480 … 2560×1600×32, 3840×2160×16/8, 1366×768×24 | Surfaces exact (VBE rounds 1366→1360, as before) |
| V3 3840×2160×32 (`vgamem_mb=32`) | 3840×2160 |
| V4 5120×2880, 7680×2160, 3840×4320, 8000×6144 (`vgamem_mb=128`) | All exact |
| V5 1024×6144 → 1024×6145 → 1280×720 | 6144 accepted; 6145 refused without abort, previous surface kept; recovery OK |
| V6 doubled-width attempt | No effect under VBE (`sr()` reads `sr_vbe[]`), so VBE width ≤ 16000 < `MAX_WINDOW_WIDTH`. P3's own `t_vbe_doublew` pre log shows no abort either. |
| V7 VBE → text 80×25 → VBE | 1920×1080 → 720×400 → 1024×768 |
| V8 grant exhaustion (shim refuses > 8192 pages; models the stock-R4.3 failure class) | 16000×1048×8 (16375 pages) refused, no abort, 4K surface kept, recovery OK |

**Residual issues in 0004 (code review; not crashes in tested paths):**

1. **Retry storm and log flood.** After a refused allocation, `vga_draw_graphic()` resets `last_width/height = -1`, so every display refresh retries and the gui-agent prints one line each time. Measured: 44 lines in 1.6 s (V5) and 77 lines in 2.6 s (V8), about 30 lines/s. That output goes to the stubdomain console, which dom0 logs. Suggest logging once per geometry, or rate-limiting.
2. **Leak with the stock gui-agent.** Stock `397b35c` leaves `*refs` allocated when sharing fails. 0004's `!data` path frees `surface` but not `surface->xen_refs`, and it is retried about 30×/s, so it would leak repeatedly. P3's build is not affected because the lab gui-agent frees `*refs`. If 0004 is offered to Qubes, add `g_free(surface->xen_refs)` there; `free(NULL)` is a no-op, so it's safe with both agents.
3. **Incomplete NULL handling.** `qemu_create_placeholder_surface()` still dereferences a NULL from `qemu_create_displaysurface()`, so failures in those paths become NULL dereferences instead of asserts. In Qubes these paths only run at device init (640×480) or from devices that aren't instantiated (virtio-gpu, vhost-user-gpu).
4. **Grant-page leak on a rare path.** If `pixman_image_create_bits()` fails *after* a successful share, the granted pages are never unshared; only `xen_refs` is freed. Effectively an out-of-memory-only path.

### 5.2 Patch 0008: usb-uas `usb_uas_task()` twin fix

- **Real upstream bug.** On `master`, `usb_uas_task()` still does `goto invalid_tag` → `usb_uas_queue_response()` → `usb_uas_queue_status()` → `assert(st->stream <= UAS_MAX_STREAMS)`. Before the fix, 9.0.2 reads `status3[tag]` out of bounds, and if that word is non-zero, `usb_uas_send_status_bh()` writes NULL there and uses it as a packet.
- **Tag checks.** `tag > UAS_MAX_STREAMS` matches upstream's command-path check (`status3[]` has 17 entries, 0..16). `tag == 0` is in bounds: `status3[0]` is never parked, and the response goes out on the next non-stream status packet. So no extra `tag == 0` check is needed for memory safety. Stream ID 0 is reserved in USB 3, but upstream deliberately allows it, so matching upstream is right.
- **Response code.** The old `UAS_RC_INVALID_INFO_UNIT` for an out-of-range tag could never be delivered: the guest can only post status buffers on streams 1..16 (`p->stream > UAS_MAX_STREAMS` is rejected). Dropping it silently follows upstream's choice for command IUs.
- **Cleanup.** Nothing is allocated before the check (no `UASStatus`/`UASRequest`). The command-pipe packet completes synchronously, so no `QTAILQ` entry or pending `usb_packet_complete()` is left behind.
- **Stock 9.0.2 (B2):** the first out-of-range task tag (17) already produces an ASan out-of-bounds report in `usb_uas_queue_status()` (`dev-uas.c:388`), so the twin bug is present in shipping code. `usb-uas` is not instantiated in Qubes.
- **Functional test** (`tests/uas_regress.py`, SuperSpeed `usb-uas` + `scsi-hd` behind `nec-usb-xhci`, P3 binary and B1): **PASS**, 0 sanitizer hits.
  - ABORT TASK and LOGICAL UNIT RESET → `TMF_COMPLETE`; ABORT TASK SET → `TMF_NOT_SUPPORTED`; tags 0 and 16 answered.
  - Task IUs with tags 17 and 0x1000, plus a command IU with tag 0x1000 → no response, device alive. The next valid response (tag 5) arrives in order, and no stale entry remains in the result queue.
  - Note: a status buffer posted *before* the response exists is never completed when the host does not configure streams for a SuperSpeed UAS device. That is pre-existing behavior and a guest protocol error; it is not related to 0008.

### 5.3 Patch 0017: stale BMDMA callback across reset / PIO

**What P3 got right.** The crash is real.

1. Arm a DMA on the master (`WIN_WRITEDMA`) without setting Start.
2. SRST.
3. A PIO ATAPI command on the slave `ide-cd`, which retargets `bus->retry_unit`.
4. Set Start → `ide_dma_cb()` runs against the CD → UBSan division by zero in `ide_set_sector()`.

This is reproduced pre-fix: S11 on V0 below, and on the full **stock-R4.3** build B2 (UBSan report, QEMU exits). S6 and S14 work on B2, as on V0. Upstream `master` still drops no armed callback on SRST or DEVICE RESET. That is code inspection only; I didn't run the trigger on a `master` build.

**Key fact the fix design missed.** While the selected drive has BSY/DRQ set (as it does with a DMA armed), QEMU ignores guest writes to the device-select register (`ide_ioport_write()`). The guest cannot reach the other drive without a reset (SRST, or DEVICE RESET to an ATAPI drive). So P3's two reset hooks are what fix the bug. My FLUSH CACHE retargeting variants (S12, S15, S16) never reach the other drive for this reason; the IDE trace shows FLUSH landing on the master. **The third hook, `set_inactive(false)` at the start of every PIO transfer in `ide_transfer_start_norecurse()`, adds no protection**, and through `bmdma_set_inactive()` it also **clears `BM_STATUS_DMAING`** (the "Active" bit) whenever no request is in flight.

**Functional regression (deterministic A/B/C, `tests/ide_regress.py`).** The three minimal non-Xen builds (`--disable-tcg --enable-kvm`, ASan/UBSan, `-Werror`, i440fx + piix3-ide) carry hash-verified IDE sources (`core.c`, `atapi.c`, `pci.c`, `ide-dma.h`, `ide-dev.h`): V0 = after 0016, V1 = P3's 0017, V2 = 0017-v2. The P3 column is the real P3 binary.

| Scenario | V0 pre-0017 | V1 P3-0017 | P3 binary | V2 0017-v2 | B1 full tree + v2 |
|---|---|---|---|---|---|
| S1–S3 ATA DMA read, write+readback, Start-before-command | pass | pass | pass | pass | pass |
| S4 ATAPI DMA read, Start after the CDB (Linux libata/BSD/UniATA order) | pass | pass | pass | pass | pass |
| S5 ATAPI DMA read, Start between PACKET and CDB | pass | pass | pass | pass | pass |
| **S6 ATAPI DMA read, Start before PACKET** | pass | **stall** (`st=0xd8`, BM `0x00`) | **stall** | pass | pass |
| S7 12 rounds alternating master `ide-hd` DMA / slave `ide-cd` DMA / CD PIO / HD PIO / IDENTIFY | pass | pass | pass | pass | pass |
| S8 SRST between commands; S9 ATAPI DEVICE RESET then DMA | pass | pass | pass | pass | pass |
| S10 DMA read with `rerror=stop`: injected EIO → VM STOP → `cont` → retried request completes with correct data | pass | pass | pass | pass | pass |
| **S11 P3's stale-callback trigger** | **crash** (UBSan, QEMU exits) | pass | pass | pass | pass |
| S12/S15/S16 FLUSH CACHE retargeting variants (HD/HD, HD/CD) | pass | pass | pass | pass | pass |
| **S13 BM status after a stay-active DMA, then IDENTIFY with Start still set** | `0x05` | **`0x04`** (Active cleared) | **`0x04`** | `0x05` | `0x05` |
| **S14 Start set, SRST, then ATA DMA without toggling Start** | pass (BM `0x01` after SRST) | **stall** (BM `0x00`) | **stall** | pass | pass |
| Upstream `ide-test` (13 cases) | 13/13 | 13/13 | 13/13 | 13/13 | 13/13 |

- **Who is affected.** Mainstream drivers use the S4 order and stop the engine after every command: Linux libata (`atapi_send_cdb()` → `bmdma_start` after the CDB) and FreeBSD/NetBSD. ReactOS/UniATA starts DMA after the CDB too, and its QEMU/Bochs workaround only starts the engine early for *disk* reads (S3, which still works) while disabling ATAPI DMA. So S6/S14 are an unusual-driver risk, not a proven breakage of common guests. Windows' order was not verified (closed source). Pre-0017 QEMU accepts S6 and S14, and so does the SFF-8038i bus-master model (SRST and PIO commands do not touch bus-master registers). This was not tested on real hardware.
- **Correction: `patches-fixed/0017-v2-…`** (+44/−1 over 0016; compiles with `-Werror`; applies cleanly after 0001–0016):
  - Removes the PIO-start hook.
  - Adds an optional `IDEDMAOps.cancel_unstarted` (BMDMA only). It clears `bm->dma_cb` **only** when no request is in flight and Start is clear, which is exactly the armed-but-unstarted state, and never touches the BM status register. It is called after `ide_cancel_dma_sync()` in `ide_perform_srst()` and `cmd_device_reset()`.
  - Keeps P3's defense-in-depth: `ide_dma_cb()` refuses non-disk or non-READ/WRITE/TRIM state (moved to the top, before `io_buffer_size`/`sg` use), the `default:` case reports an error instead of aborting, and the CHS division guard in `ide_set_sector()` stays.

## 6. Upstream qtest regression run (QEMU 9.0.2's own suites against the P3 binary)

Setup:

- Test programs are built from the git-verified 9.0.2 tree (`build/qtest-902`).
- QEMU is launched through `bin/qemu-system-i386`, which appends `-display qubes-gui,domid=0` (libqtest's hard-coded `-display none` would make every Qubes-patched surface allocation fail) and preloads P3's grant/vchan shim.
- ASan/UBSan run with `halt_on_error=1`; reports are counted from per-suite `log_path` files. Final run: `logs/qtest/SUMMARY-final-p3-binary.tsv`.

| Suite | Result | Suite | Result |
|---|---|---|---|
| ide-test | 13/13 | hd-geo-test | 10/10 |
| display-vga-test | 6/6 | drive_del-test | 12/12 |
| usb-hcd-ehci-test | 6/6 | am53c974-test | 10/10 |
| usb-hcd-uhci-test | 3/3 | fuzz-lsi53c895a-test | 3/3 |
| usb-hcd-xhci-test | 3/3 | fuzz-sb16-test | 3/3 |
| rtl8139-test | 2/2 | fuzz-megasas-test | 2/2 |
| intel-hda-test | 3/3 | fuzz-virtio-scsi-test | 1/1 |
| rtc-test | 15/15 | qos-test | 85/85 |
| fdc-test | 15/15 (+1 upstream skip) | device-introspect-test | 6/6 |
| i440fx-test | 4/4 | qom-test | 5/5 with `-s /i386/qom/isapc` (see below) |
| test-filter-mirror / -redirector | fail without 0015a; 1/1 and 2/2 with it | cdrom-test | not applicable: x86 cases only boot a CD, which needs TCG/KVM; this binary has neither |

- **Sanitizer reports from patched code: 0.**
- **Same 22 suites on B1** (full Qubes tree with `0017-v2` and P3's lab gui-agent): all pass, 0 sanitizer reports (`logs/qtest/SUMMARY-final-full-fixed.tsv`; `qom-test` 5/5 with `-s /i386/qom/isapc`).
- **One unrelated, pre-existing report.** `qom-test` starting the PCI-less `isapc` machine → UBSan NULL member access in `pci_init_nic_devices()`. `hw/i386/pc.c` is byte-identical to pristine 9.0.2, upstream fixed it in `bd0e501e1a`, and only host configuration (not a guest) can reach it.

## 7. Qubes R4.3 reachability and threat-model placement

Sources: core-admin `templates/libvirt/xen.xml`, stubdom `v4.3.4` `rootfs/init` and `helpers/qusb.sh`, Xen 4.19 libxl (`VGA,vgamem_mb=16`; `-usb -usbdevice tablet` on PIIX3 UHCI; default NIC `rtl8139`; `cirrus-vga` only when `video-model=cirrus`).

| Code | In every R4.3 HVM? | Patches |
|---|---|---|
| std VGA + Qubes GUI console | **Yes** (default `video-model`) | 0001–0004 |
| piix3-ide BMDMA / ATAPI (`xvda`/`xvdb` share the primary channel; `ide-cd` for ISO installs) | **Yes** | 0011, 0017 |
| Xen ioreq / buffered ioreq / mapcache / physmem | **Yes** | 0016 |
| PC platform: RTC, ISA DMA (i8257) | **Yes** | 0014 (partial) |
| USB core (UHCI + usb-tablet) | **Yes**; P3 demonstrated only via xHCI | 0005 |
| `nec-usb-xhci` | Only in the "full" stubdomain (`audio-model` or `stubdom-qrexec`) | 0006 |
| `usb-host` (device attached by the user; descriptors come from the physical device, not the guest) | When used | 0007 (libusb part) |
| `intel-hda` + `hda-duplex` | Opt-in (`audio-model`) | 0013 (HDA part) |
| `cirrus-vga` | Opt-in (`video-model=cirrus`) | 0012 |
| rtl8139 + tap (tap already pads; rtl8139 does not use `net/eth.c` parsers) | NIC yes, but 0015 has little effect on this path | 0015 |
| `usb-uas`, `usb-ehci`, `lsi53c895a`, `scsi-disk`, `sb16` (migration-only path) | **No** (compiled in only) | 0007 (EHCI), 0008, 0009, 0010, 0013 (SB16) |

**Placement: all 17 belong in `advisories/02-outside-threat-model-worth-fixing/`, labelled non-QSB.** In every case the attacker is the HVM itself, and the worst demonstrated outcome is a crash, memory corruption or an information leak inside **its own** stubdomain device model. No escape from the stubdomain or effect on dom0 or other qubes was shown. The new 0004 issue is additionally a lab-introduced regression rather than a Qubes or upstream bug. 0008 and 0017 are upstream QEMU bugs worth reporting through QEMU's normal channels, but they do not meet the Qubes security-team bar.

(Outside this lane's scope: the public lab repo has `advisories/01-in-qubes-threat-model-qsb/00b-CRITICAL-qemu-stubdom-…`. By the same stubdomain reasoning it deserves a placement re-check by its owner lane. I did not review it.)

## 8. Recommendations

1. Replace 0017 with `patches-fixed/0017-v2-…`, and add `patches-fixed/0015a-…` after 0015 (`patches-fixed/SHA256SUMS.txt`).
2. Rewrite 0004's commit message, the report's §1 item 1 and test-matrix row 4: the abort exists only with the lab's own gui-agent patch. For stock R4.3, state only what is verified, i.e. allocation failure leads to the assert (reproduced only with a grant-limit shim on a full stock-R4.3 build), and mark live impact unverified. Consider the three 0004 follow-ups in §5.1.
3. Correct the two credit nits (§3). Mark 0010/0011's dropped non-x86 hunks as intentional partial backports.
4. Report upstream: the `usb_uas_task()` twin bug, and the stale BMDMA callback across SRST/DEVICE RESET (with the v2 approach, not the PIO-start hook).

## 9. Evidence tiers (kept distinct)

| Tier | What it covers |
|---|---|
| Upstream git verification | Attribution, stable cherry-picks, current `master` code |
| Exact-source code review | All 17 patches, against the bit-exact reconstruction |
| qtest functional and sanitizer runs on the **P3 binary** | VGA, UAS, IDE scenarios; 22 upstream suites. This uses `accel=qtest` with P3's grant/vchan shims: **not** a live Xen stubdomain. |
| A/B/C on **minimal non-Xen builds** | Hash-verified IDE sources; isolates 0017's behavior |
| Full Qubes-tree ASan builds | B1 (fixed series) and B2 (stock R4.3), §5.1 and §5.3 |
| **Not done** | No live Qubes dom0/stubdomain test; no Windows guest; no Fable/Gemini adversarial review in this lane. The required adversarial review of these findings is still open. |

Artifacts: `tests/` (harness and scenario scripts, limit shim), `logs/` (attribution, fidelity, qtest TAP/summaries, `ide-regress/*`, `vga-regress/*`, `uas-regress/*`, build logs), `patches-fixed/` (`0015a`, `0017-v2`, `SHA256SUMS.txt`), `bin/` (wrapper, minimal and full build binaries).

## 10. Reproduce

All paths are relative to `verify-opus-p3/`. Pruned build and source trees are regenerated from the git branches in `src/base-exact`.

```sh
# Exact baseline and the three IDE variants live in one git repo
git -C src/base-exact log --oneline baseline..p3-series            # P3's 17 patches
git -C src/base-exact log --oneline -1 fix-0017                     # 0017-v2 on top of 0001..0016
git -C src/base-exact log --oneline baseline..verify-fixed-series   # 0001..0016 + 0015a + 0017-v2

# QEMU 9.0.2 qtests against any binary (P3 by default; VQ_BIN=... for others)
work/run-upstream-qtests.sh ide-test display-vga-test usb-hcd-xhci-test   # writes logs/qtest/SUMMARY-*.tsv

# Scenario suites (pass VQ_BIN=... to test another build; VQ_PLAIN=1 for non-Qubes builds)
python3 tests/ide_regress.py <label> [binary|-] [S1_... S16_...]
python3 tests/vga_regress.py <label> [V1_... V8_... B2a_... B2b_...]
python3 tests/uas_regress.py <label> [binary|-]

# Rebuild the full Qubes tree with P3's flags (-j2), e.g. the fixed series:
#   git -C src/base-exact archive verify-fixed-series | tar -x -C src/full-fixed
#   (cd src/full-fixed/ui/gui-agent && patch -p1 < <lab s2 01-...-r43.patch> && patch -p1 < <lab 11326e-...-stubdom-double-buffer.patch>)
#   work/build-full.sh src/full-fixed build/full-fixed fixed-labgui
```

Binary SHA-256 values:

| Binary | SHA-256 |
|---|---|
| `bin/full-fixed-labgui` (B1) | `c1422f6a…aa02c0c1` |
| `bin/full-stock-r43` (B2) | `81e477e6…a97a2277` |
| `bin/ide-min-V0-pre0017` | `4b139564…674022cc` |
| `bin/ide-min-V1-p3-0017` | `d52d0028…20c64b6c2` |
| `bin/ide-min-V2-0017v2` | `05db99b8…fdc96b` |
