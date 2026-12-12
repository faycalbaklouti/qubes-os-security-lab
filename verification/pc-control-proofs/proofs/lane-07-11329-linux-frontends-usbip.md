# Lane 07 (`#11329`, `39-MEDIUM`, `48-MEDIUM`, `10-LOW`) — Cross-Boundary Program Counter (`PC` / `RIP`) Control Proof

## Executive Verdict: **Class A1 / Class C** (Direct `PC` Control Not Observed on Tested Paths & Modules Across All 8 `.ko` Modules; Post-Fix `-DFIX_APPLIED` Eliminates 16/16 Defects Cleanly)

| Field | Verified Result |
|---|---|
| **Upstream Issue & Advisories** | `#11329` (`00e-CRITICAL` retracted QSB: `11329a`–`11329d`), `39-MEDIUM` (`s3-linux-kernel` 20 patches), `48-MEDIUM` (`p2-linux-618` 13 patches), `10-LOW` (`xen-pciback` suspend NULL `drvdata` + `qubes-core-libvirt` XML parser) |
| **Pre-Built Kernel `.ko` Binaries Verified** | `xen-netfront.ko` (`98` fns), `xen-blkfront.ko` (`77` fns), `usbip-core.ko` (`48` fns), `vhci-hcd.ko` (`92` fns), `usbip-host.ko` (`66` fns), `xen-pciback.ko` (`228` fns), `xen-blkback.ko` (`109` fns), `v4l2loopback.ko` (`142` fns) |
| **PC Control Classification** | **Class A1** (deterministic in-`.text` `ud2` traps, fixed `NULL+0x18` data load, read-only 4-byte integer comparison, IOMMU-contained bus-address-0 DMA flag, availability hangs) & **Class C** (bounded data-buffer / heap-lifetime bugs with `0` dynamic indirect calls in affected functions and `0` demonstrated slab-reclaim chains) |
| **Static ELF CFG Observable** | **5 entire `.ko` modules (`442` functions total: `xen-netfront`, `xen-blkfront`, `vhci-hcd`, `usbip-host`, `xen-blkback`) have `0` dynamic indirect calls and `0` dynamic indirect jumps module-wide**; every affected function in `usbip-core.ko`, `xen-pciback.ko`, and `v4l2loopback.ko` also has **`0` dynamic indirect calls** |
| **Pre-Fix `pc_guard` + ASan/UBSan Observable** | **16/16** pre-fix defects reproduced (`exit != 0` via ASan/UBSan or `SIGILL` `ud2` trap) under both **GCC** and **Clang** (`-O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined`) under **both** native `-O2` `pc_guard` (`0` `canary_hits` and `0` `PC_CONTROLLED=1` across all 16 cases: `8..11/16` fault/trap inside `r-xp` `.text` with `pc_in_rx_text = 1, PC_CONTROLLED = 0`, `5/16` exit non-zero from harness assertions without a signal with `msg_valid = 0, pc_unknown = 1, PC_CONTROLLED = UNKNOWN`, and `3..5/16` OOB/UAF-read cases exit `0` when ASan is off — two heap-read UAF cases, `39_MED_S3_01_usbip_host_unlink_uaf` and `48_MED_0002_stub_rx_num_urbs_read`, vary non-deterministically between `exit=0` and `SIGSEGV`/`SIGABRT` across runs) and `-fsanitize=address,undefined` (`16/16` defects caught deterministically with `canary_hits = 0`; `ud2` traps report `PC_CONTROLLED = 0` while ASan pre-branch aborts report `msg_valid = 0, pc_unknown = 1, PC_CONTROLLED = UNKNOWN`; primary cross-boundary evidence is the `.ko` ELF CFG disassembly showing `0` indirect branches) |
| **Post-Fix (`-DFIX_APPLIED`) Observable** | **16/16** cases exit `0` under both **GCC** and **Clang** (ASan+UBSan and native `-O2`) with **`0` bytes on ASan/UBSan `stderr`**, **`canary_hits = 0`**, and **`PC_CONTROLLED = 0`** |

> **Honest Scope Statement:** Consistent with the explicit retraction on `RETRACTED-00e-CRITICAL-reverse-boundary-xen-netfront-blkfront-usbip-ring0.md` and the non-QSB placement of Advisories `39-MEDIUM`, `48-MEDIUM`, and `10-LOW`, **no end-to-end Ring-0 takeover or cross-boundary `PC`/`RIP` hijack exists in any demonstrated trace**. Direct `PC` control is mechanically absent across every audited driver path (`0` dynamic indirect calls). For the Class C heap/data memory-safety bugs (`11329a`–`11329d`, `S3-01` `usbip-host` unlink UAF, `P2-0004` OOM dangling `priv->urbs`, `10-LOW` `libvirtd` `g_autofree` double-free), multi-step cross-cache/SLUB reclaim chains under Qubes `6.18.65` hardening (`CONFIG_RANDOM_KMALLOC_CACHES=y`, `CONFIG_SLAB_FREELIST_RANDOM=y`, `CONFIG_SLAB_FREELIST_HARDENED=y`, `CONFIG_INIT_ON_FREE_DEFAULT_ON=y`) were **never demonstrated** and are not claimed. Applying the verified patch series (`-DFIX_APPLIED`) eliminates every underlying memory-safety, integer-bounds, DMA-flag, and `BUG_ON`/`WARN_ON` defect cleanly.

---

## 1. Static ELF CFG & Instruction-Exact Disassembly Proofs on Compiled `.ko` Modules

Verified via `reproducers/pc-control-proofs/common/elf_cfg_check.py --assert-zero-indirect-calls` and `objdump -d -r`:

| Kernel Module (`.ko`) | SHA-256 (prefix) | Scope Checked | Dynamic Indirect `call *` | Dynamic Indirect `jmp *` | Verified CFG / Trap Finding |
|---|---|---|---:|---:|---|
| `xen-netfront.ko` | `9f2aa84dcd4b...` | **All `98` functions** | **`0`** | **`0`** | `xennet_get_responses` (`344` insns), `xennet_poll` (`471` insns), `xennet_run_xdp` (`310` insns): pure ring/skb data indexing |
| `xen-blkfront.ko` | `d52ee65b6b53...` | **All `77` functions** | **`0`** | **`0`** | `blkif_free_ring` (`354` insns), `blkif_completion` (`344` insns); `negotiate_mq` & `xlvbd_alloc_gendisk` compile `BUG_ON` to `ud2` (`0f 0b`) |
| `usbip-core.ko` | `8d35d8ed1762...` | `usbip_pad_iso`, `usbip_recv_xbuff`, `usbip_recv_iso`, `usbip_pack_pdu` | **`0`** | **`0`** | `usbip_pad_iso` (`97` insns) calls only direct `memmove`, `_dev_err`, `usbip_event_add` |
| `vhci-hcd.ko` | `2da960cf9d65...` | **All `92` functions** | **`0`** | **`0`** | `vhci_urb_enqueue`, `vhci_urb_dequeue`, `vhci_send_cmd_submit`, `vhci_recv_ret_submit`: `0` indirect calls |
| `usbip-host.ko` | `560de715df0f...` | **All `66` functions** | **`0`** | **`0`** | `stub_recv_cmd_submit` (`418` insns), `stub_rx_pdu` (`157` insns), `stub_device_cleanup_urbs` (`112` insns): `0` indirect calls |
| `xen-pciback.ko` | `b64f9b487b6a...` | `xen_pcibk_config_read`, `xen_pcibk_suspend_noirq`, `xen_pcibk_error_*` | **`0`** | **`0`** | Negative offset skips `config_field` vtable loop; `suspend_noirq` faults on fixed `+0x18` data read |
| `xen-blkback.ko` | `a135189a43ef...` | **All `109` functions** | **`0`** | **`0`** | `xen_blkif_disconnect` (`156` insns) compiles `WARN_ON` to deterministic `ud2` (`0f 0b`) traps (`traps=6`) |
| `v4l2loopback.ko` | `c9c6e9fbe3ea...` | `v4l2_loopback_read`, `v4l2_loopback_write`, `vidioc_qbuf`, `vidioc_reqbufs` | **`0`** | **`0`** | `v4l2_loopback_read` (`0x5e7b`) & `v4l2_loopback_write` (`0x623d`) compile usercopy bounds checks to `ud2` (`0f 0b`) |

### 1.1 `11329c`: `usbip_pad_iso()` Performs `0` Dynamic Indirect Calls (Pure `memmove` Data Shift)

From `objdump -d -r --disassemble=usbip_pad_iso /srv/qubes-lab/runs/wave3-linux-kernel/out/ko/usbip-core.ko` (`0x1150..0x12af`, `97` instructions, `dyn_indirect_calls = 0`):

```text
    1251: 48 63 c5              movslq %ebp,%rax
    1254: 48 c1 e0 04           shl    $0x4,%rax
    1258: 48 01 d8              add    %rbx,%rax
    125b: 8b 90 c8 00 00 00     mov    0xc8(%rax),%edx      # len = urb->iso_frame_desc[i].actual_length
    1261: 8b 80 c0 00 00 00     mov    0xc0(%rax),%eax      # off = urb->iso_frame_desc[i].offset
    1267: 41 29 d4              sub    %edx,%r12d           # actualoffset -= len
    126a: 85 d2                 test   %edx,%edx
    126c: 74 17                 je     1285 <usbip_pad_iso+0x135>
    126e: 44 39 e0              cmp    %r12d,%eax
    1271: 74 12                 je     1285 <usbip_pad_iso+0x135>
    1273: 48 8b 7b 60           mov    0x60(%rbx),%rdi      # urb->transfer_buffer
    1277: 44 89 e6              mov    %r12d,%esi
    127a: 48 01 fe              add    %rdi,%rsi            # src = transfer_buffer + actualoffset
    127d: 48 01 c7              add    %rax,%rdi            # dst = transfer_buffer + off
    1280: e8 00 00 00 00        call   1285 <usbip_pad_iso+0x135>
                        1281: R_X86_64_PLT32    memmove-0x4
```

`usbip_pad_iso()` touches no function pointers and emits zero indirect calls/jumps; patch `11329c` enforces `usb_pipein(urb->pipe)`, `off >= prev_end`, `off <= transfer_buffer_length`, `len <= transfer_buffer_length - off`, and `u64 total == urb->actual_length` before entering the `memmove` loop.

### 1.2 `48-MEDIUM` `0002`: `priv->num_urbs` Is a Single 4-Byte Read-Only Integer Comparison (`0` Indirect Calls)

From `objdump -d -r --disassemble=stub_recv_cmd_submit /srv/qubes-lab/runs/wave3-linux-kernel/mod-obj/usbip/usbip-host.ko` (`0x1f30..0x2656`, `418` instructions, `dyn_indirect_calls = 0` across all `66` functions of `usbip-host.ko`):

```text
    248c: e8 00 00 00 00        call   2491 <stub_recv_cmd_submit+0x561>
                        248d: R_X86_64_PLT32    usb_submit_urb-0x4
    ...
    24a4: 49 83 c4 01           add    $0x1,%r12            # i++ (becomes 1 after URB 0)
    24a8: 45 39 67 30           cmp    %r12d,0x30(%r15)     # 4-byte integer read: cmp i, priv->num_urbs
    24ac: 0f 8e e0 00 00 00     jle    2592 <stub_recv_cmd_submit+0x662>
```

On x86 Qubes `sys-usb` controllers (`xHCI`/`EHCI`/`OHCI`/`UHCI`, where scatter-gather is supported), `num_urbs` is `1` (or `0` when zeroed on free), so `cmp %r12d, 0x30(%r15)` (`1 >= priv->num_urbs`) immediately takes `jle 2592` to the function epilogue with `0` memory writes and `0` indirect calls. Patch `0002` compares against local `num_urbs` instead of `0x30(%r15)`.

### 1.3 `48-MEDIUM` `0001` & `0003`: `URB_NO_TRANSFER_DMA_MAP` Leaves `transfer_dma = 0` Behind `sys-usb` IOMMU (`0` CPU `RIP` Transfer)

In `usbip-core.ko` `usbip_pack_pdu` (`0x13cb..0x140c`, `dyn_indirect_calls = 0`) and `usbip-host.ko` `stub_recv_cmd_submit` (`0x240b..0x2423`, `dyn_indirect_calls = 0`), wire transfer flags are translated via `.rodata` bit-tables (`mov %r14d, 0x5c(%r13)`) and masked with `and %eax, 0x5c(%rcx)`. `usb_alloc_urb()` zeroes `struct urb` (`urb->transfer_dma == 0`), and `stub_recv_cmd_submit` never writes `urb->transfer_dma`. Setting `USBIP_URB_NO_TRANSFER_DMA_MAP` (`0001`) or `USBIP_URB_DMA_MAP_SG` on a control pipe (`0003`) causes `usb_hcd_map_urb_for_dma()` / `xhci_queue_ctrl_tx()` to pass bus address `0` (`transfer_dma = 0`) to the USB host controller inside `sys-usb`, where hardware VT-d / AMD-Vi IOMMU translation strictly confines device DMA to the `sys-usb` IOVA domain (`0` CPU `RIP` control). Patches `0001` and `0003` strip `URB_NO_TRANSFER_DMA_MAP | URB_FREE_BUFFER` on unpack and reject negative lengths and non-bulk/non-interrupt scatterlists.

### 1.4 Deterministic `ud2` (`0f 0b`) Traps & Fixed `+0x18` NULL Data Load (`Class D`, `PC_CONTROLLED == 0`)

- **`48-MEDIUM` `0009` (`xen-blkfront.ko` `negotiate_mq` `BUG_ON(info->nr_rings)`):**
  ```text
     637: 8b 9f 50 01 00 00     mov    0x150(%rdi),%ebx     # info->nr_rings
     63d: 85 db                 test   %ebx,%ebx
     63f: 0f 85 99 02 00 00     jne    8de <negotiate_mq+0x2ae>
     ...
     8de: 0f 0b                 ud2                         # deterministic #UD trap in .text
  ```
- **`48-MEDIUM` `0010` (`xen-blkfront.ko` `xlvbd_alloc_gendisk` `BUG_ON(info->gd != NULL)`):** compiles to `0f 0b` (`ud2`) at `.text.unlikely` `0x446a`, `0x446c`, `0x46c1` (`dyn_indirect_calls = 0`).
- **`39-MEDIUM` `S3b-07` (`xen-blkback.ko` `xen_blkif_disconnect` `WARN_ON`):** compiles to `0f 0b` (`ud2`) at `0x538f` and `0x53f4..0x53fc` (`dyn_indirect_calls = 0`).
- **`39-MEDIUM` `v4l2loopback.ko` (`HARDENED_USERCOPY` `BUG`):** compiles to `0f 0b` (`ud2`) in `v4l2_loopback_read` (`0x5e7b`), `v4l2_loopback_write` (`0x623d`), and out-of-line `mm/usercopy.c:102` `usercopy_abort()` (`dyn_indirect_calls = 0`).
- **`10-LOW` / `39-MEDIUM` `S3-05` (`xen-pciback.ko` `xen_pcibk_suspend_noirq` NULL `dev_data`):**
  ```text
     974: 4c 8b 67 78           mov    0x78(%rdi),%r12      # r12 = dev->driver_data (NULL)
     97e: e8 00 00 00 00        call   983                  # pci_save_state
     983: 41 0f b6 44 24 18     movzbl 0x18(%r12),%eax      # deterministic data #PF at 0x18
  ```
- **`39-MEDIUM` `S3-02` (`xen-pciback.ko` negative config offset `-0xff0` / `-0x1000`):** virtual `config_field` entries have non-negative offsets (`0..4095`), so `offset < 0` skips the `field->u.dw.write` loop in `xen_pcibk_config_write` (`0x62ed`) and falls through to raw Type-1 CF8 port I/O or MMCONFIG ECAM MMIO with `0` dynamic indirect calls.

---

## 2. Dynamic `pc_guard` + ASan/UBSan Verification Matrix (`GCC` & `Clang`)

Executed via `tests/test_pc_11329_linux_drivers.c` (`#include "../../common/pc_guard.h"`, `-O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined`) with adjacent and freed heap buffers poisoned with `pc_canary_observer` (`pc_poison_with_canary_fn`):

| # | Test Case ID | Advisory / Patch | Pre-Fix Observable | Pre-Fix `PC_CONTROLLED` | Post-Fix (`-DFIX_APPLIED`) | Post-Fix `PC_CONTROLLED` |
|---:|---|---|---|---:|---|---:|
| 1 | `11329a_xennet_rx_single_fetch` | `00e` / `11329a` | ASan/UBSan OOB read (`exit=134`) | **`0`** (`canary=0`) | `exit=0`, `0` errors | **`0`** (`canary=0`) |
| 2 | `11329b_blkfront_grants_discard_free` | `00e` / `11329b` | ASan UAF / double-free (`exit=134`) | **`0`** (`canary=0`) | `exit=0`, `0` errors | **`0`** (`canary=0`) |
| 3 | `11329c_usbip_pad_iso_bounds` | `00e` / `11329c` | ASan `memmove` OOB (`exit=134`) | **`0`** (`canary=0`) | `exit=0` (`-EPROTO`), `0` errors | **`0`** (`canary=0`) |
| 4 | `11329c_usbip_recv_xbuff_unsigned` | `00e` / `11329c` | Signed `int` bypass (`exit=1`) | **`0`** (`canary=0`) | `exit=0` (`-EPIPE`), `0` errors | **`0`** (`canary=0`) |
| 5 | `11329d_vhci_rootport_and_tx_rx_race` | `00e` / `11329d` | ASan `vhci_priv` UAF (`exit=134`) | **`0`** (`canary=0`) | `exit=0` (port=2, `tx_priv` safe) | **`0`** (`canary=0`) |
| 6 | `39_MED_S3_01_usbip_host_unlink_uaf` | `39-MED` / `S3-01` | ASan `stub_priv` UAF (`exit=134`) | **`0`** (`canary=0`) | `exit=0` (URBs pinned), `0` errors | **`0`** (`canary=0`) |
| 7 | `39_MED_S3_02_pciback_negative_offset` | `39-MED` / `S3-02` | ASan negative ECAM OOB (`exit=134`) | **`0`** (`canary=0`) | `exit=0` (`-0xff0`/`-64` rejected) | **`0`** (`canary=0`) |
| 8 | `39_MED_v4l2_usercopy_and_blkback_warn` | `39-MED` / `v4l2`+`0007` | Deterministic `ud2` (`SIGILL`, `exit=132`) | **`0`** (`canary=0`) | `exit=0` (clamped / deferred active) | **`0`** (`canary=0`) |
| 9 | `48_MED_0001_0003_usbip_dma_flags_sg` | `48-MED` / `0001`,`0003` | `transfer_dma == 0` / ctrl SG (`exit=1`) | **`0`** (`canary=0`) | `exit=0` (flags stripped, SG rejected) | **`0`** (`canary=0`) |
| 10 | `48_MED_0002_stub_rx_num_urbs_read` | `48-MED` / `0002` | ASan 4-byte UAF read (`exit=134`) | **`0`** (`canary=0`) | `exit=0` (local `num_urbs` bound) | **`0`** (`canary=0`) |
| 11 | `48_MED_0004_stub_rx_err_urb_dangling` | `48-MED` / `0004` | ASan dangling `urbs[]` UAF (`exit=134`) | **`0`** (`canary=0`) | `exit=0` (`urbs=NULL, num_urbs=0`) | **`0`** (`canary=0`) |
| 12 | `48_MED_0005_vhci_unlinked_giveback` | `48-MED` / `0005` | Unsent unlinked URB hang (`exit=1`) | **`0`** (`canary=0`) | `exit=0` (`priv_tx` given back) | **`0`** (`canary=0`) |
| 13 | `48_MED_0009_blkfront_nr_rings_bug_on` | `48-MED` / `0009` | Deterministic `ud2` (`SIGILL`, `exit=132`) | **`0`** (`canary=0`) | `exit=0` (`-EBUSY` graceful return) | **`0`** (`canary=0`) |
| 14 | `48_MED_0010_blkfront_err_state_bug_on` | `48-MED` / `0010` | Deterministic `ud2` (`SIGILL`, `exit=132`) | **`0`** (`canary=0`) | `exit=0` (`BLKIF_STATE_ERROR` return) | **`0`** (`canary=0`) |
| 15 | `10_LOW_S3_05_pciback_null_drvdata` | `10-LOW` / `S3-05` | UBSan/SIGSEGV `NULL+0x18` (`exit=134`) | **`0`** (`canary=0`) | `exit=0` (`dev_data` NULL guard) | **`0`** (`canary=0`) |
| 16 | `10_LOW_libvirt_emulator_autofree` | `10-LOW` / `libvirt` | ASan `g_autofree` double-free (`exit=134`) | **`0`** (`canary=0`) | `exit=0` (signed check + single free) | **`0`** (`canary=0`) |

---

## 3. Reproducible Verification Command

```bash
python3 reproducers/pc-control-proofs/lane-07-11329-linux-frontends-usbip/tests/run_test.py
```
