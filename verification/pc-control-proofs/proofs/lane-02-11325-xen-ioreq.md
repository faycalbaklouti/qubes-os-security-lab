# Lane 02 (`#11325` / `XEN-419-M5-01`) — Cross-Boundary Program Counter (`PC` / `RIP`) Control Proof

## Executive Verdict: **Class D** (Ring -1 Hypervisor `RIP` Control Not Demonstrated (`0` Indirect Branches in `ioreq`; `!SEPARATE_XENHEAP` Reuse Not Tested); Pre-Fix Lab-Assisted Cross-Domain `PC` Control via Stale `P2M[0xfeff0]` Alias; Post-Fix Zero Alias & Zero `PC` Control)

| Field | Verified Result |
|---|---|
| **Upstream Issue / Finding** | `#11325` (`XEN-419-M5-01`) — Ring -1 Xen 4.19 host physical page use-after-free via legacy `ioreq` GFN P2M re-insertion |
| **Advisory** | `/srv/qubes-lab/tracker/advisories/01-in-qubes-threat-model-qsb/00a-CRITICAL-xen-ioreq-p2m-host-page-uaf.md` |
| **Verified Patch** | `/srv/qubes-lab/tracker/patches/verified/xen-qemu/11325-xen-419-ioreq-p2m-uaf.patch` (`SHA-256: 67c0bcee8e405362d16c3964668b579c415362d704eb788d27b7444cfd961b99`) |
| **Live Evidence Traces** | Pre-fix: `Trace 23` (`23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt`); Post-fix booted `xen.gz`: `Trace 33` (`33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt`, `PROBE_MAPPED=0`) |
| **Cross-Boundary Trigger** | Compromised PV device-model stubdomain (`sys-usb-dm` / `sys-net-dm`) executes 5-hypercall lifecycle (`create -> enable(1) -> get_info(0xfeff0) -> decrease_reservation(0xfeff0) -> destroy`) against its paired HVM qube |
| **Ring -1 Xen Hypervisor `RIP`** | **Not demonstrated** — `0` dynamic indirect `call *` or `jmp *` instructions across all `11` ioreq lifecycle functions (`823` instructions in `xen-syms`), and `0` function pointers in `struct ioreq_server` / `struct ioreq_page` *(on x86 `!SEPARATE_XENHEAP`, reuse of the freed page by Xen's own heap was not tested, so hypervisor compromise cannot be excluded pre-fix; post-fix: `PROBE_MAPPED = 0` live in Trace 33, `PC_CONTROLLED = 0` in standalone model)* |
| **PC Control Classification** | **Class D** — **Lab-assisted** cross-domain `PC` control demonstrated pre-fix (`canary_hits = 1`, `PC_CONTROLLED = 1` when the freed MFN is reassigned to a victim domain callback/code page and mutated through the HVM's stale `p2m_ram_rw` mapping at `0xfeff0`); **unassisted** `guest -> stubdomain -> dom0` chain and blind MFN placement/discovery **NOT demonstrated** |
| **Pre-Fix ASan/UBSan Observable** | `stale_p2m_mapped = 1`, `PROBE_MAPPED = 1`; raw unreclaimed write triggers deterministic `AddressSanitizer: use-after-poison` on freed domheap `MFN 0`; lab-assisted victim page reassignment triggers deterministic cross-domain callback redirection (`canary_hits = 1`, `PC_CONTROLLED = 1`, `exit = 1`) |
| **Post-Fix (`-DFIX_APPLIED` / `11325`) Observable** | Across all orderings (`Path A`, `Path B1`, `Path B2-race`, `Path B2-serial`, `Path B3-no-enable`): **`stale_p2m_mapped = 0`**, **`PROBE_MAPPED = 0`**, HVM write to `0xfeff0` rejected with **`-14` (`-EFAULT`)**, `victim_code_page->entry` untouched, **`canary_hits = 0`**, **`PC_CONTROLLED = 0`**, native + ASan/UBSan + LSan **`exit = 0`** under both `gcc` and `clang` |

> **100% Honest Architectural & Scope Statement:**
> 1. **Ring -1 Xen hypervisor `RIP` control was not demonstrated (0 indirect branches in `ioreq`; `!SEPARATE_XENHEAP` heap reuse not tested):** Unlike a hypervisor object UAF with a dangling vtable or function pointer, Xen's `ioreq_server` (`144` bytes) and `ioreq_page` (`32` bytes) contain zero function pointers and are freed synchronously after `destroy_ring_for_helper()` nulls `iorp->va` and `iorp->page`. Every compiled hypervisor function on the `ioreq` lifecycle path in `xen-syms` executes zero dynamic indirect calls and zero dynamic indirect jumps.
> 2. **Why pre-fix is `Class D` (lab-assisted cross-domain `PC` control, not unassisted RCE):** What survives `XEN_DMOP_destroy_ioreq_server` pre-fix is a **stale second-level hardware EPT/P2M entry** (`P2M[0xfeff0] -> freed host MFN`, `p2m_ram_rw`) inside the paired HVM guest while the underlying host physical MFN is back on Xen's global `domheap` free list. When that MFN is reassigned to another domain's executable or callback-dispatch page, writes from the HVM to GPA `0xfeff0000` overwrite the victim domain's memory across the hypervisor isolation boundary (reproducing non-weaponized why `Trace 23` achieved lab-assisted `dom0` userspace execution when `dom0` deliberately allocated an executable victim on the reclaimed MFN). Unassisted `HVM -> stubdomain` compromise (historical `00b` was retracted) and unassisted blind MFN grooming/discovery in `dom0` remain **undemonstrated**.
> 3. **Complete post-fix closure:** `11325-xen-419-ioreq-p2m-uaf.patch` blocks mapping legacy GFNs into an already-enabled server (`-EBUSY`), tracks `iorp->p2m_removed` under the P2M lock while validating `p2m_is_ram(p2mt)`, `mfn_eq()`, and `PGC_allocated`, and refuses P2M re-insertion when `!iorp->p2m_removed` or `!(iorp->page->count_info & PGC_allocated)`.

---

## 1. Static ELF CFG & Disassembly Inspection on `xen-syms`

Inspected `/srv/qubes-lab/runs/wave4-xen-qemu/wt-xen-4.19/xen/xen-syms` via `reproducers/pc-control-proofs/common/elf_cfg_check.py --assert-zero-indirect-calls` and `objdump -d`:

### 1.1 `struct ioreq_server` (`0x90` = 144 bytes) & `struct ioreq_page` (`0x20` = 32 bytes) Geometry

Verified directly from `xen-syms` (`mov $0x90,%edi; call _xzalloc` in `ioreq_server_dm_op` @ `0xffff82d04022a5c0`):

| Offset in `ioreq_server` | Field | Type / Size | Function Pointer? |
|---|---|---|---|
| `+0x00` | `target` | `struct domain *` (`8 B`) | No |
| `+0x08` | `emulator` | `struct domain *` (`8 B`) | No |
| `+0x10` | `lock` | `spinlock_t` (`8 B`) | No |
| `+0x18..+0x30` | `ioreq` (`gfn` `+0x18`, `page` `+0x20`, `va` `+0x28`, `p2m_removed` `+0x30`) | `struct ioreq_page` (`32 B`) | **No (`0` fn ptrs)** |
| `+0x38` | `ioreq_vcpu_list` | `struct list_head` (`16 B`) | No |
| `+0x48..+0x60` | `bufioreq` (`gfn` `+0x48`, `page` `+0x50`, `va` `+0x58`, `p2m_removed` `+0x60`) | `struct ioreq_page` (`32 B`) | **No (`0` fn ptrs)** |
| `+0x68..+0x6c` | `bufioreq_lock`, `bufioreq_evtchn` | `4 B + 4 B` | No |
| `+0x70..+0x80` | `range[0..2]` | `struct rangeset *[3]` (`24 B`) | No |
| `+0x88`, `+0x89` | `enabled`, `bufioreq_handling` | `bool`, `uint8_t` | No |

### 1.2 Zero Dynamic Indirect Branches Across All `ioreq` Lifecycle Functions in `xen-syms`

*(Note on GCC `-O2` inlining in `xen-syms`: `static ioreq_server_get_info` is inlined into `ioreq_server_dm_op` at `0xffff82d04022a850..0xffff82d04022aa72`; `static hvm_add_ioreq_gfn` is inlined twice into `arch_ioreq_server_disable` at `0xffff82d0402bdc40..0xffff82d0402bdd1e`.)*

| Symbol in `xen-syms` | Virtual Address | Instructions | Dynamic Indirect `call *` | Dynamic Indirect `jmp *` | Role in `#11325` Lifecycle |
|---|---|---:|---:|---:|---|
| `ioreq_server_dm_op` *(inlines `ioreq_server_get_info`)* | `0xffff82d04022a550` | `483` | **`0`** | **`0`** | Dispatches `create`, `get_info` (`-EBUSY` guard at `+0x4f8`), `set_state`, `destroy` |
| `ioreq_server_disable` | `0xffff82d0402294f0` | `17` | **`0`** | **`0`** | Acquires `s->lock`, calls `arch_ioreq_server_disable` if `s->enabled` (`+0x88`) |
| `ioreq_server_deinit` | `0xffff82d040229700` | `28` | **`0`** | **`0`** | Calls `arch_ioreq_server_unmap_pages`, `ioreq_server_free_mfn`, `rangeset_destroy` |
| `hvm_unmap_ioreq_gfn` | `0xffff82d0402bd890` | `36` | **`0`** | **`0`** | Calls `destroy_ring_for_helper`, zeroes `page` (`+0x08`) and `p2m_removed` (`+0x18`) |
| `hvm_map_ioreq_gfn` | `0xffff82d0402bd920` | `68` | **`0`** | **`0`** | Allocates legacy GFN `0xfeff0`, calls `prepare_ring_for_helper` |
| `hvm_remove_ioreq_gfn` | `0xffff82d0402bda20` | `68` | **`0`** | **`0`** | Verifies `p2m_is_ram`, `mfn_eq`, `PGC_allocated` (sign bit), calls `p2m_remove_page`, sets `p2m_removed = 1` |
| `hvm_remove_ioreq_gfn.cold` | `0xffff82d04020fda8` | `14` | **`0`** | **`0`** | Cold `printk` + `__domain_crash` failure path |
| `arch_ioreq_server_map_pages` | `0xffff82d0402bdbb0` | `29` | **`0`** | **`0`** | Maps `ioreq` and optional `bufioreq` GFNs |
| `arch_ioreq_server_unmap_pages` | `0xffff82d0402bdc00` | `9` | **`0`** | **`0`** | Unmaps `bufioreq` and `ioreq` GFNs |
| `arch_ioreq_server_enable` | `0xffff82d0402bdc20` | `9` | **`0`** | **`0`** | Calls `hvm_remove_ioreq_gfn(s, false)` and `(s, true)` |
| `arch_ioreq_server_disable` *(inlines `hvm_add_ioreq_gfn`)* | `0xffff82d0402bdc40` | `62` | **`0`** | **`0`** | Checks `p2m_removed` (`+0x30`/`+0x60`) and `PGC_allocated` before `p2m_add_page` |
| **Total** | — | **`823`** | **`0`** | **`0`** | **`0` indirect branches in `ioreq` (`!SEPARATE_XENHEAP` reuse untested)** |

### 1.3 Key Verbatim Disassembly Excerpts (`xen-syms`)

1. **Inlined `ioreq_server_get_info` `-EBUSY` guard inside `ioreq_server_dm_op` (`0xffff82d04022aa48`)**:
   ```text
   ffff82d04022aa48: 41 80 bd 88 00 00 00 00  cmpb   $0x0,0x88(%r13)   # s->enabled
   ffff82d04022aa50: 74 20                    je     ffff82d04022aa72
   ffff82d04022aa52: 49 83 7d 20 00           cmpq   $0x0,0x20(%r13)   # s->ioreq.page
   ffff82d04022aa57: 0f 84 42 03 00 00        je     ffff82d04022ad9f  # -> -EBUSY (-16)
   ```

2. **`hvm_remove_ioreq_gfn` (`0xffff82d0402bda83..0xffff82d0402bdac9`) — MFN identity, `PGC_allocated` sign-bit check (`1ULL << 63`), and `iorp->p2m_removed = true`**:
   ```text
   ffff82d0402bda83: 48 39 ca                 cmp    %rcx,%rdx         # mfn_eq(mfn, page_to_mfn(iorp->page))
   ffff82d0402bda86: 0f 85 82 00 00 00        jne    ffff82d0402bdb0e  # -> __domain_crash
   ffff82d0402bda8c: 48 83 78 08 00           cmpq   $0x0,0x8(%rax)    # iorp->page->count_info & PGC_allocated
   ffff82d0402bda91: 79 7b                    jns    ffff82d0402bdb0e  # -> __domain_crash if bit 63 == 0
   ffff82d0402bda98: e8 43 79 01 00           call   ffff82d0402d53e0 <p2m_remove_page>
   ...
   ffff82d0402bdac1: c6 43 18 01              movb   $0x1,0x18(%rbx)   # iorp->p2m_removed = true
   ```

3. **Inlined `hvm_add_ioreq_gfn` inside `arch_ioreq_server_disable` (`0xffff82d0402bdc55..0xffff82d0402bdca5`)**:
   ```text
   ffff82d0402bdc55: 48 83 7b 18 ff           cmpq   $0xffffffffffffffff,0x18(%rbx) # ioreq.gfn == INVALID_GFN
   ffff82d0402bdc5a: 74 06                    je     ffff82d0402bdc62
   ffff82d0402bdc5c: 80 7b 30 00              cmpb   $0x0,0x30(%rbx)   # ioreq.p2m_removed
   ffff82d0402bdc60: 75 0e                    jne    ffff82d0402bdc70
   ffff82d0402bdc62: 5b                       pop    %rbx
   ...
   ffff82d0402bdc7d: c6 43 30 00              movb   $0x0,0x30(%rbx)   # ioreq.p2m_removed = false
   ffff82d0402bdc81: 48 83 7a 08 00           cmpq   $0x0,0x8(%rdx)    # page->count_info & PGC_allocated
   ffff82d0402bdc86: 79 da                    jns    ffff82d0402bdc62  # skip p2m_add_page if unallocated!
   ...
   ffff82d0402bdca5: e8 76 79 01 00           call   ffff82d0402d5620 <p2m_add_page>
   ```

---

## 2. Deterministic Pre-Fix vs Post-Fix State-Machine & `pc_guard` Proof

Implemented in `tests/test_pc_11325_xen_ioreq.c` and orchestrated by `tests/run_test.py` across both `gcc` and `clang` (`-O2 -g -Wall -Wextra -Werror`, native and `-fsanitize=address,undefined` with `detect_leaks=1`):

| Build / Scenario | Lifecycle Ordering | `PROBE_MAPPED` (`0xfeff0`) | `stale_p2m_mapped` | HVM Write `0xfeff0` `rc` | `canary_hits` | `PC_CONTROLLED` | Exit Code |
|---|---|---:|---:|---:|---:|---:|---:|
| **Pre-Fix: Ring -1 Hypervisor `RIP`** | 5-hypercall trigger in `pc_guard_run_forked` | `1` | `1` | n/a | **`0`** | **`0`** | `0` (sub-check) |
| **Pre-Fix: Path A + Raw Domheap ASan** | `create -> enable(1) -> get_info -> decrease -> destroy` (write before reclaim) | `1` | `1` | ASan trap (`use-after-poison`) | `0` | `0` | **`1`** |
| **Pre-Fix: Path A + Lab-Assisted Victim Page (`Class D`)** | `create -> enable(1) -> get_info -> decrease -> destroy` -> `MFN 0` reassigned to `victim_code_page` | **`1`** | **`1`** | **`0` (mutates `entry`)** | **`1`** | **`1`** | **`1`** |
| **Post-Fix (`-DFIX_APPLIED`): Path A** | `create -> enable(1) -> get_info (-EBUSY) -> decrease -> destroy` | **`0`** | **`0`** | **`-14` (`-EFAULT`)** | **`0`** | **`0`** | **`0`** |
| **Post-Fix (`-DFIX_APPLIED`): Path B1** | `create -> get_info -> decrease -> enable(1) [domain_crash, p2m_removed=0] -> destroy` | **`0`** | **`0`** | **`-14` (`-EFAULT`)** | **`0`** | **`0`** | **`0`** |
| **Post-Fix (`-DFIX_APPLIED`): Path B2 (race)** | `create -> get_info -> enable(1) -> [concurrent clear `PGC_allocated`] -> destroy` | **`0`** | **`0`** | **`-14` (`-EFAULT`)** | **`0`** | **`0`** | **`0`** |
| **Post-Fix (`-DFIX_APPLIED`): Path B2 (serial)** | `create -> get_info -> enable(1) -> decrease (-ENOENT) -> destroy -> decrease` | **`0`** | **`0`** | **`-14` (`-EFAULT`)** | **`0`** | **`0`** | **`0`** |
| **Post-Fix (`-DFIX_APPLIED`): Path B3 (no-enable)** | `create -> get_info -> decrease -> destroy` (`Trace 33` `path_b2`) | **`0`** | **`0`** | **`-14` (`-EFAULT`)** | **`0`** | **`0`** | **`0`** |

---

## 3. Reproduction Command

```bash
python3 reproducers/pc-control-proofs/lane-02-11325-xen-ioreq/tests/run_test.py
```

All 10 compiler/sanitizer configurations (`gcc` + `clang` x `{pre_native, pre_asan_ubsan, pre_asan_raw_domheap_uaf, post_native, post_asan_ubsan}`), static harness object CFG checks, `xen-syms` ELF CFG / `objdump` checks, and `11325-xen-419-ioreq-p2m-uaf.patch` cross-checks pass deterministically with zero residual `/tmp/pc_lane02_*` files.
