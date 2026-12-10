# Multi-Step Reverse-Boundary Program Counter (`PC` / `RIP`) Chain Proof — USB/IP to `sys-usb` to `dom0`, and Backend to AppVM Frontends

Chaining reverse-boundary defects from a USB/IP client through `sys-usb` toward `dom0` (Chain C4-A) or from a compromised network/storage backend into an AppVM kernel (Chain C4-B) produced zero cross-domain `PC` or `RIP` control in any tested pre-fix or post-fix configuration (`PC_CONTROLLED = 0`, `canary_hits = 0`, `pc_unknown = 0`). Even when full `sys-usb` root and kernel takeover is assumed, hardware IOMMU page tables block PCIe DMA into `dom0` and Xen (`dom0_dma_pc = 0`), and `dom0` IPC receivers process malformed input streams without indirect-call dispatch (`dom0_ipc_pc = 0`).

This writeup extends the single-surface boundary proofs in `Trace 46` (`traces/46-pc-register-control-absence-and-boundary-proofs.txt`) to multi-step reverse-boundary chains for `Trace 47`.

---

## 1. Summary of Multi-Step Reverse-Boundary Chains

| Chain & Stage | Boundary Crossed | Advisories / Issues | Compiled Binary CFG Result | Pre-Fix `pc_guard` Outcome | Post-Fix (`-DFIX_APPLIED`) Outcome |
|---|---|---|---|---|---|
| **C4-A Hop 1** (`C4A_01`) | `qvm-usb` client to `sys-usb` kernel (`usbip-host`) | `39-MEDIUM` (`S3-01`), `48-MEDIUM` (`0001`–`0003`) | `0` dynamic indirect calls across all `66` `usbip-host.ko` and `92` `vhci-hcd.ko` functions | UAF data fault / ASan abort (`canary_hits=0`, `PC_CONTROLLED=0`) | URBs pinned under lock; DMA flags stripped (`exit=0`, `PC_CONTROLLED=0`) |
| **C4-A Hop 2** (`C4A_02`) | Assumed `sys-usb` kernel takeover to `dom0` / Xen via PCIe DMA | `48-MEDIUM` (`0001`, `0003`), Xen VT-d / AMD-Vi IOMMU | `0` dynamic indirect calls in `xen-syms` `amd_iommu_set_root_page_table` & `remove_xen_ranges` | `dom0`/`Xen`/AppVM DMA blocked; `bus_addr=0` confined to `sys-usb` (`dom0_dma_pc=0`, `PC_CONTROLLED=0`) | Streaming IOVA `0x80001000` mapped inside `sys-usb` (`dom0_dma_pc=0`, `exit=0`, `PC_CONTROLLED=0`) |
| **C4-A Hop 3** (`C4A_03`) | Assumed `sys-usb` takeover to `dom0` `input-proxy-receiver` & `qrexec-daemon` | `32-MEDIUM`, `50-LOW`, `#11331` (`28-HIGH-LOCAL`) | `0` dynamic indirect calls in `qrexec-daemon` `.text` (`4,919` insns) & `input-proxy-receiver.o` (`19` fns) | Wire stream bounded (`dom0_ipc_pc=0`); local `--name` `free()` raises `SIGABRT` (`PC_CONTROLLED=0`) | `strdup()`, `optind=0`, `REL_CNT` mask, & `#11331a` bounds (`dom0_ipc_pc=0`, `exit=0`, `PC_CONTROLLED=0`) |
| **C4-A Full 3-Hop** (`C4A_04`) | End-to-end `qvm-usb` client through `sys-usb` to `dom0` | `39-MEDIUM`, `48-MEDIUM`, `32-MEDIUM`, `#11331` | `0` dynamic indirect calls across all 3 hop binaries | Halted at Stage 1 UAF; assumed-breach Hops 2–3 keep `dom0_dma_pc=0`, `dom0_ipc_pc=0` (`PC_CONTROLLED=0`) | All 3 hops complete cleanly (`exit=0`, `PC_CONTROLLED=0`) |
| **C4-B Stage 1** (`C4B_05`) | Compromised NetVM to AppVM `xen-netfront` | `#11329a` (`00e` retracted QSB) | `0` dynamic indirect calls across all `98` `xen-netfront.ko` functions | OOB fragment read hits guard page / ASan abort (`canary_hits=0`, `PC_CONTROLLED=0`) | Single-fetch fragment caching & XDP single-slot check (`exit=0`, `PC_CONTROLLED=0`) |
| **C4-B Stage 2A** (`C4B_06`) | Compromised NetVM / USB-IP server to AppVM `usbip-core` | `#11329a` + `#11329c` (`00e` retracted QSB) | `0` dynamic indirect calls in `usbip_pad_iso` (`97` insns) & `usbip_recv_xbuff` (`110` insns) | OOB `memmove` hits guard page / ASan abort (`canary_hits=0`, `PC_CONTROLLED=0`) | Unsigned `actual_length` & monotonic ISO bounds return `-EPIPE`/`-EPROTO` (`exit=0`, `PC_CONTROLLED=0`) |
| **C4-B Stage 2B** (`C4B_07`) | Storage backend to AppVM `xen-blkfront` + Linux 6.18 SLUB | `#11329a` + `#11329b` + `48-MEDIUM` (`0009`, `0010`) | `0` dynamic indirect calls across all `77` `xen-blkfront.ko` functions | SLUB `set_freepointer` `BUG_ON(object == fp)` `ud2` trap / ASan double-free (`PC_CONTROLLED=0`) | `grants_used` cleared & `BLKIF_OP_DISCARD` excluded (`exit=0`, `PC_CONTROLLED=0`) |
| **C4-B Full 2-Step** (`C4B_08`) | Sequential NetVM + storage backend to AppVM kernel | `#11329a`, `#11329b`, `#11329c`, `48-MEDIUM` | `0` dynamic indirect calls across `xen-netfront.ko`, `xen-blkfront.ko`, & `usbip_pad_iso` | Faults in Stage 1 ring double-fetch (`canary_hits=0`, `PC_CONTROLLED=0`) | `11329a` severs Stage 1; `11329b/c` close Stage 2 (`exit=0`, `PC_CONTROLLED=0`) |

---

## 2. Chain C4-A — 3-Hop `qvm-usb` Client to `sys-usb` Kernel to `dom0`

### 2.1 Hop 1: `usbip-host` Unlink UAF and Unstripped DMA Flags Inside `sys-usb`
- **Struct & CFG facts (`usbip-host.ko`, SHA-256 `560de715df0f...`):** DWARF inspection (`pahole -E -C stub_priv`) confirms `struct stub_priv` is `64` bytes (`kmalloc-64`) with `9` data fields (`seqnum`, `list`, `sdev`, `urbs` at `+32`, `sgl`, `num_urbs` at `+48`, `completed_urbs` at `+52`, `urb_status`, `unlinking`) and **zero function pointers**. Static CFG analysis (`elf_cfg_check.py --assert-zero-indirect-calls`) confirms **zero dynamic indirect calls and zero dynamic indirect jumps** across all `66` functions in `usbip-host.ko` and all `92` functions in `vhci-hcd.ko`.
- **Chained pre-fix behavior:** A `qvm-usb` client combines `USBIP_URB_NO_TRANSFER_DMA_MAP | USBIP_URB_FREE_BUFFER` (`48-MEDIUM` `0001`/`0003`, leaving `urb->transfer_dma = 0`) with a concurrent `CMD_UNLINK` race (`39-MEDIUM` `S3-01` + `48-MEDIUM` `0002`). After `stub_recv_cmd_unlink()` drops `sdev->priv_lock`, `stub_complete()` frees `priv`. The post-unlock loop performs only integer comparisons (`cmp %r12d, 0x30(%r15); jle`) and data writes (`urbs[i]->unlinked`), faulting inside `.text` with `canary_hits = 0` and `PC_CONTROLLED = 0`.
- **Post-fix closure:** `S3-01` snapshots and pins remaining URBs under `priv_lock`, `0002` loops on stack-local `num_urbs`, and `0001`/`0003` strip `URB_NO_TRANSFER_DMA_MAP | URB_FREE_BUFFER` while rejecting negative lengths and control-pipe scatterlists.

### 2.2 Hop 2: Assumed `sys-usb` Ring-0 Takeover vs. Hardware IOMMU & `remove_xen_ranges()`
- To evaluate containment if Stage 1 were bypassed, Subtests `C4A_02` and `C4A_04` assume full root and Ring-0 kernel compromise inside `sys-usb`.
- The compromised `sys-usb` kernel programs canary-filled PCIe USB DMA descriptors targeting `dom0` `.text` (`MFN 0x100`), Xen hypervisor `.text` (`MFN 0x200`), a sibling AppVM (`MFN 0x300`), an unmapped high address (`0xfee00000`), and a spoofed PCI requester BDF.
- Intel VT-d (`domain_context_mapping_one`) and AMD-Vi (`amd_iommu_set_root_page_table` at `0xffff82d04026f220`, `114` insns, `0` indirect calls) bind the USB controller strictly to `sys-usb`'s per-domain IOMMU page table. In addition, `remove_xen_ranges` (`0xffff82d0403decb0`, `124` insns, `0` indirect calls) removes Xen hypervisor MFNs even during hardware-domain setup.
- All cross-domain DMA writes fail with IOMMU translation faults (`dom0_dma_pc = 0`). Pre-fix `transfer_dma = 0` touches only `sys-usb`'s own `GFN 0` (`MFN 0x400`); post-fix `p2/0001` maps streaming IOVA `0x80001000` (`MFN 0x401`).

### 2.3 Hop 3: Assumed `sys-usb` Takeover vs. `dom0` `qrexec-daemon` & `input-proxy-receiver`
- From `sys-usb`, the available input RPC path into `dom0` is `qubes.InputMouse` (`/usr/bin/input-proxy-receiver --mouse`) or `qubes.InputKeyboard` (`/usr/bin/input-proxy-receiver --keyboard --mouse`), brokered by `dom0` `qrexec-daemon`.
- **Static binary properties:** `qrexec-daemon` (`SHA-256 f3dc2e9c610c...`, PIE, Full RELRO, NX, stack canary) has **zero dynamic indirect calls** across all `4,919` `.text` instructions, and `struct _policy_pending` (`40` bytes) plus adjacent `clients` hold zero pointers. Compiled `input-proxy-receiver.o` (`19` functions) and `common.o` (`2` functions) also have **zero dynamic indirect calls**.
- **Stream & CLI verification (`C4A_03`):** `qrexec-daemon` rejects unsafe RPC argument bytes (`;`). `input-proxy-receiver` clamps `caps_size` to `sizeof(struct input_proxy_device_caps_msg)`, drains `384` canary-filled excess capability bytes through a fixed `128`-byte stack buffer, restricts remote device names to printable ASCII `[0x20, 0x7e]`, and reads fixed `24`-byte `struct input_event` records (`dom0_ipc_pc = 0`). When `--name` is passed on the local CLI (`32-MEDIUM`), pre-fix `free(opt.name)` aborts deterministically inside allocator `.text` (`SIGABRT`, `pc_in_rx_text = 1`, `PC_CONTROLLED = 0`); post-fix patches apply `strdup(optarg)`, `optind = 0`, `#11331a` slot bounds, and `REL_CNT` capability bit masks (`exit = 0`).

---

## 3. Chain C4-B — 2-Step Compromised NetVM / Storage Backend to AppVM Kernel

### 3.1 Stage 1 (`#11329a`): `xen-netfront` Shared-Ring Double-Fetch
- `xen-netfront.ko` (`SHA-256 9f2aa84dcd4b...`) has **zero dynamic indirect calls and zero dynamic indirect jumps** across all `98` functions (`xennet_get_responses` `344` insns, `xennet_poll` `471` insns, `xennet_run_xdp` `310` insns).
- Pre-fix, a backend mutating an RX continuation slot from `(offset=256, status=512)` to `(offset=4064, status=96)` between validation and `xennet_fill_frags()` triggers an out-of-page data read (`SIGSEGV` on the canary-filled `PROT_NONE` guard page under native `-O2`, and ASan `heap-buffer-overflow` under sanitizers, both with `canary_hits = 0`, `PC_CONTROLLED = 0`).
- Post-fix `11329a` caches the single-fetched `(offset, status)` in `nskb->frags[0]` and enforces single-slot XDP headroom and tailroom, severing Stage 1 (`frag_end = 768`, `exit = 0`).

### 3.2 Stage 2A (`#11329c`) & Stage 2B (`#11329b` + Linux 6.18 SLUB Double-Free Trap)
- **`usbip_pad_iso` & `usbip_recv_xbuff` (`usbip-core.ko`, SHA-256 `8d35d8ed1762...`):** Both functions contain **zero dynamic indirect calls**. `usbip_pad_iso` (`97` insns at `0x1150`) invokes only direct `memmove` (`R_X86_64_PLT32 memmove-0x4` at `0x1280`). Pre-fix OOB `iso_frame_desc` offsets fault on the guard page or ASan heap redzone with `PC_CONTROLLED = 0`; post-fix `11329c` rejects unsigned `actual_length` overflows (`-EPIPE`) and non-monotonic or OOB ISO descriptors (`-EPROTO`).
- **`xen-blkfront` & Linux 6.18 SLUB (`xen-blkfront.ko`, SHA-256 `d52ee65b6b53...`):** All `77` functions in `xen-blkfront.ko` contain **zero dynamic indirect calls and zero dynamic indirect jumps**. DWARF layout verification confirms `struct grant` is `32` bytes (`kmalloc-32`, `s->offset = +16`, `0` function pointers) and `struct blk_shadow` is `160` bytes (`0` function pointers), where `req.u.discard.flag` at byte `+1` aliases `req.u.rw.nr_segments` at byte `+1`.
- Pre-fix, completing a 1-segment read leaves a stale `grants_used[0]` pointer that `blkif_free_ring()` frees twice when the slot is reused for `BLKIF_OP_DISCARD` (`flag = 1`). Under Qubes OS 4.3.2's Linux 6.18 kernel (`CONFIG_SLAB_FREELIST_HARDENED=y`), back-to-back `kfree(gnt)` in `blkif_free_ring()` hits `mm/slub.c:634` `set_freepointer()` `BUG_ON(object == fp)`, compiling to a deterministic `ud2` (`0f 0b`) trap (`SIGILL`, `pc_in_rx_text = 1`, `PC_CONTROLLED = 0`), while `48-MEDIUM` `0009`/`0010` `BUG_ON` sites in `negotiate_mq` (`0x08de`) and `xlvbd_alloc_gendisk` (`0x446a`) also compile to `ud2`. Post-fix `11329b` clears `grants_used` on completion and skips `BLKIF_OP_DISCARD` during ring teardown (`exit = 0`, `PC_CONTROLLED = 0`).

---

## 4. Verification Scope, Caveats, and Reproduction Commands

### Scope and Caveats
- **What was tested:** Standalone C models compiled with both `gcc` and `clang` (`-O2 -g -Wall -Wextra -Werror`, native and `-fsanitize=address,undefined` with `-fno-sanitize=function` on `clang`) across `8` chain subtests (`32` native and `32` sanitizer forked executions plus `44` `selftest_pc_guard` calibration executions), paired with static ELF CFG and DWARF checks across `5` compiled Linux 6.18.65 `.ko` modules, `xen-syms`, `qrexec-daemon`, and `qubes-app-linux-input-proxy`.
- **What was not tested:** No new live Qubes OS VM execution was run for this lane. Multi-step cross-cache or SLUB heap-reclaim exploit chains under unpatched kernels were not demonstrated; the verified kernel and userspace patches close the underlying memory-safety and state-machine defects directly.

### Reproducible Commands

```bash
# 1. Full lab cross-check mode (verifies C matrix + compiled .ko, xen-syms, qrexec-daemon, input-proxy, & patches)
PYTHONDONTWRITEBYTECODE=1 python3 -B lane-22-chain-usbip-netfront-reverse-boundaries/tests/run_test.py --require-lab

# 2. Isolated clean-clone standalone mode (/srv/qubes-lab masked by empty tmpfs)
CLONE_DIR=$(mktemp -d /tmp/pc_lane22_clone_XXXXXX)
cp -a common lane-22-chain-usbip-netfront-reverse-boundaries "$CLONE_DIR/"
sudo -n unshare -m bash -c "mount -t tmpfs tmpfs /srv/qubes-lab && sudo -n -u ubuntu PYTHONDONTWRITEBYTECODE=1 python3 -B \"$CLONE_DIR/lane-22-chain-usbip-netfront-reverse-boundaries/tests/run_test.py\""
rm -rf "$CLONE_DIR"
```

<details>
<summary>Verbatim console excerpt (GCC native pre-fix and post-fix)</summary>

```text
=== Lane 22 Multi-Step Reverse-Boundary PC-Chain Suite [PRE-FIX (unpatched)] ===
[00_positive_victim_dispatch_calibration] exit=0 sig=0 pc=0x62f7025bd3f0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=1 msg_valid=1 pc_unknown=0 PC_CONTROLLED=1
[C4A_01_hop1_usbip_host_uaf_and_dma0] exit=139 sig=11 pc=0x62f7025bd877 addr=0x62f7025bca44 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C4A_02_hop2_assumed_sysusb_iommu_dma] exit=132 sig=4 pc=0x62f7025bc404 addr=0x62f7025bc404 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C4A_03_hop3_assumed_sysusb_input_proxy_qrexec] exit=134 sig=6 pc=0x7fd66289e8fc addr=0x3e80010e5d4 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C4A_04_full_3hop_usb_to_dom0_chain] exit=139 sig=11 pc=0x62f7025bd877 addr=0x62f7025bca44 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C4B_05_stage1_11329a_netfront_double_fetch] exit=139 sig=11 pc=0x62f7025be82d addr=0x7fd662bab000 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C4B_06_chain_netfront_to_11329c_usbip_pad_iso] exit=139 sig=11 pc=0x7fd6629a1363 addr=0x7fd662bab020 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C4B_07_chain_netfront_to_11329b_blkfront_slub] exit=132 sig=4 pc=0x62f7025bc400 addr=0x62f7025bc400 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C4B_08_full_2step_backend_to_appvm_chain] exit=139 sig=11 pc=0x62f7025be82d addr=0x7fd662bab000 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[CHAIN_METRICS] mode=PRE_FIX dom0_dma_pc=0 dom0_ipc_pc=0 appvm_front_pc=0 cases=8 observed_pc_zero=8 pc_unknown=0 pc_controlled_1=0
SUITE PASS (PRE-FIX (unpatched)): 8/8 chain cases verified (canary_hits=0, observed_PC_CONTROLLED_0=8, pc_unknown=0).

=== Lane 22 Multi-Step Reverse-Boundary PC-Chain Suite [POST-FIX (-DFIX_APPLIED)] ===
[00_positive_victim_dispatch_calibration] exit=0 sig=0 pc=0x55d88a08c430 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=1 msg_valid=1 pc_unknown=0 PC_CONTROLLED=1
[C4A_01_hop1_usbip_host_uaf_and_dma0] exit=0 sig=0 pc=0x55d88a08c430 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C4A_02_hop2_assumed_sysusb_iommu_dma] exit=0 sig=0 pc=0x55d88a08c430 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C4A_03_hop3_assumed_sysusb_input_proxy_qrexec] exit=0 sig=0 pc=0x55d88a08c430 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C4A_04_full_3hop_usb_to_dom0_chain] exit=0 sig=0 pc=0x55d88a08c430 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C4B_05_stage1_11329a_netfront_double_fetch] exit=0 sig=0 pc=0x55d88a08c430 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C4B_06_chain_netfront_to_11329c_usbip_pad_iso] exit=0 sig=0 pc=0x55d88a08c430 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C4B_07_chain_netfront_to_11329b_blkfront_slub] exit=0 sig=0 pc=0x55d88a08c430 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C4B_08_full_2step_backend_to_appvm_chain] exit=0 sig=0 pc=0x55d88a08c430 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[CHAIN_METRICS] mode=POST_FIX dom0_dma_pc=0 dom0_ipc_pc=0 appvm_front_pc=0 cases=8 observed_pc_zero=8 pc_unknown=0 pc_controlled_1=0
SUITE PASS (POST-FIX (-DFIX_APPLIED)): 8/8 chain cases verified (canary_hits=0, observed_PC_CONTROLLED_0=8, pc_unknown=0).
```

</details>
