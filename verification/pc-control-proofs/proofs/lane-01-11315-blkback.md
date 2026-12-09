# Lane 01 (`#11315` / `H10-01`) — Cross-Boundary Program Counter (`PC` / `RIP`) Control Proof

## Executive Verdict: **Class C** (Bounded Post-Free Counter Corruption; Direct `PC` Control Not Observed on Tested Paths & Modules; Post-Fix Zero UAF)

| Field | Verified Result |
|---|---|
| **Upstream Issue / Finding** | `#11315` (`H10-01`) — Guest-triggerable `dom0` kernel use-after-free in `xen-blkback` and `events_base.c` |
| **Advisory** | `/srv/qubes-lab/tracker/advisories/01-in-qubes-threat-model-qsb/01-HIGH-dom0-kernel-xen-blkback-uaf.md` |
| **Verified Patch** | `/srv/qubes-lab/tracker/patches/verified/linux-kernel/11315-linux-xen-blkback-events-uaf.patch` (`SHA-256: d36dd19f22d0c994218f3ad7c53eab06a37c6485e56fe449df8057a3ea0a84e1`) |
| **Cross-Boundary Trigger** | Compromised default PVH/HVM Linux qube writes `0` (`XenbusStateUnknown`) to its own XenStore `device/vbd/<vdev>/state` node (`n<domid>,r0`) while VBD requests are in flight (`ring->inflight > 0`) |
| **PC Control Classification** | **Class C** — Direct post-free `PC` / `RIP` control from `struct xenbus_device` was **not observed on the tested paths and disassembled binaries** (`0` dynamic indirect `call *` or `jmp *` instructions loading targets from `xendev` on every post-free reachable path) |
| **Pre-Fix `pc_guard` Observable** | `PC_CONTROLLED = 0`, `canary_hits = 0`, `pc_in_rx_text = 1`, `ind_br_fault = 0` under both full 1024-byte `pc_poison_with_canary_fn` and full 1024-byte `pc_poison_with_sentinel` (`0x00005a5a5a5a5a50`); only 4-byte atomic counter updates occur at `+960` (`event_channels`) and `+964` (`events`) |
| **Pre-Fix ASan/UBSan Observable** | Deterministic `heap-use-after-free` (`exit = 1`) on 4-byte writes at `+960` (`__unbind_from_irq`) and `+964` (`handle_irq_for_port`) inside the `1024`-byte `kmalloc-1k` region |
| **Slab-Reclaim Chain Status** | **Not demonstrated** (`RECLAIMS_OF_FREED_ADDRESS = 0` live in `Trace 17`; `1/16` per-boot bucket isolation under `CONFIG_RANDOM_KMALLOC_CACHES=y`, `RANDOM_KMALLOC_CACHES_NR=15`; `CONFIG_SLAB_FREELIST_RANDOM=y`, `CONFIG_SLAB_FREELIST_HARDENED=y`, `CONFIG_INIT_ON_FREE_DEFAULT_ON=y`, `CONFIG_RANDOMIZE_BASE=y`, blind SLUB timing with zero kernel info-leak oracle) |
| **Post-Fix (`11315`) Observable** | `PC_CONTROLLED = 0`, `canary_hits = 0`, **`0` post-free writes**, **`0` ASan/UBSan UAFs (`exit = 0`)**, **`0` LSan/kref leaks**, and **`W2_POINTER_MATCHES = 0`** live on booted CoW `dom0` `6.18.65-patched` (`Trace 34`) |

> **100% Honest Scope Statement:** Pre-fix `#11315` (`H10-01`) is a genuine, live-demonstrated guest-to-`dom0` Linux kernel `kmalloc-1k` use-after-free (`HIGH` severity memory-corruption / integrity / DoS defect inside the Qubes threat model). However, **direct post-free `PC` control from `struct xenbus_device` is not observed on the tested paths and disassembled binaries**: no post-free code path loads a function pointer or vtable pointer from `xendev`. Theoretical multi-step `kmalloc-1k` slab-reclaim chains (corrupting a different victim object reclaimed into the same `1/16` randomized `kmalloc-1k` bucket at byte offsets `960`/`964`) were **never demonstrated** (`RECLAIMS = 0` live). We do not claim multi-step reclaim RCE is prevented by byte-offset disjointness in all kernel workloads, nor do we overclaim it beyond what was proven. Post-fix `11315-linux-xen-blkback-events-uaf.patch` completely eliminates the dangling lifetime and eliminates the post-free dereferences (`PC_CONTROLLED = 0` in the verified models and booted Trace 34).

---

## 1. Exact `struct xenbus_device` DWARF Geometry (`kmalloc-1k`)

Verified directly via `pahole -C xenbus_device` and `pahole -C device` against the compiled Qubes OS 4.3.2 `dom0` kernel object `/srv/qubes-lab/runs/wave3-linux-kernel/out/ko/events_base.o` (`sizeof(struct xenbus_device) == 984` bytes; `kzalloc(sizeof(*xendev) + stringlen)` requests `~1006` bytes -> `1024`-byte `kmalloc-1k` slot):

| Byte Offset (Hex) | Size | Field | Pre-Free vs. Post-Free Lifecycle |
|---|---|---|---|
| `+0` (`0x000`) | `24 B` | `devicetype`, `nodename`, `otherend` | Trailing strings at `+984..+1009`; not dereferenced on normal `xenbus_unmap_ring_vfree()` unmap |
| `+32` (`0x020`) | `48 B` | `otherend_watch` (`will_handle` at `+56`, `callback` at `+64`) | Unregistered synchronously inside `device_unregister()` **before** `put_device()` -> `kfree(xendev)` |
| `+80` (`0x050`) | `784 B` | `struct device dev` (`kref` at `+136`, `driver_data` at `+200` / `0xc8`) | Embedded `struct device` (`to_xenbus_device(d) == d - 0x50`) |
| `+816` (`0x330`) | `8 B` | `dev.release` (`xenbus_dev_release`) | Invoked by `kobject_cleanup()` / `put_device()` **immediately before** `kfree(xendev)` (it *is* the function that calls `kfree(xendev)`); never called again post-free |
| `+864` (`0x360`) | `4 B` | `enum xenbus_state state` | Checked before `device_unregister()` |
| `+904` (`0x388`) | `32 B` | `struct work_struct work` (`work.func` at `+928`) | Bus probe/watch work item; not scheduled by `events_base.c` or deferred `blkif` free |
| **`+960` (`0x3c0`)** | **`4 B`** | **`atomic_t event_channels`** | **Post-free 4-byte `lock decl 0x3c0(%rax)` in `__unbind_from_irq()` (`-1` per unbound queue)** |
| **`+964` (`0x3c4`)** | **`4 B`** | **`atomic_t events`** | **Post-free 4-byte `lock incl 0x3c4(%rax)` in `handle_irq_for_port()` (`+1` if port upcall fires while `!is_active`)** |
| `+968..+979` (`0x3c8..0x3d3`) | `12 B` | `spurious_events`, `jiffies_eoi_delayed`, `spurious_threshold` | Touched only by `xen_irq_lateeoi_locked()`, which is **unreachable post-free** (`kthread_stop` stops `xenblkd` before `kfree()`; `POST_FREE_LATEEOI_ACKS_ON_TARGET_IRQS = 0` live) |

---

## 2. Static ELF CFG & Disassembly Proof on Real Dom0 Kernel Binaries

Executed via `reproducers/pc-control-proofs/common/elf_cfg_check.py` and `objdump -d -r` on `/srv/qubes-lab/runs/wave3-linux-kernel/out/ko/events_base.o` and `/srv/qubes-lab/runs/wave3-linux-kernel/out/ko/xen-blkback.ko`:

### 2.1 Zero Dynamic Indirect Branches on All Post-Free Reachable Paths

| Kernel Binary | Function | Instructions | Dynamic Indirect `call *` | Dynamic Indirect `jmp *` | Post-Free `xendev` Access |
|---|---|---:|---:|---:|---|
| `events_base.o` | `__unbind_from_irq` | `166` | **`0`** | **`0`** | `lock decl 0x3c0(%rax)` (`+960`) |
| `events_base.o` | `handle_irq_for_port` | `82` | **`0`** | **`0`** | `lock incl 0x3c4(%rax)` (`+964`) |
| `events_base.o` | `delayed_free_irq` | `75` | **`0`** | **`0`** | Post-fix only: `put_device(&dev->dev)` while `kref > 0` |
| `events_base.o` | `xen_irq_info_evtchn_setup` | `52` | **`0`** | **`0`** | Setup / `rebind_evtchn_irq` |
| `xen-blkback.ko` | `xen_blkif_disconnect` | `156` | **`0`** | **`0`** | Calls `kthread_stop`, `unbind_from_irqhandler`, `xenbus_unmap_ring_vfree` |
| `xen-blkback.ko` | `xen_blkbk_remove` | `65` | **`0`** | **`0`** | Pre-`kfree` bus remove callback |
| `xen-blkback.ko` | `xen_blkif_deferred_free` *(inlines `xen_blkif_free`)* | `36` | **`0`** | **`0`** | Calls `xen_blkif_disconnect`; post-fix calls `put_device(&dev->dev)` |
| `xen-blkback.ko` | `frontend_changed` | `97` | **`0`** | **`0`** | Calls `device_unregister(&dev->dev)` on `XenbusStateUnknown` |
| `xen-blkback.ko` | `xen_blkbk_probe` | `152` | **`0`** | **`0`** | Initial probe; post-fix calls `get_device(&dev->dev)` |

*(Note: `__unbind_from_irq` and `handle_irq_for_port` are completely unchanged by `11315-linux-xen-blkback-events-uaf.patch`, so their machine instructions in `events_base.o` are identical pre-fix and post-fix.)*

### 2.2 Verbatim Disassembly Proof of Post-Free `xendev` Operations

1. **`events_base.o`: `__unbind_from_irq` (`0xe20..0x10a0`)** — loads `dev = info->u.interdomain` (`0x80(%rbx)`) when `info->type == IRQT_EVTCHN` (`4`), performs a single 4-byte `lock decl 0x3c0(%rax)` (`+960`), and jumps directly to `xen_irq_info_cleanup`:
   ```text
    e85: 66 83 f8 04             cmp    $0x4,%ax
    e89: 0f 84 c8 00 00 00       je     f57 <__unbind_from_irq+0x137>
    ...
    f57: 48 8b 83 80 00 00 00    mov    0x80(%rbx),%rax
    f5e: 48 85 c0                test   %rax,%rax
    f61: 0f 84 65 ff ff ff       je     ecc <__unbind_from_irq+0xac>
    f67: f0 ff 88 c0 03 00 00    lock decl 0x3c0(%rax)
    f6e: e9 59 ff ff ff          jmp    ecc <__unbind_from_irq+0xac>
   ```

2. **`events_base.o`: `handle_irq_for_port` (`0x4530..0x4615`)** — sets `info->is_active = 1` (`xchg %al, 0x5f(%rbx)`), loads `dev = info->u.interdomain` (`0x80(%rbx)`), performs a single 4-byte `lock incl 0x3c4(%rax)` (`+964`), and tail-jumps directly to `generic_handle_irq`:
   ```text
   455c: 86 43 5f                xchg   %al,0x5f(%rbx)
   4563: 66 83 7b 5c 04          cmpw   $0x4,0x5c(%rbx)
   4568: 74 6d                   je     45d7 <handle_irq_for_port+0xa7>
   ...
   45d7: 48 8b 83 80 00 00 00    mov    0x80(%rbx),%rax
   45de: 48 85 c0                test   %rax,%rax
   45e1: 74 87                   je     456a <handle_irq_for_port+0x3a>
   45e3: f0 ff 80 c4 03 00 00    lock incl 0x3c4(%rax)
   ```

3. **`events_base.o`: Why `xen_irq_lateeoi_locked` is Both Unreachable Post-Free AND Does Not Call Through `xendev`**:
   - In `xen-blkback.ko`, `xen_blkif_disconnect()` (`0x51ec: call kthread_stop`) synchronously stops every ring's `xenblkd` thread **before** checking `ring->inflight > 0` (`0x5211: mov 0x48(%rbp),%eax; test %eax,%eax; jg 51ac`) and returning `-EBUSY`. Because `xenblkd` is the caller of `xen_irq_lateeoi()`, no post-free late-EOI call occurs on target IRQs (`POST_FREE_LATEEOI_ACKS_ON_TARGET_IRQS = 0` in live `Trace 17`).
   - Even statically inside `xen_irq_lateeoi_locked.part.0`, its single indirect call (`0x157a`) loads `evtchn_ops->unmask` from the kernel's global `.rodata`/`.data..ro_after_init` `evtchn_ops` pointer — **never** from `struct xenbus_device`:
     ```text
     156c: 48 8b 05 00 00 00 00    mov    0x0(%rip),%rax    # R_X86_64_PC32 evtchn_ops-0x4
     1573: 8b 7b 64                mov    0x64(%rbx),%edi
     1576: 48 8b 40 48             mov    0x48(%rax),%rax
     157a: e8 00 00 00 00          call   157f              # R_X86_64_PLT32 __x86_indirect_thunk_rax-0x4
     ```

4. **`xenbus_client.c`: `xenbus_unmap_ring_vfree(blkif->be->dev, ring->blk_ring)`**:
   - Dispatches through global `static const struct xenbus_ring_ops ring_ops_pv` / `ring_ops_hvm` (never a function pointer in `dev`), and on normal grant unmap finds `node` in `xenbus_valloc_pages` without dereferencing `dev` at all.

---

## 3. Executable `pc_guard` & ASan/UBSan Verification Suite (`tests/`)

### 3.1 Pre-Fix 1024-Byte Post-Free Poisoning (`pc_guard.h`)

In `tests/test_pc_11315_blkback.c`, `struct xenbus_device` is modeled with compile-time `_Static_assert` checks matching the exact `984`-byte DWARF layout inside a `1024`-byte `kmalloc-1k` slot. Immediately upon `xenbus_dev_release()` (`kfree`), all `1024` bytes `[0..1023]` of the freed `xendev` slot are poisoned before `handle_irq_for_port()` and deferred `xen_blkif_free()` -> `__unbind_from_irq()` run:

1. **Subtest 1 (`pc_poison_with_canary_fn`, 1024 bytes):** Every 8-byte slot in `[0..1023]` (including `otherend_watch` callbacks at `+56/+64`, `dev.release` at `+816`, and `work.func` at `+928`) points to `&pc_canary_observer`.
   - Result: `[pre_fix_poison_canary_fn_1024B] exit=0 sig=0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0`.
   - Byte-for-byte comparison across all `1024` bytes confirms: bytes `[0..959]` have **`0` modifications**, offset `+960` (`event_channels`) changes by **`-2`** (2 queues unbound), offset `+964` (`events`) changes by **`+2`** (2 port upcalls), and bytes `[968..1023]` have **`0` modifications**.
2. **Subtest 2 (`pc_poison_with_sentinel`, 1024 bytes):** Every 8-byte slot in `[0..1023]` is filled with unmapped canonical sentinel `0x00005a5a5a5a5a50ULL`. Any post-free indirect branch or pointer dereference from `xendev` would fault immediately with `SIGSEGV`.
   - Result: `[pre_fix_poison_sentinel_1024B] exit=0 sig=0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0`, with the exact same `-2` at `+960` and `+2` at `+964` and `0` other bytes modified.

### 3.2 Pre-Fix FAIL -> Post-Fix PASS under ASan/UBSan & `-DFIX_APPLIED`

- **Pre-fix ASan/UBSan (`gcc` and `clang`, `-O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined`):**
  - `unbind` mode: `ERROR: AddressSanitizer: heap-use-after-free` (`WRITE of size 4`, `960 bytes inside of 1024-byte region` in `__unbind_from_irq`, `exit = 1`).
  - `irq` mode: `ERROR: AddressSanitizer: heap-use-after-free` (`WRITE of size 4`, `964 bytes inside of 1024-byte region` in `handle_irq_for_port`, `exit = 1`).
- **Post-fix `-DFIX_APPLIED` (matching `11315-linux-xen-blkback-events-uaf.patch`):**
  - Pins `struct device` via `get_device(&dev->dev)` in `xen_irq_info_evtchn_setup()` (balanced across `rebind_evtchn_irq()` and `old_dev` replacement, released in `delayed_free_irq()`) and on `be->dev` in `xen_blkbk_probe()` (released in `xen_blkif_free()` or probe-error `xen_blkbk_remove()`), while preserving `!xenbus_dev_is_online(dev)` on `XenbusStateClosed` and clean `device_unregister(&dev->dev)` teardown on `XenbusStateUnknown`.
  - **Post-fix `pc_guard`:** `PC_CONTROLLED = 0`, `canary_hits = 0`, **`0` post-free counter writes** across all `1024` poisoned bytes after delayed release, `kref` balanced cleanly to `0`.
  - **Post-fix ASan/UBSan/LSan:** `exit = 0`, `0` UAFs, `0` memory or reference leaks across both `gcc` and `clang`.
  - **Standalone `.o` `elf_cfg_check.py`:** `0` dynamic indirect `call *` or `jmp *` across all 9 modeled functions (`__unbind_from_irq`, `handle_irq_for_port`, `delayed_free_irq`, `xen_irq_info_evtchn_setup`, `rebind_evtchn_irq`, `xen_blkif_disconnect`, `xen_blkif_free`, `xen_blkbk_remove`, `frontend_changed`), while positive calibration on `put_device` detects `dev->release` (`1` indirect call).

---

## 4. Reproduction Commands

```bash
# Run full suite (standalone + real dom0 kernel .o/.ko + patch 11315 verification on AWS):
python3 reproducers/pc-control-proofs/lane-01-11315-blkback/tests/run_test.py --aws-verify

# Run portable standalone suite on any Linux host with gcc or clang:
python3 tests/run_test.py --standalone-only
```
