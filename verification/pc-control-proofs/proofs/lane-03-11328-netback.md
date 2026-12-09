# Lane 03 (`#11328` — `xen-netback` `M4-01`, `M4-03`, `M4-04`): Cross-Boundary `PC` / `RIP` Control Proof

## Plain-English Verdict

**Zero cross-boundary Program Counter (`PC` / `RIP`) control (`PC_CONTROLLED == 0`) was demonstrated or found directly reachable pre-fix or post-fix across any of the three `xen-netback` defects in upstream issue `#11328` (`M4-01`, `M4-03`, `M4-04`).**

In plain English: a compromised networked qube can crash or stall its upstream NetVM (`sys-firewall`, `sys-net`, or `sys-whonix`) before the fixes (`M4-01` was proven live in Qubes OS 4.3.2 Linux `6.18.64-1.qubes` in Trace 25 and fixed live across `2 x 10,000` rounds in Trace 27; `M4-03` and `M4-04` are verified by static disassembly and source-bound harnesses; default bare-metal `dom0` hosts no guest VIFs and is unaffected), **but none of the three code paths ever reads or dispatches a function pointer from corrupted memory, and Qubes OS 4.3.2's hardened kernel list checks deterministically halt execution on a static `ud2` (`0f 0b`) instruction inside read-only kernel `.text` before writing corrupt list pointers.**

| Subtest / Patch | Finding ID | Cross-Boundary Surface | Pre-Fix `pc_guard` Fault / `RIP` | Pre-Fix ASan / UBSan | Post-Fix (`-DFIX_APPLIED`) | `PC_CONTROLLED` (Pre / Post) |
|---|---|---|---|---|---|---|
| `11328a` | `M4-01` | Guest multi-queue `XEN_NETIF_EXTRA_TYPE_MCAST_{ADD,DEL}` -> NetVM Ring-0 `vif->fe_mcast_addr` | Deterministic `ud2` (`SIGILL`, `sig=4`) in `__list_del_entry_valid_or_report`, `pc_in_rx_text=1`, `ind_br_fault=0`, `canary_hits=0` *(matches live Trace 25 `RIP: __list_del_entry_valid_or_report+0x92/0xe0`)* | Deterministic `SIGILL` `ud2` trap (`rc=-4`) before writing `next->prev` / `prev->next`; `canary_hits=0` | `2,000` concurrent 2-thread rounds + 64-entry cap + teardown pass (`exit=0`, `canary_hits=0`; *live `2 x 10,000` rounds pass in Trace 27*) | **`0` / `0`** |
| `11328b` | `M4-03` | Guest XenStore `xdp-headroom` -> NetVM Ring-0 `xenvif_rx` data slot / ring accounting | Data-write `SIGSEGV` (`sig=11`) inside `memmove` `.text`, `pc_in_rx_text=1`, `ind_br_fault=0`, `canary_hits=0` *(live kernel `4096` loops in `vif-guest-rx` kthread; `4097..32767` rejected by Xen `GNTTABOP_copy`)* | `AddressSanitizer: heap-buffer-overflow` (64-byte write past 4096B RX page in `xenvif_rx_data_slot`), `canary_hits=0` | Rejects `headroom > 2048`, snapshots per-SKB headroom, passes `256B` XDP (`exit=0`, `canary_hits=0`) | **`0` / `0`** |
| `11328c` | `M4-04` | Guest multi-queue reconnect (`ctrl_irq == 0`) & Toeplitz hash key/table/tag handling | Deterministic `ud2` (`SIGILL`, `sig=4`) on `BUG_ON(vif->hash.cache.count)` in `xenvif_init_hash`, `pc_in_rx_text=1`, `ind_br_fault=0`, `canary_hits=0` | `UBSan: index 130 out of bounds for uint32_t[128]` + `ASan: heap-buffer-overflow` in `xenvif_set_hash_key`; `canary_hits=0` on Toeplitz XOR/shift loop | Single-page 40B key bounce buffer + tag/mapping bounds + unconditional `xenvif_deinit_hash()` on disconnect (`exit=0`, `0` LSan leaks) | **`0` / `0`** |

---

## 1. Static ELF CFG & Hardened-List Trap Proof

### 1.1 `elf_cfg_check.py` Audit of Pre-Built `xen-netback.ko` Binaries

We ran `reproducers/pc-control-proofs/common/elf_cfg_check.py --assert-zero-indirect-calls` across all three pre-built `xen-netback.ko` binaries available on `aws`:

1. `/srv/qubes-lab/runs/wave3-linux-kernel/out/ko/xen-netback.ko` (`sha256: 8bf140753d175de1aeeb9068e48df0135ae1d10e52e2b4a0e57ef24686e644e9`, wave3 Kbuild verification module) — **24 target functions matched, `0` dynamic indirect calls, `0` dynamic indirect jumps.**
2. `/srv/qubes-lab/runs/live-m401/xen-netback-patched/xen-netback.ko` (`sha256: 837ec9cb6e2e31f9da569762735905fb05d3f52de6c646cb4756198ee62dedb0`, live `6.18.64-1.qubes` module verified in Trace 27) — **26 target functions matched, `0` dynamic indirect calls, `0` dynamic indirect jumps.**
3. `/srv/qubes-lab/runs/virtgpu.9xi0drYu/guest-kernel/build/linux/drivers/net/xen-netback/xen-netback.ko` (`sha256: d3a9072f4f1241440c2d639445cdff5e20c8c5756d781a857cd590400f181f5d`, unpatched baseline `xen-netback.ko`) — **25 target functions matched, `0` dynamic indirect calls, `0` dynamic indirect jumps.**

Across every `#11328` function — `xenvif_tx_build_gops.constprop.0` (which inlines static `xenvif_mcast_add` and `xenvif_mcast_del`), `xenvif_mcast_match`, `xenvif_mcast_addr_list_free`, `read_xenbus_frontend_xdp.isra.0`, `xenvif_update_needed_slots`, `xenvif_rx_queue_tail`, `xenvif_rx_next_skb`, `xenvif_rx_skb` (which inlines `xenvif_rx_data_slot` and `xenvif_rx_next_chunk`), `xenvif_rx_copy_flush`, `xenvif_kthread_guest_rx`, `xenvif_set_hash_mapping`, `xenvif_set_hash_mapping_size`, `xenvif_set_hash_key`, `xenvif_new_hash` (which inlines `xen_netif_toeplitz_hash`), `xenvif_add_hash`, `xenvif_find_hash`, `xenvif_flush_hash.part.0`, `xenvif_init_hash`, `xenvif_deinit_hash`, `xenvif_disconnect_ctrl`, and `xenvif_select_queue` — there are **zero** indirect `call *` / `__x86_indirect_thunk_*` instructions and **zero** indirect `jmp *` instructions.

### 1.2 Zero Read Function-Pointer Fields in `struct xenvif_mcast_addr`

From `drivers/net/xen-netback/common.h:225-229`:

```c
struct xenvif_mcast_addr {
	struct list_head entry; /* +0x00..0x0f: next, prev data pointers */
	struct rcu_head rcu;    /* +0x10..0x1f: RCU reclamation linkage */
	u8 addr[6];             /* +0x20..0x25: 6-byte Ethernet multicast MAC */
};                              /* sizeof == 40 bytes -> kmalloc-64 */
```

Crucially, in Linux 6.18 (`include/linux/rcupdate.h:1087,1119-1127`), `kfree_rcu(mcast, rcu)` expands to `kvfree_call_rcu(&mcast->rcu, (void *)mcast)`. It **never** reads or invokes `mcast->rcu.func` from the struct; instead it passes the compile-time constant field offset `+0x10` (`&mcast->rcu - (void *)mcast`) directly to `kvfree_call_rcu`, which reclaims the slab object via `kvfree()`. Disassembly of `xen-netback.ko` (`xenvif_tx_build_gops.constprop.0` inlined `xenvif_mcast_del` at `0x34b3..0x34ba` and `xenvif_mcast_addr_list_free` at `0x3ba4..0x3bab`) confirms:

```asm
34b3:  49 8d 7f 10          lea    0x10(%r15),%rdi   # rdi = &mcast->rcu (constant +0x10 offset)
34b7:  4c 89 fe             mov    %r15,%rsi         # rsi = mcast
34ba:  e8 00 00 00 00       call   kvfree_call_rcu   # direct call; 0 fn-ptr reads from struct!
```

### 1.3 Qubes 4.3.2 TCB Hardened-List Pre-Write Validation & Deterministic `ud2` Trap

Inspection of `/srv/qubes-lab/tcb/qubes-kernel-base.config` confirms all six relevant hardening options are compiled into Qubes OS 4.3.2 kernels:

```text
CONFIG_LIST_HARDENED=y
CONFIG_DEBUG_LIST=y
CONFIG_BUG_ON_DATA_CORRUPTION=y
CONFIG_PANIC_ON_OOPS=y
CONFIG_SLAB_FREELIST_HARDENED=y
CONFIG_RANDOM_KMALLOC_CACHES=y
```

In `include/linux/list.h:251-270` and `include/linux/rculist.h:176-180`, both `list_del()` and `list_del_rcu()` call `__list_del_entry(entry)` -> `__list_del_entry_valid_or_report(entry)` **before** executing `__list_del(entry->prev, entry->next)`. Disassembly of `xen-netback.ko` (`xenvif_tx_build_gops.constprop.0` at `0x3489..0x34aa` and `xenvif_mcast_addr_list_free` at `0x3b84..0x3b9b`, as well as unpatched `xen-netback.ko` at `0x36d0..0x36ed`) proves this exact instruction ordering:

```asm
3489:  e8 00 00 00 00       call   __list_del_entry_valid_or_report  # (1) Validates BEFORE writes!
348e:  84 c0                test   %al,%al
3490:  74 0e                je     34a0                              # (2) Skips unlink if invalid
3492:  49 8b 17             mov    (%r15),%rdx                       # rdx = entry->next
3495:  49 8b 47 08          mov    0x8(%r15),%rax                    # rax = entry->prev
3499:  48 89 42 08          mov    %rax,0x8(%rdx)                    # next->prev = prev
349d:  48 89 10             mov    %rdx,(%rax)                       # prev->next = next
34a0:  48 b8 22 01 00 00 00 movabs $0xdead000000000122,%rax         # LIST_POISON2
       00 ad de
34aa:  49 89 47 08          mov    %rax,0x8(%r15)                    # entry->prev = LIST_POISON2
```

Inside `lib/list_debug.c:46-70`, `__list_del_entry_valid_or_report()` checks `next == NULL`, `prev == NULL`, `next == LIST_POISON1`, `prev == LIST_POISON2`, `prev->next != entry`, and `next->prev != entry` via `CHECK_DATA_CORRUPTION(...)` (`include/linux/bug.h:87-100`). Because `CONFIG_BUG_ON_DATA_CORRUPTION=y` is enabled, `CHECK_DATA_CORRUPTION` executes `BUG()` — emitting a 2-byte `ud2` (`0f 0b`) trap instruction inside static read-only kernel `.text` **before** returning and **before** `next->prev` or `prev->next` is ever written.

Live Qubes OS 4.3.2 Trace 25 (`/srv/qubes-lab/tracker/traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt`) demonstrates this exact hardware trap byte-for-byte on `6.18.64-1.qubes.fc41.x86_64`:

```text
[   64.745501] list_del corruption, ffff888011cad440->prev is LIST_POISON2 (dead000000000122)
[   64.749453] kernel BUG at lib/list_debug.c:59!
[   64.750642] Oops: invalid opcode: 0000 [#1] SMP NOPTI
[   64.754917] RIP: 0010:__list_del_entry_valid_or_report+0x92/0xe0
[   64.755646] Code: ... 48 c7 c7 08 b2 08 82 e8 4e 72 59 ff <0f> 0b 4c 89 e7 ...
[   64.766320]  xenvif_tx_build_gops.constprop.0+0x58b/0x8f0 [xen_netback]
[   64.980843] Kernel panic - not syncing: Fatal exception in interrupt
```

### 1.4 RX/XDP Headroom (`M4-03`) & Toeplitz Hash (`M4-04`) Disassembly

- **`M4-03` (`11328b`):** `xenvif_rx_skb` (`0x94f0`) and `read_xenbus_frontend_xdp.isra.0` (`0x4ef0` patched / `0x4570` unpatched) perform integer bounds checks (`cmp $0x800,%cx` post-fix vs `cmp $0x7fff,%dx; cmova` pre-fix), `XEN_PAGE_SIZE - offset` arithmetic (`mov $0x1000,%edi; sub %r10,%r8`), and populate `struct gnttab_copy` descriptors for `gnttab_batch_copy` with `0` indirect calls. In a live Xen NetVM, `xdp-headroom == 4096` produces `chunk_len == 0` (stalling the per-VIF RX kthread and `xenwatch_mutex` on teardown), while `4097..32767` is rejected by Xen `GNTTABOP_copy` with `GNTST_bad_copy_arg`.
- **`M4-04` (`11328c`):** `xenvif_new_hash` (`0x8020`) compiles `xen_netif_toeplitz_hash` into a pure register-only bitwise `xor`/`cmovs`/`add`/`shr $0x20` loop (`0x803c..0x809b`) with `0` indirect calls, and `xenvif_init_hash` (`0x8f50`) compiles `BUG_ON(vif->hash.cache.count)` into a static `ud2` (`0f 0b`) trap at `0x8f87`:

```asm
8f59:  8b 87 b0 04 00 00    mov    0x4b0(%rdi),%eax   # vif->hash.cache.count
8f5f:  85 c0                test   %eax,%eax
8f61:  75 24                jne    8f87 <xenvif_init_hash+0x37>
...
8f87:  0f 0b                ud2                       # deterministic static .text trap
```

---

## 2. Executable C + Python Verification Suite (`tests/`)

- **C Harness:** `reproducers/pc-control-proofs/lane-03-11328-netback/tests/test_pc_11328_netback.c` (`#include "../../common/pc_guard.h"`, zero warnings under `-O2 -g -Wall -Wextra -Werror -pthread` and `-fsanitize=address,undefined -pthread`, `28/28` functions verified `dyn_indirect_calls=0, dyn_indirect_jmps=0` by `elf_cfg_check.py`).
- **Runner:** `reproducers/pc-control-proofs/lane-03-11328-netback/tests/run_test.py` (compiles into `/tmp/pc_lane03_*` and cleans up automatically).

### Key Verbatim Results (`results.log`)

```text
[11328a_mcast_list_hardened] exit=132 sig=4 pc=0x5aa04cd694c0 addr=0x5aa04cd694c0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[11328b_xdp_headroom_bounds] exit=139 sig=11 pc=0x7b8d9a5a1668 addr=0x7b8d9a7fc040 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[11328c_toeplitz_hash_bounds] exit=132 sig=4 pc=0x5aa04cd694c4 addr=0x5aa04cd694c4 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
VERDICT[PRE-FIX]: ALL 3 SUBTESTS PROVEN AVAILABILITY-ONLY (pc_in_rx_text=1, canary_hits=0, PC_CONTROLLED=0)

[11328a_mcast_list_hardened] exit=0 sig=0 pc=0x5b6ff7ef0f00 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[11328b_xdp_headroom_bounds] exit=0 sig=0 pc=0x5b6ff7ef0f00 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[11328c_toeplitz_hash_bounds] exit=0 sig=0 pc=0x5b6ff7ef0f00 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
VERDICT[POST-FIX]: ALL 3 SUBTESTS PASSED (exit=0, canary_hits=0, PC_CONTROLLED=0)
```

### Reproduce

```bash
python3 reproducers/pc-control-proofs/lane-03-11328-netback/tests/run_test.py
```
