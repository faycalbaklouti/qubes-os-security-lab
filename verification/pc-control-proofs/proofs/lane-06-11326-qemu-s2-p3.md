# Lane 06 — QEMU 9.0.2 Stubdomain Cross-Boundary Program Counter (`PC` / `RIP`) Proof (`#11326`, `30-MEDIUM`, `38-MEDIUM`, `46-MEDIUM`)

## 1. Plain-English Executive Verdict

In Qubes OS 4.3.2, every HVM qube (`sys-net`, `sys-usb`, Windows, and standalone HVMs) runs its emulated hardware (`qemu-system-i386`, QEMU `9.0.2` in `xen-hvm-stubdom-linux-4.3.4`) inside a dedicated, unprivileged Linux PV **stubdomain** (`<qube>-dm`, e.g., `sys-net-dm`, with `-sandbox on`), **never inside `dom0`**.

- **Tier-2 Boundary (`<qube>-dm` -> Xen Hypervisor / `dom0` / Other Qubes): `PC_CONTROLLED == 0` (`ABSENT`).**
  Zero QEMU device-model bugs in upstream issue `#11326` (whose earlier QSB `00b` chain claim was explicitly **RETRACTED**), `30-MEDIUM`, `38-MEDIUM` (`s2-qemu-stubdom`), or `46-MEDIUM` (`p3-qemu-902` 18-patch series) ever control Xen hypervisor `RIP`, `dom0` `RIP`, or another qube's `RIP`.
- **Tier-1 Boundary (HVM Guest -> Own `<qube>-dm` `qemu-system-i386` Process):**
  1. **Strictly `PC`-Invariant Pre-Fix (`PC_CONTROLLED == 0`, `Class A1`):**
     - `38-MEDIUM` `piix3-ide` `WIN_SPECIFY` `nsector=0`: triggers a synchronous x86 hardware divide-by-zero trap (`idiv %rdi` at `0x3a3253` in `ide_set_sector`), delivering `SIGFPE` with `pc_in_rx_text == 1` and `PC_CONTROLLED == 0`.
     - `46-MEDIUM` (`0018`) `piix3-ide` unstarted `BMDMA` callback (`bm->dma_cb`) across reset & `DRQ_STAT` drain: full source audit of `/srv/qubes-lab/tcb/qemu-9.0.2/hw/ide/` proves `bm->dma_cb` is **only ever assigned from the 3-element fixed static `.text` set `{NULL, &ide_dma_cb, &ide_atapi_cmd_read_dma_cb}`** (`hw/ide/pci.c:203,329`) — **never arbitrary guest bytes**. Pre-fix `call *%rdx` (`0x3a9f85` in `bmdma_cmd_writeb`) jumps strictly to valid `.text` (`ide_dma_cb`), which divides by zero in `ide_set_sector()` (`SIGFPE`) or calls `abort()` (`SIGABRT`) on the companion `ide-cd` drive (`pc_in_rx_text == 1`, `canary_hits == 0`, `PC_CONTROLLED == 0`).
     - `46-MEDIUM` (`0007` Round-2) `usb-ehci` 4-state (`EST_WAITLISTHEAD`, `EST_FETCHQH`, `EST_FETCHSITD`, `EST_FETCHQTD`) schedule DMA failure: hits `g_assert_not_reached()` (`SIGABRT`, `pc_in_rx_text == 1`, `PC_CONTROLLED == 0`).
     - `38-MEDIUM` / `46-MEDIUM` (`0015`) `rtl8139` short VLAN loopback OOB read (`>= 4` bytes read-only into guest RX DMA RAM, `0` indirect calls) and `#11326e` / `38-MEDIUM` `double-buffer.c` reconnect leak & R4.3 GUI grant-page leak: pure read/leak/UB defects (`PC_CONTROLLED == 0`).
  2. **In-Stubdomain Heap Memory Corruption Pre-Fix (`ABSENT_UNASSISTED_MEMORY_CORRUPTION_ONLY` unassisted; `DEMONSTRATED_IN_HARNESS_CALLBACK` in unit-test harness only):**
     - Across `#11326a` (`xen-hvm.c` `dirty_bitmap` heap OOB write), `#11326b` (`xen-mapcache.c` wrong bucket-chain `entry->lock--` data-buffer UAF), `#11326c` / `46-MEDIUM` `0009` (`lsi53c895a` reentrant unplug/MSGOUT UAF — unplugged at `t = 0s` on default Linux HVMs), `38-MEDIUM` / `46-MEDIUM` `0006` (`nec-usb-xhci` timer/MSI-X reentrancy UAF — `-full` stubdomain only), and `46-MEDIUM` `0001` (`std VGA` `CVE-2026-17516` `panning_buf` 992-byte heap OOB write — default-active on HVMs), **all 10 unassisted pre-fix test cases observe `PC_CONTROLLED == 0`**.
     - Reaching `pc_canary_observer` (`canary_hits == 1`) occurs **only** in the 3 synthetic unit-test sub-cases (`tc03b`, `tc07b`, `tc08b`) where the harness explicitly poisons a freed `IRQState` (`+0x28`), freed `QEMUTimer` (`+0x10`), or adjacent arena callback slot on the simulated `<qube>-dm` heap (`DEMONSTRATED_IN_HARNESS_CALLBACK` inside `<qube>-dm` unit harness only — never demonstrated unassisted in real `qemu-system-i386` and never live in a Xen stubdomain).
- **Post-Fix Verification (`-DFIX_APPLIED` + Patched Round-2 ASan `qemu-system-i386 -qtest`):**
  - **104 / 104** C test executions (`gcc` + `clang`, native + ASan/UBSan/LSan `detect_leaks=1`) pass post-fix with **`0` OOB/UAF/leaks, `canary_hits == 0`, and `PC_CONTROLLED == 0`**.
  - Real patched Round-2 ASan `qemu-system-i386` under `-machine pc,accel=qtest` (`0.106s`) survives `piix3-ide` `nsector=0`, `piix3-ide` unstarted `BMDMA` `SRST` onto slave `ide-cd`, `std VGA` `CVE-2026-17516` + `CVE-2026-77913` mode switches (with `PROT_NONE` grant guard pages), and all 4 `usb-ehci` bad-schedule intermediate states with **`0` ASan/UBSan errors and `0` crashes (`rc == 0`)**.

---

## 2. Static ELF Disassembly & Source Proof (`elf_cfg_check.py` + `objdump -d`)

Inspected binaries (strictly read-only):
- Unpatched QEMU `9.0.2`: `/srv/qubes-lab/runs/wave4-xen-qemu/qemu-902-build/qemu-system-i386`
- Patched Round-2 ASan QEMU `9.0.2`: `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/verify-fable-p3/logs/work/build-r2/qemu-system-i386`

| Function (`qemu-system-i386`) | Unpatched Address | Insns | Dynamic Indirect Calls | Dynamic Indirect Jmps | Architectural / Source Finding |
|---|---:|---:|---:|---:|---|
| `ide_set_sector` | `0x3a31d0` | 66 | **0** | **0** | `0x3a3253: 48 f7 ff  idiv %rdi` — synchronous `#DE` (`SIGFPE`) when `heads * sectors == 0`; `RIP` stays in `.text` |
| `bmdma_cmd_writeb` | `0x3a9f00` | 95 | **1** | **0** | `0x3a9f85: ff d2  call *%rdx` loads `bm->dma_cb` (`+0x58`); `grep -rn "dma_cb\s*=" hw/ide/` proves `bm->dma_cb` is strictly `{NULL, &ide_dma_cb, &ide_atapi_cmd_read_dma_cb}` |
| `bmdma_cancel_unstarted` | `0x24efa60` *(R2)* | 100 | **0** | **0** | Added by `46-MEDIUM` Patch `0018`; clears unstarted `bm->dma_cb = NULL` on `SRST` / `DEVICE RESET` |
| `vga_update_display` *(inlines `vga_draw_graphic`)* | `0x38eca0` | 1,201 | **7** | **0** | Dispatches `vga_draw_line_table[]` & `GraphicHwOps`; Patch `0001` unconditionally `g_realloc`s `panning_buf` |
| `lsi_execute_script` | `0x459c90` | 3,039 | **0** | **0** | Direct calls only; Patch `11326c`/`0009` pins `LSIState` via `object_ref`/`object_unref` & `!DEVICE(s)->realized` |
| `xen_invalidate_map_cache_entry_unlocked` | `0x625830` | 258 | **0** | **0** | Zero indirect calls; operates on `PROT_READ\|PROT_WRITE` data mappings (`MapCacheEntry`) |
| `xen_sync_dirty_bitmap.isra.0` | `0x588fd0` | 174 | **0** | **0** | Zero indirect calls; operates on raw `unsigned long *dirty_bitmap` |
| `rtl8139_receive` *(inlines `rtl8139_do_receive`)* | `0x3f68b0` | 388 | **0** | **0** | Zero indirect calls; read-only DMA copy to guest RX ring |
| `rtl8139_transfer_frame.isra.0` | `0x3f4a10` | 100 | **0** | **0** | Zero indirect calls |
| `ehci_advance_state` | `0x49d400` | 2,217 | **0** | **0** | Zero indirect calls; Round-2 Patch `0007` (7,861 ASan insns) resets 4 intermediate fetch states to `EST_ACTIVE` |

### Proof that `bm->dma_cb` (`46-MEDIUM` Patch `0018`) Never Holds Guest Bytes

Across `/srv/qubes-lab/tcb/qemu-9.0.2/hw/ide/`, `bm->dma_cb` has only **two** write sites:
1. `hw/ide/pci.c:203` (`bmdma_start_dma`): `bm->dma_cb = dma_cb;` — called exclusively with `&ide_dma_cb` (`hw/ide/core.c:1007,2707`) or `&ide_atapi_cmd_read_dma_cb` (`hw/ide/atapi.c:314,438`).
2. `hw/ide/pci.c:329` (`bmdma_set_inactive`): `bm->dma_cb = NULL;` (plus `bmdma_cancel_unstarted` and `bmdma_reset` post-fix).

Therefore, without separate heap corruption of `BMDMAState`, `call *%rdx` at `0x3a9f85` in `bmdma_cmd_writeb` can **only** target `ide_dma_cb` or `ide_atapi_cmd_read_dma_cb` inside `.text`.

---

## 3. Pre-Fix vs Post-Fix Dynamic Verification Matrix (`gcc` + `clang`, Native + ASan/UBSan/LSan)

| Test Case ID | Advisory / Scope | Pre-Fix Native (`pc_guard`) | Pre-Fix ASan/UBSan | Post-Fix (`-DFIX_APPLIED`, Native & ASan+LSan) | Tier-1 (`<qube>-dm`) Classification |
|---|---|---|---|---|---|
| `tc01_11326a_xen_hvm_dirty_bitmap` | `00b-RETRACTED` / `#11326a` | `sig=6` (oversized range check), `pc_in_rx_text=1`, `PC_CONTROLLED=0` | `ASan: heap-buffer-overflow` (`sim_xc_track_dirty_vram`) | `exit=0 sig=0 canary=0 PC_CONTROLLED=0` | `ABSENT_UNASSISTED_MEMORY_CORRUPTION_ONLY` |
| `tc02_11326b_xen_mapcache_vaddr_base` | `00b-RETRACTED` / `#11326b` | Silent wrong-entry free, `PC_CONTROLLED=0` | `ASan: heap-use-after-free` (`still_locked_e1_buf`) | `exit=0 sig=0 canary=0 PC_CONTROLLED=0` | `ABSENT_UNASSISTED_MEMORY_CORRUPTION_ONLY` |
| `tc03a_11326c_lsi_unplug_uaf_unassisted` | `30-MEDIUM` / `46-MEDIUM` `#11326c` | Unassisted free (`PC_CONTROLLED=0`) | `ASan: heap-use-after-free` (`sim_lsi_execute_script`) | `exit=0 sig=0 canary=0 PC_CONTROLLED=0` | `ABSENT_UNASSISTED_MEMORY_CORRUPTION_ONLY` |
| `tc03b_11326c_lsi_unplug_uaf_harness_cb` | `#11326c` *(harness poisons `IRQState+0x28`)* | `canary_hits=1`, `PC_CONTROLLED=1` *(harness sim)* | `canary_hits=1` *(harness sim)* | `exit=0 sig=0 canary=0 PC_CONTROLLED=0` | `DEMONSTRATED_IN_HARNESS_CALLBACK` *(unplugged at `t=0s` on Linux HVMs)* |
| `tc04_11326e_38_double_buffer_and_gui_grant` | `30-MEDIUM` / `38-MEDIUM` `#11326e` | `sig=6` (8 KiB + grant leak detected), `PC_CONTROLLED=0` | `UBSan: null pointer passed to memcpy` | `exit=0 sig=0 canary=0 PC_CONTROLLED=0` | `Class A1` (Leak / UB, zero PC control) |
| `tc05_38_ide_specify_nsector0_sigfpe` | `38-MEDIUM` (`piix3-ide` `nsector=0`) | `sig=8` (`SIGFPE` on `idiv`), `pc_in_rx_text=1`, `PC_CONTROLLED=0` | `UBSan: division by zero` | `exit=0 sig=0 canary=0 PC_CONTROLLED=0` | `Class A1` (Hardware `#DE` trap in `.text`) |
| `tc06_38_rtl8139_vlan_loopback_oob_read` | `38-MEDIUM` / `46-MEDIUM` (`rtl8139`) | Read-only 4B over-read, `PC_CONTROLLED=0` | `ASan: heap-buffer-overflow` (READ) | `exit=0 sig=0 canary=0 PC_CONTROLLED=0` | `Class A1` (Read-only OOB, zero PC control) |
| `tc07a_38_46_xhci_reentrancy_uaf_unassisted` | `38-MEDIUM` / `46-MEDIUM` (`xhci`) | `sig=11` (`SIGSEGV` data read on tcache `epctx->xhci`), `pc_in_rx_text=1`, `PC_CONTROLLED=0` | `ASan: heap-use-after-free` (`sim_xhci_ep_kick_timer`) | `exit=0 sig=0 canary=0 PC_CONTROLLED=0` | `ABSENT_UNASSISTED_MEMORY_CORRUPTION_ONLY` |
| `tc07b_38_46_xhci_reentrancy_uaf_harness_cb` | `xhci` *(harness poisons `QEMUTimer+0x10`)* | `canary_hits=1`, `PC_CONTROLLED=1` *(harness sim)* | `canary_hits=1` *(harness sim)* | `exit=0 sig=0 canary=0 PC_CONTROLLED=0` | `DEMONSTRATED_IN_HARNESS_CALLBACK` *(`-full` stubdom only)* |
| `tc08a_46_stdvga_panning_oob_unassisted` | `46-MEDIUM` `0001` (`std VGA`) | Unassisted pixel overflow, `PC_CONTROLLED=0` | `ASan: heap-buffer-overflow` (`sim_vga_draw_graphic`) | `exit=0 sig=0 canary=0 PC_CONTROLLED=0` | `ABSENT_UNASSISTED_MEMORY_CORRUPTION_ONLY` |
| `tc08b_46_stdvga_panning_oob_harness_cb` | `std VGA` *(adjacent arena cb struct)* | `canary_hits=1`, `PC_CONTROLLED=1` *(harness sim)* | `canary_hits=1` *(harness sim)* | `exit=0 sig=0 canary=0 PC_CONTROLLED=0` | `DEMONSTRATED_IN_HARNESS_CALLBACK` *(unit arena only)* |
| `tc09_46_ide_stale_bmdma_cb_and_drq_drain` | `46-MEDIUM` `0018` (`piix3-ide` `dma_cb`) | `sig=8` (`SIGFPE` via static `ide_dma_cb`), `pc_in_rx_text=1`, `PC_CONTROLLED=0` | `UBSan: division by zero` | `exit=0 sig=0 canary=0 PC_CONTROLLED=0` (`0B` LSan leak) | `Class A1` (Fixed static `.text` fn ptr) |
| `tc10_46_ehci_4state_dma_error_recovery` | `46-MEDIUM` `0007` R2 (`usb-ehci`) | `sig=6` (`SIGABRT` `g_assert_not_reached`), `pc_in_rx_text=1`, `PC_CONTROLLED=0` | `sig=6` (`SIGABRT`) | `exit=0 sig=0 canary=0 PC_CONTROLLED=0` | `Class A1` (Assertion abort, zero PC control) |

---

## 4. Real Patched ASan `qemu-system-i386` `-machine pc,accel=qtest` Smoke Trace

Executed automatically by `tests/run_test.py` against `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/verify-fable-p3/logs/work/build-r2/qemu-system-i386` with `-display qubes-gui,domid=0` and `libgntshr_shim.so` (`PROT_NONE` grant guard pages):

```text
=== [Stage 3b/3] Patched ASan QEMU 9.0.2 `-machine pc,accel=qtest` Smoke Check ===
  Binary: /srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/verify-fable-p3/logs/work/build-r2/qemu-system-i386
  [QTEST] pass=True elapsed=0.106s rc=0 sanitizer_errors=False
    - ide_nsector0_no_sigfpe: {'pass': True, 'specify_status': '0x41', 'post_chs_read_status': '0x58'}
    - ide_stale_bmdma_cb_reset: {'pass': True, 'bmdma_status': '0x05'}
    - stdvga_panning_and_text_oob: {'pass': True, 'misc_reg': '0x00'}
    - ehci_bad_schedule_dma_recovery: {'pass': True, 'round2_4state_tested': True, 'usbsts_waitlisthead': '0x00003010', 'usbcmd_after_hse': '0x00080020', 'usbsts_fetchqh': '0x00001010', 'usbsts_fetchqtd': '0x00001010', 'usbsts_fetchsitd': '0x00001010', 'qmp_running': 'running'}
```

## 5. Reproduction

```bash
python3 reproducers/pc-control-proofs/lane-06-11326-qemu-s2-p3/tests/run_test.py
```
