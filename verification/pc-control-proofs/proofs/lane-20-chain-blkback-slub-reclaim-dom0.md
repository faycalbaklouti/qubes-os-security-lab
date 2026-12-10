# Lane 20 Proof — Linux 6.18 Kernel Slab-Reclaim, `refcount_t`, and Data-Only to `PC` Multi-Step Chains (`#11315`, `#11328`, `#11331`)

Across three multi-step Linux 6.18 kernel slab-reclaim and ioctl chains modeled for Qubes OS 4.3.2 (`#11315`, `#11328`, and `#11331`), none achieved cross-boundary Program Counter (`PC` / `RIP`) control under Qubes OS 4.3.2 kernel mitigations (`PC_CONTROLLED = 0`), and all three complete cleanly with zero post-free writes after patching (`exit = 0`, `PC_CONTROLLED = 0`). This lane extends the single-bug proof baseline in `Trace 46` to multi-step reclaim chains recorded in `Trace 47`.

---

## 1. Summary Table

| Chain | Issues | Multi-Step Path Evaluated | Pre-Fix Result (Linux 6.18 Qubes Config) | Post-Fix Result (`-DFIX_APPLIED`) |
|---|---|---|---|---|
| **DWARF Census** | `#11315` | Real `readelf -wi` + `pahole` scan of `kmalloc-1k` (`513..1024` B) structs at `[960..967]` (`0x3c0..0x3c7`) across 12 `.ko` modules + `events_base.o` | `44` structs in `513..1024` B (`6` reach `960..967`); **`0` function pointers** and **`0` `refcount_t` fields** at `960..967` | Unchanged layout; `get_device()` removes post-free access |
| **Chain C2-A (Step 2a)** | `#11315` | Guest -> `dom0` `xenbus_device` (`kmalloc-1k`) UAF -> `W2` `atomic_dec` at `+960` on reclaimed Linux 6.18 `refcount_t` (`1` or `0`) vs. synthetic raw `atomic_t` | Linux 6.18 `refcount_t` saturates to `0xc0000000` without freeing or calling `.release()` (`PC_CONTROLLED = 0`); synthetic raw-`atomic_t` + bypassed 16-bucket contrast hits `canary_hits = 1` | `0` post-free writes; **`PC_CONTROLLED = 0`, `canary_hits = 0`** in both Linux 6.18 and synthetic raw-`atomic_t` models |
| **Chain C2-A (Step 2b)** | `#11315` | `W1` `atomic_inc` at `+964` wrapping `0xffffffff81XXXXXX` to `0x0000000081XXXXXX` in 64-bit Xen PV `dom0` (**CPL 3, no `CR4.SMEP`**) | Deterministic `#PF` in `(i)` `mm == NULL` kthreads and `(ii)` uncompromised `dom0` 64-bit PIE processes (`0` guest `mmap` channel in `dom0`; `PC_CONTROLLED = 0`) | `0` post-free writes; victim pointer stays `0xffffffff81234560` (`PC_CONTROLLED = 0`) |
| **Chain C2-A (Step 2c)** | `#11315` | `W1` `atomic_inc` at `+964` on a hypothetical `uint32_t` capacity/length field -> secondary bounds check | Clamped to allocation cap (`64`) when secondary check is present; data-only `+2`-element read otherwise (`PC_CONTROLLED = 0`) | `0` post-free writes; length stays `64` (`PC_CONTROLLED = 0`) |
| **Chain C2-B** | `#11328` | Guest -> NetVM `xen-netback` multicast race (`kmalloc-64`) -> Step 1 `CONFIG_LIST_HARDENED` -> Step 2 SLUB `CONFIG_SLAB_FREELIST_HARDENED` | Step 1 traps on `ud2` (`SIGILL`) before 2nd `kfree_rcu`; Step 2 `BUG_ON(object == fp)` traps on `ud2` even without `LIST_HARDENED` (`PC_CONTROLLED = 0`) | `fe_mcast_lock` serializes Step 1 (`exit = 0`, `PC_CONTROLLED = 0`) |
| **Chain C2-C** | `#11331` | Intra-VM `/dev/xen/{gntalloc,gntdev,evtchn}` 3-ioctl sequence (`gntalloc_gref` -> `gntdev` -> `evtchn`) | `Class B` local `0660 root:qubes` gate (`0` cross-qube access); local `LIST_HARDENED` traps on `ud2` (`PC_CONTROLLED = 0`) | Per-VMA `grefs[]`, `mremap` rejection, and `BIND_STATIC` / RCU fixes pass (`exit = 0`, `PC_CONTROLLED = 0`) |

---

## 2. Real Compiled DWARF `kmalloc-1k` (`513..1024` B) Census at `[960..967]`

In `#11315`, `struct xenbus_device` (`984` bytes, `kmalloc-1k`) experiences two 4-byte atomic updates if freed while block I/O and interdomain event channels remain active:
- `W2` (`events_base.o:__unbind_from_irq`): `lock decl 0x3c0(%rax)` at byte offset `+960` (`0x3c0..0x3c3`).
- `W1` (`events_base.o:handle_irq_for_port`): `lock incl 0x3c4(%rax)` at byte offset `+964` (`0x3c4..0x3c7`).

`run_test.py` scans DWARF `DW_TAG_structure_type` trees with `readelf -wi` (cross-checked with `pahole --sizes` and `pahole -E`) across all 12 compiled `.ko` modules and `events_base.o` in `/srv/qubes-lab/runs/wave3-linux-kernel/out/ko/`:
- **44 unique structs** in `[513..1024]` bytes appear across the 12 `.ko` modules (`45` including `paravirt_patch_template` at `648` B in `events_base.o`).
- **Positive scanner calibration:** across full `[0..1023]` layouts of those 44 structs, the scanner detects function pointers in **29 structs** and `refcount_t` (`struct refcount_struct`) in **20 structs** below `+960`, plus positive `refcount_t` and function-pointer markers at `+960` in compiled synthetic test structs.
- **Target window `[960..967]` (`0x3c0..0x3c7`):** 38 of the 44 structs have size `<= 960` bytes and stop before `+960`. Only 6 structs exceed `960` bytes, and **0** place a function pointer or `refcount_t` in `[960..967]`:

| Struct (`> 960` B) | Size | Field Overlapping `[960..967]` | Function Pointer? | `refcount_t`? | Allocation Note |
|---|---:|---|---|---|---|
| `cgroup_bpf` | `1024 B` | `storages.prev` (`struct list_head *`, `960..967`) | No | No | Embedded in `struct cgroup` |
| `cpumask` | `1024 B` | `bits[120]` (`unsigned long`, `960..967`) | No | No | CPU bitmask array |
| `netns_ipv4` | `1024 B` | `addr_chk_work.timer.flags` (`u32`, `960..963`) + 4B pad | No | No | Embedded in `struct net` |
| `block_device` | `992 B` | `bd_device.iommu` (`struct dev_iommu *`, `960..967`) | No | No | Dedicated `bdev_cache` slab |
| `request_queue` | `992 B` | `debugfs_mutex.owner.counter` (`s64`, `960..967`) | No | No | Dedicated `request_queue` slab |
| `xenbus_device` | `984 B` | `event_channels` (`960..963`), `events` (`964..967`) | No | No | `#11315` `atomic_t` counters |

---

## 3. Chain C2-A — Guest to `dom0` `#11315` Multi-Step Reclaim Primitives

Because kernel types outside those 12 compiled `.ko` modules are not present in `.ko` DWARF units, `test_chain_blkback_slub_reclaim.c` also models hypothetical reclaimed `kmalloc-1k` victim objects placing `refcount_t`, raw `atomic_t`, function pointers, and `uint32_t` capacity fields directly at `+960` and `+964`.

### 3.1 Step 2a: `W2` (`+960`) vs. Linux 6.18 Saturating `refcount_t` and Raw `atomic_t`
- **Linux 6.18 `refcount_t` (`include/linux/refcount.h:385-403`, `lib/refcount.c:13-35`):** `refcount_sub_and_test(1, r)` returns `true` only when `old == 1`. When `W2` decrements a reclaimed victim's `refcount_t` at `+960` from `1` to `0` (or from `0` to `-1`), the owner's subsequent `refcount_dec_and_test()` observes `old <= 0`, calls `refcount_warn_saturate()`, pins `r->refs` at `REFCOUNT_SATURATED` (`0xc0000000`), and returns `false` without freeing the object or calling `.release()` (`canary_hits = 0`, `PC_CONTROLLED = 0`).
- **Honest raw-`atomic_t` contrast:** In a synthetic model that simultaneously bypasses `CONFIG_RANDOM_KMALLOC_CACHES=y` (`16` per-boot `kmalloc-rnd-XX-1k` buckets) and replaces `refcount_t` with an unhardened multi-holder `atomic_dec_and_test` plus a third-stage callback overwrite, pre-fix `W2` causes premature free and reaches `canary_hits = 1` (`PC_CONTROLLED = 1`). With patch `#11315` (`-DFIX_APPLIED`), `get_device(&dev->dev)` keeps `xendev` pinned across `events_base.c` and `xen-blkback` until RCU teardown finishes, reducing even the synthetic raw-`atomic_t` model to `0` post-free writes (`canary_hits = 0`, `PC_CONTROLLED = 0`).

### 3.2 Step 2b: `W1` (`+964`) Upper-32-Bit Wrap in Xen PV `dom0` Without `CR4.SMEP`
Qubes OS `dom0` runs as a 64-bit Xen PV domain at `CPL 3`. Xen marks `SMEP` HVM-only, so hardware `CR4.SMEP` is **not** active in PV `dom0`. If a hypothetical `kmalloc-1k` object placed an 8-byte kernel `.text` pointer `0xffffffff81234560` across `[960..967]`, one post-free `W1` increment at `+964` wraps the upper 32 bits (`0xffffffff + 1 = 0x00000000`), producing `0x0000000081234560`:
1. **Kernel thread context (`xenwatch`, `xenblkd`, IRQ worker with `current->mm == NULL`):** Lower-half user page tables are unmapped (`PTE.P == 0`). Any instruction fetch at `0x0000000081234560` raises a deterministic `#PF` (`PC_CONTROLLED = 0`).
2. **Uncompromised `dom0` 64-bit PIE user process context:** Standard Fedora 41 64-bit PIE binaries map `.text` near `0x0000555555554000+` and libraries near `0x00007f0000000000+`, leaving `0x0000000081XXXXXX` unmapped (`#PF`), while `EFER.NXE = 1` blocks execution of `rw-p` data pages. Unlike a local unprivileged user inside the same OS, an external guest VM across Xen has no `mmap` syscall channel inside `dom0` processes to stage executable bytes at `0x0000000081XXXXXX`.
3. **Post-fix (`#11315`):** `0` post-free increments occur; the pointer stays `0xffffffff81234560`.

### 3.3 Step 2c: `W1` (`+964`) on a Hypothetical `uint32_t` Length Field
When `W1` increments a hypothetical `uint32_t` length field at `+964` (`64` to `66` across two post-free interrupts), a secondary bounds check against an allocation capacity field (`hard_alloc_cap = 64` at `+956`) clamps copies to `64` (`0` overrun bytes). Even without a secondary check, reading `+2` data words touches no function pointer (`canary_hits = 0`, `PC_CONTROLLED = 0`), and post-fix `#11315` leaves the field at `64` (`delta = 0`).

---

## 4. Chain C2-B — Guest to NetVM `#11328` Multicast Race vs. `LIST_HARDENED` and SLUB

1. **Step 1 (`CONFIG_LIST_HARDENED=y`):** When two concurrent TX queues match the same 40-byte `struct xenvif_mcast_addr` (`kmalloc-64`), queue 0 unlinks `mcast->entry` (`prev = LIST_POISON2`) and queues `kfree_rcu` once. Queue 1 traps immediately on `ud2` (`SIGILL` in static `.text`, `PC_CONTROLLED = 0`) inside `__list_del_entry_valid_or_report()` before reaching the second `kfree_rcu` (matching live `Trace 25`).
2. **Step 2 (`CONFIG_SLAB_FREELIST_HARDENED=y`):** Even when `LIST_HARDENED` is disabled in the model so both queues call `kfree_rcu(mcast, rcu)` (`offset 0x10 < 4096`), `kvfree_call_rcu` never invokes `mcast->rcu.func` (`+24`) as code, and draining the duplicate pointer into SLUB `set_freepointer()` (`mm/slub.c:634`) hits `BUG_ON(object == fp)` (`ud2`, `SIGILL`, `PC_CONTROLLED = 0`).
3. **Post-fix (`#11328a`):** `fe_mcast_lock` serializes multicast list deletion so only one queue unlinks and frees the entry (`exit = 0`, `PC_CONTROLLED = 0`, matching live `Trace 27`).

---

## 5. Chain C2-C — Intra-VM `#11331` `/dev/xen/{gntalloc,gntdev,evtchn}` 3-Ioctl Sequence

- **Trust boundary (`Class B`):** In Qubes OS 4.3.2, `/dev/xen/{gntalloc,gntdev,evtchn}` carry `0660 root:qubes` permissions (`%qubes` already has `NOPASSWD: ALL` inside the VM), and no remote qube can issue arbitrary ioctls against another domain's `/dev/xen/*` nodes (`0` cross-qube `PC` control).
- **3-ioctl mechanics & post-fix verification:** Chaining `gntalloc` interleaved `vma_close` (`gntalloc_gref`, `64` B in `kmalloc-64`, `0` fn ptrs) into `gntdev` (`gntdev_grant_map`, `272` B in `kmalloc-512`; `pages[8]`, `64` B in `kmalloc-64`) and `evtchn` (`user_evtchn`, `40` B in `kmalloc-64`, `0` fn ptrs; `irq_info`, `136` B in `kmalloc-192`) hits `0` indirect calls across all 10 real `.ko` functions (`elf_cfg_check.py`) and traps locally on `LIST_HARDENED` `ud2` pre-fix (`PC_CONTROLLED = 0`). With patches `11331b`, `11331c`, and `11331d` (`-DFIX_APPLIED`), all three ioctls and ASan/UBSan/LSan checks exit `0` (`0` UAFs, `0` OOBs, `0` leaks, `PC_CONTROLLED = 0`).

---

## 6. Verification Scope, Caveats, and Reproduction

**What was tested:** Standalone C models (`test_chain_blkback_slub_reclaim.c`) compiled with `gcc` and `clang` under native `-O2 -g -Wall -Wextra -Werror` and `-fsanitize=address,undefined` (`-fno-sanitize=function` on `clang`), static CFG disassembly (`elf_cfg_check.py`) across 28 standalone functions and 21 real `.ko`/`.o` functions, and real DWARF inspection (`readelf -wi` + `pahole`) across 12 `.ko` modules and `events_base.o`.

**Caveats:** No new live Qubes OS VM panic or kernel spray test was run in this lane. The real DWARF census covers the 12 compiled `.ko` modules and `events_base.o`, not every subsystem in `vmlinux`. In Chain C2-B Step 2, `mm/slub.c:634` `BUG_ON(object == fp)` catches adjacent or same-batch duplicate frees (`object == fp`); non-adjacent `A -> B -> A` frees across separate batches without `CONFIG_LIST_HARDENED=y` or `SLUB_DEBUG` `on_freelist()` would have `object != fp`.

```bash
# 1. Full AWS lab mode (live 12-.ko DWARF census + Linux 6.18 TCB + patches)
PYTHONDONTWRITEBYTECODE=1 python3 -B lane-20-chain-blkback-slub-reclaim-dom0/tests/run_test.py --require-lab

# 2. Clean-clone mode (/srv/qubes-lab masked by empty tmpfs)
STAGED="$(mktemp -d /tmp/pc_lane20_stage.XXXXXX)"
cp -a /srv/qubes-lab/tracker/reproducers/pc-control-proofs/common "$STAGED/"
cp -a reproducers/pc-control-proofs/lane-20-chain-blkback-slub-reclaim-dom0 "$STAGED/"
sudo -n unshare -m bash -c "mount -t tmpfs tmpfs /srv/qubes-lab && su -s /bin/bash ubuntu -c 'PYTHONDONTWRITEBYTECODE=1 python3 -B $STAGED/lane-20-chain-blkback-slub-reclaim-dom0/tests/run_test.py'"
rm -rf "$STAGED"
```
