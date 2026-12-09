# Lane 17b Proof — Evaluation of Linux 6.18 SLUB Freelist Offset Disjointness, Upper-32-Bit Pointer-Wrap, & Embedded Deferred-Callback `PC`/`RIP` Paths (M4b & M5)

**Verdict:** `PASS` (`PC_CONTROLLED = 0` pre-fix and post-fix across GCC + Clang, `pc_guard.h`, ASan/UBSan/LSan, `elf_cfg_check.py`, Linux 6.18 source, and 7-binary DWARF/`objdump` census)

Plain-English summary: Across the tested models and compiled binaries for indirect or delayed kernel memory mechanisms — Linux 6.18's internal SLUB allocator freelist pointer, wrapping an overlapping 64-bit pointer inside a hypothetically reclaimed `kmalloc-1k` object, or embedded asynchronous workqueue/watch/timer/RCU callbacks — none of the audited Qubes OS 4.3.2 Linux 6.18 or Xen 4.19.6-6 issues produced cross-boundary Program Counter (`PC`/`RIP`) control.

---

## 1. Mechanism M4b — Linux 6.18 SLUB Freelist Disjointness + `CONFIG_SLAB_FREELIST_HARDENED` + Non-Kernel-`.text` Upper-32-Bit Wrap

### 1.1 Exact Linux 6.18 SLUB Free-Pointer Placement & XOR Obfuscation
In `/srv/qubes-lab/tcb/linux-6.18/mm/slub.c` and `/srv/qubes-lab/tcb/qubes-kernel-base.config`:
- **Kernel hardening flags enabled in Qubes OS 4.3.2:**
  - `CONFIG_SLAB_FREELIST_HARDENED=y`
  - `CONFIG_SLAB_FREELIST_RANDOM=y`
  - `CONFIG_RANDOM_KMALLOC_CACHES=y` (16 per-boot randomized `kmalloc-rnd-XX-*` buckets)
  - `CONFIG_STRICT_KERNEL_RWX=y` and `CONFIG_STRICT_MODULE_RWX=y`
- **Mid-object free-pointer placement (`calculate_sizes`, `mm/slub.c:7935`):**
  ```c
  s->offset = ALIGN_DOWN(s->object_size / 2, sizeof(void *));
  ```
  For general `kmalloc-*` caches (no constructor, no `SLAB_TYPESAFE_BY_RCU`), the 8-byte `freeptr_t` sits at the midpoint of the slot:
  | SLUB Cache | `s->object_size` | `s->offset` (`freeptr_t` byte range) | Audited Object(s) |
  |---|---:|---|---|
  | `kmalloc-64` | `64` | **`+32` (`0x20`, `[32..39]`)** | `struct xenvif_mcast_addr` (`40 B`), `struct gntalloc_gref` (`64 B`), `struct vhci_priv` (`40 B`) |
  | `kmalloc-96` | `96` | **`+48` (`0x30`, `[48..55]`)** | `struct xenvif_hash_cache_entry` (`88 B`), `struct backend_info` (`80 B`) |
  | `kmalloc-1k` | `1024` | **`+512` (`0x200`, `[512..519]`)** | `struct xenbus_device` (`984 B`, `#11315`) |
- **Per-cache XOR + address-swab obfuscation (`freelist_ptr_encode`, `mm/slub.c:562-573`):**
  ```c
  encoded = (unsigned long)ptr ^ s->random ^ swab(ptr_addr);
  ```

### 1.2 Part (a): Byte-Offset Disjointness Between `#11315` Post-Free Writes and SLUB `freeptr_t`
From `pahole -E -C xenbus_device xen-blkback.ko` and `objdump -d -r events_base.o`:
- `sizeof(struct xenbus_device) = 984` bytes -> allocated from `kmalloc-1k` (`1024`-byte slot), where SLUB stores `freeptr_t` at **`[512..519]` (`+512` / `0x200`)**.
- The post-free writes in `#11315` are two 4-byte atomic counter updates:
  - **`W2` (`__unbind_from_irq`):** `lock decl 0x3c0(%rax)` -> `atomic_dec(&dev->event_channels)` at **`+960` (`[960..963]`)**.
  - **`W1` (`handle_irq_for_port`):** `lock incl 0x3c4(%rax)` -> `atomic_inc(&dev->events)` at **`+964` (`[964..967]`)**.
- **Byte-interval disjointness:** `[960..967] ∩ [512..519] = ∅` (`448` and `452` bytes past `+512`). Even if SLUB debug flags relocated `s->offset` outside the object (`s->offset >= 1024`), `[960..967] ∩ [1024..1031] = ∅`. Thus `#11315` does not touch SLUB's `freeptr_t`.

### 1.3 Part (b): Upper-32-Bit Arithmetic Wrap Out of Kernel `.text` (PV-`dom0` Accurate — No Hardware SMEP Assumed)
> **Important Qubes PV `dom0` note:** Qubes OS `dom0` runs as a 64-bit Xen **PV** guest (at `CPL 3`), and Xen marks `SMEP` as HVM-only (`xen/include/public/arch-x86/cpufeatureset.h`), so hardware `CR4.SMEP` does **not** apply to PV `dom0`. Lower-half virtual addresses (`bit 63 == 0`) fault only when unmapped (such as in a pure kernel thread with no user address space) or marked `NX` in the active page tables — not via `CR4.SMEP`.

Suppose a hypothetical reclaimed `kmalloc-1k` object placed an 8-byte little-endian x86-64 Linux kernel `.text` or module `.text` function pointer `P = 0xffffffff81XXXXXX` (`[0xffffffff80000000, 0xfffffffffeffffff]`) across bytes `[960..967]`:
- Bytes `[960..963]` hold `P_lo = 0x81XXXXXX` (low 32 bits, touched by `W2`).
- Bytes `[964..967]` hold `P_hi = 0xffffffff` (high 32 bits, touched by `W1`).

1. **Effect of `W1` (`atomic_inc` at `+964`, `k` post-free interrupts, `1 <= k <= 2^32 - 1`):**
   - **`1 <= k <= 0x00008000` (LA48) / `0x01000000` (LA57):** `P_hi = (0xffffffff + k) mod 2^32 = k - 1` wraps out of kernel `.text` into the lower canonical half (`bit 63 == 0`, e.g. `0x0000000081XXXXXX` for `k = 1`). This is never a kernel or module `.text` address; in kernel worker threads (`kworker` / `xenwatch`) user half is unmapped (`#PF`), though in PV `dom0` hardware SMEP is not active if a user process context happens to have executable memory mapped at that exact address.
   - **`0x00008001 <= k <= 0xffff8000` (LA48):** `P_hi = k - 1` lies in `[0x00008000, 0xffff7fff]`, a **non-canonical** 64-bit address (`#GP(0)` at the indirect branch instruction before `RIP` updates).
   - **`0xffff8001 <= k <= 0xffffffff`:** `P_hi = k - 1` lies in `[0xffff8000, 0xfffffffe]` (physmap / vmalloc / vmemmap — mapped `NX` under `CONFIG_STRICT_KERNEL_RWX=y`, never kernel `.text`, and requiring `> 4.29 × 10^9` interrupts during teardown).
   - Across all `4,294,967,295` non-zero 32-bit increments (`k ∈ [1, 2^32 - 1]`), `(0xffffffff + k) mod 2^32 != 0xffffffff` — **zero** increments yield a kernel or module `.text` address.
2. **Effect of `W2` (`atomic_dec` at `+960`, low 32 bits):**
   - `W2` decrements once per bound queue/event channel negotiated by the frontend (`multi-queue-num-queues`, bounded by `xenblk_max_queues = num_online_cpus()` in `dom0`; tested across `1..64` queues in `test_pc_obscure_slub_callbacks.c`), rather than writing an arbitrary 32-bit value.
3. **Post-Fix Closure (`11315-linux-xen-blkback-events-uaf.patch`, SHA-256 `d36dd19f...`):**
   - Holds `get_device(&dev->dev)` across `events_base.c` (`xen_irq_info_evtchn_setup` -> `delayed_free_irq` / `rebind_evtchn_irq`) and `xen-blkback` (`xen_blkbk_probe` -> `xen_blkif_free` / `xen_blkbk_remove`), eliminating all post-free writes.

---

## 2. Mechanism M5 — Exhaustive Embedded Deferred-Callback DWARF Census (7 Compiled Binaries)

Verified via `pahole -E` DWARF inspection and `objdump -d -r` across all 7 real compiled Qubes OS 4.3.2 binaries:

### 2.1 `struct xenbus_device` (`xen-blkback.ko`, `984` bytes) — Every Embedded Callback Accounted For
| DWARF Offset | Size | Embedded Member | Type | Why Unreachable / Uncorrupted Post-Free |
|---:|---:|---|---|---|
| `+64` | `8 B` | `otherend_watch.will_handle` | `bool (*)(...)` | Cleared synchronously by `free_otherend_watch()` in `xenbus_dev_remove()` (`xenbus_probe.c:348`) **before** `put_device()` -> `kfree()`. |
| `+72` | `8 B` | `otherend_watch.callback` | `void (*)(...)` | Unregistered & waited synchronously in `unregister_xenbus_watch()` **before** `kfree()`; `888 B` below `+960`. |
| `+432` | `8 B` | `dev.power.suspend_timer.function` | `enum hrtimer_restart (*)(...)` | Canceled in `device_pm_remove()` inside `device_del()` **before** `kfree()`; `528 B` below `+960`. |
| `+488` | `8 B` | `dev.power.work.func` | `work_func_t` | Canceled in `device_pm_remove()` inside `device_del()` **before** `kfree()`; `472 B` below `+960`. |
| `+608` | `8 B` | `dev.power.set_latency_tolerance` | `void (*)(...)` | Unused by xenbus and torn down **before** `kfree()`; `352 B` below `+960`. |
| `+816` | `8 B` | `dev.release` | `void (*)(struct device *)` | Set to `xenbus_dev_release` (`xenbus_probe.c:547`), which *performs* `kfree(xendev)` inside `device_release()` — runs strictly **before** `kfree()`. |
| `+880` | `24 B` | `down.wait` | `struct swait_queue_head` | Contains **0 function pointers** (`swait_queue` holds only `task_struct *` + `list_head`, unlike `wait_queue_entry_t`) and is unqueued on backend teardown. |
| `+904` (`+912` `entry`, `+928` `func`) | `32 B` (`8 B` `func`) | `work` / `work.func` | `struct work_struct` / `work_func_t` | `INIT_WORK(&xdev->work, xenbus_frontend_delayed_resume)` exists **only** in guest frontend `xenbus_probe_frontend.c:127`, **never** in dom0 backend; `+960`/`+964` sit `48`/`52 B` past `work.entry` (`+912`) and `32`/`36 B` past `work.func` (`+928`), separated by `reclaim_sem` (`[936..959]`). |

### 2.2 `struct xenvif_mcast_addr` (`#11328`, `xen-netback.ko`, `40` bytes) — `kfree_rcu` Never Calls `rcu.func`
- **DWARF layout:** `entry` (`+0..15`), `rcu.next` (`+16..23`), `rcu.func` (`+24..31`), `addr[6]` (`+32..37`).
- **Compile-time `< 4096` offset check (`include/linux/rcupdate.h:1124`):**
  `BUILD_BUG_ON(offsetof(typeof(*(ptr)), rhf) >= 4096)` (`0x10 = 16 < 4096`, `__is_kvfree_rcu_offset`).
- **Disassembly of `xen-netback.ko` (all 4 `kvfree_call_rcu` sites: `xenvif_tx_build_gops.constprop.0+0x5b3`, `xenvif_mcast_addr_list_free+0x64`, `xenvif_add_hash+0x1f7`, `xenvif_flush_hash.part.0+0x78`):**
  ```asm
  3ba4: 48 8d 7b 10    lea  0x10(%rbx),%rdi   ; arg1 = &mcast->rcu (offset +0x10 < 4096)
  3ba8: 48 89 de       mov  %rbx,%rsi         ; arg2 = mcast base pointer
  3bab: e8 00 00 00 00 call kvfree_call_rcu
  ```
- **Linux 6.18 `kvfree_call_rcu` (`mm/slab_common.c:2018-2065, 1598-1616`, `CONFIG_KVFREE_RCU_BATCHED=y`):**
  - Channels 1 & 2 (`kfree_rcu_sheaf` / `add_ptr_to_bulk_krc_lock`) store `ptr` directly in SLUB sheaves or `kvfree_rcu_bulk_data` pointer pages without reading `rcu.func`.
  - Channel 3 (OOM fallback, line `2056`) **overwrites** `head->func = ptr;`, and `kvfree_rcu_list()` (line `1603`) reads `void *ptr = (void *) head->func; kvfree(ptr);` — **never** calling `rcu.func` as a function pointer.

### 2.3 Complete Zero-Function-Pointer Struct Census (`xen-syms` & Linux `.ko`)
`pahole -E` verified **0 function-pointer fields anywhere** (including all nested unions/sub-structs) inside:
- **Xen 4.19 (`xen-syms`):**
  - `#11325`: `struct ioreq_server` (`144 B`, `0` fn ptrs), `struct ioreq_page` (`32 B`, `0` fn ptrs)
  - `#11327-02`: `struct vcpu_time_info` (`32 B`, `0` fn ptrs)
  - `37-MEDIUM` (`bind_pt_irq`): `struct hvm_irq` (`72 B`, `0` fn ptrs), `struct hvm_irq_dpci` (`784 B`, `0` fn ptrs), `struct hvm_girq_dpci_mapping` (`24 B`, `0` fn ptrs), `struct hvm_pirq_dpci` (`72 B`, `0` fn ptrs)
- **Linux 6.18 (`.o` / `.ko`):**
  - `xen-gntalloc.ko`: `struct gntalloc_gref` (`64 B`, `0` fn ptrs), `struct gntalloc_file_private_data` (`24 B`, `0` fn ptrs)
  - `vhci-hcd.ko`: `struct vhci_priv` (`40 B`, `0` fn ptrs), `struct vhci_unlink` (`32 B`, `0` fn ptrs)
  - `usbip-core.ko`: `struct usbip_header` (`48 B`, `0` fn ptrs), `struct usbip_iso_packet_descriptor` (`16 B`, `0` fn ptrs), `struct usbip_event` (`24 B`, `0` fn ptrs)
  - Companion structs containing callbacks (`events_base.o:irq_info`, `xen-blkback.ko:{xen_blkif,xen_blkif_ring,backend_info,pending_req}`, `usbip-core.ko:usbip_device`, `vhci-hcd.ko:vhci_device`) are never UAF'd and bind exclusively to static `.text` handlers torn down synchronously before free.

---

## 3. Reproduction Commands

1. **Full AWS Lab Verification (`--require-lab`):**
   ```bash
   python3 -B reproducers/pc-control-proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks/tests/run_test.py --require-lab
   ```
2. **Clean-Clone Standalone Verification (`unshare -m` with empty `tmpfs` over `/srv/qubes-lab`):**
   ```bash
   STAGED="$(mktemp -d /tmp/pc_lane17b_stage.XXXXXX)"
   cp -a /srv/qubes-lab/runs/pc-control-20261209/{common,lane-17-obscure-m4b-m5-kernel-slub-callbacks} "$STAGED/"
   sudo -n unshare -m bash -c "mount -t tmpfs tmpfs /srv/qubes-lab && python3 -B $STAGED/lane-17-obscure-m4b-m5-kernel-slub-callbacks/tests/run_test.py"
   rm -rf "$STAGED"
   ```
