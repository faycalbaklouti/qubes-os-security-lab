# Lane 04 Cross-Boundary Program Counter (`PC` / `RIP`) Control Proof — Upstream `#11327` (Xen 4.19.6 Ring -1 Hypervisor, `H10-02`, `08-LOW`, & C `xenstored`)

## 1. Plain-English Executive Summary

- **Xen 4.19.6 Ring -1 Hypervisor (`11327-01`..`09`, `H10-02` / Advisory `22-MEDIUM`, and Advisory `08-LOW`): `0` Indirect Branches in Audited Hypervisor Functions; `11327-01` (`XSA-543` / `QSB-126`) Is a Pre-Fix `Class D` Modeled Stale Cross-Domain Writable Grant Mapping (`0` Post-Fix).**
  - Static ELF control-flow-graph (`elf_cfg_check.py`) and `objdump -d -r` audit of compiled Qubes Xen `4.19.6-6` `xen-syms` (`4c07ce2efc...`) confirms **0 dynamic indirect calls** and **0 dynamic indirect jumps** across all 18 core Ring -1 target functions (`22` ELF symbols including `.cold` splits).
  - Six Ring -1 crash defects (`11327-03`, `11327-04`, `11327-05`, `11327-06`, `11327-07`, `11327-08`) are **Class A1** deterministic CPU traps (`ud2` `BUG_ON`/`BUG`, Ring -1 `#NM` on `stmxcsr` when `CR0.TS == 1`, or deterministic `NULL + 0x1e` data fault inside `ioreq_send`) where `RIP` never leaves static `.text` (`pc_in_rx_text == 1`, `ind_br_fault == 0`, `canary_hits == 0`, `PC_CONTROLLED == 0`).
  - **`11327-01` (`replace_grant_p2m_mapping` @ `0xffff82d0402b18f0`, upstream XSA-543 / CVE-2026-142564 / QSB-126 in `qubes-vmm-xen` `4.19.6-7`) is `Class D` pre-fix:** `replace_grant_p2m_mapping` itself has `0` indirect branches in `xen-syms` (hypervisor `RIP` control was not demonstrated, though reuse of a writable page by Xen itself under `!SEPARATE_XENHEAP` was not tested), and pre-fix an HVM/PVH grantee retains a stale hardware-writable `p2m_grant_map_rw` EPT/IOMMU mapping to another domain's page (`classD_grantor_canary = 1` in standalone model [Proof 17e](lane-17-obscure-m6-m12-dma-iommu-xen-emul.md) -> `0` post-fix; not live-tested in this lab; official QSB-126 states other qubes including `dom0` can be attacked). The other three memory/P2M defects (`11327-02` 32-byte numeric `vcpu_time_info` write, `11327-09` `get_paged_frame`, and `h10-02` PV M2P write) are **Class C** (`0` indirect calls, `PC_CONTROLLED = 0`).
- **Dom0 C `xenstored` (`11327-xenstored` / Advisory `26-HIGH-UPSTREAM` + `p1-xen-419/{0010,0017,0018}`): `talloc_destructor_t` Indirect Call Exists & Reaches `PC_CONTROLLED == 1` in Standalone Upstream Xen 4.19 Harness, BLOCKED (`PC_CONTROLLED == 0`) Across Qubes OS 4.3.2 Guest->Dom0 Boundary, and `0` Post-Fix.**
  - Honest ELF disassembly of `/srv/qubes-lab/runs/live-cow-xen-kernel/f41-xenstored/xenstored` (`a37dc3d4a7...`) and inspection of `tools/xenstored/talloc.c` proves that `struct talloc_chunk` **does** store a `talloc_destructor_t destructor` callback pointer at `-0x20(%rbx)` (chunk offset `+0x30`), invoked via `call *%rbp` at `0x40c9a3` in `talloc_free()`.
  - In our standalone upstream Xen 4.19 soft-reset harness (`do_release` -> `do_introduce` -> `domain_conn_reset` -> `handle_input` -> `do_reset_watches`), the dangling `conn->in->buffer` heap UAF write overwrites a newly allocated watch chunk's `talloc_chunk::destructor` and triggers `pc_canary_observer` on `do_reset_watches` (`canary_hits == 1`, `PC_CONTROLLED == 1` pre-fix in standalone upstream `xenstored`).
  - On **Qubes OS 4.3.2**, `XS_INTRODUCE` requires `XS_FLAG_PRIV` (`EACCES` to unprivileged guests/stubdomains) and Qubes `libxl` patches `0612`, `1003`, and `0618` abort HVM `SHUTDOWN_soft_reset` at `rename()` (`ENOENT` on missing `qemu-save.<domid>`) **before** `xs_introduce_domain()` is ever reached — blocking cross-boundary guest->dom0 reachability (`qubes_r43_cross_boundary_PC_CONTROLLED == 0`).
- **Post-Fix Verification (`-DFIX_APPLIED` Across All 11/11 Subtests, GCC 13.3 + Clang 18.1):**
  - Achieves **`exit == 0`**, **`0` ASan/UBSan/LSan errors**, **`canary_hits == 0`**, and **`PC_CONTROLLED == 0`** across **11/11** subtests in both forked `pc_guard` and direct in-process `detect_leaks=1` sanitizer modes.

---

## 2. Ranked Summary Table Across Advisories & Sub-Defects

| Subtest / ID | Advisory & Upstream Status | Compiled Target (`xen-syms` / `xenstored`) | Dyn Indirect Calls | Pre-Fix `PC_CONTROLLED` | Post-Fix (`-DFIX_APPLIED`) | PC-Control Class & Mechanism |
|---|---|---|---:|---:|---|---|
| `01` `11327-01` | `00c` (lab QSB retracted; upstream **XSA-543 / QSB-126** in Xen `4.19.6-7`) | `replace_grant_p2m_mapping` @ `0xffff82d0402b18f0` (72 insns) | `0` | `0` (`ioreq`/grant fn) / **`1` (`Class D` grantor model in Proof 17e)** | `exit=0`, `0` ASan/UBSan, `PC_CONTROLLED=0` | **Class D (modeled cross-domain stale writable grant mapping, Proof 17e `classD_grantor_canary=1`; not live-tested here; QSB-126 notes other qubes including `dom0` can be attacked):** 0 indirect calls in `replace_grant_p2m_mapping` itself; rejected (`GNTST_general_error`) post-fix |
| `02` `11327-02` | `00c` (`XEN-419-W22-01`) | `update_vcpu_system_time` @ `0xffff82d0403236b0` + `update_secondary_system_time` @ `0xffff82d040322d60` | `0` | `0` | `exit=0`, `0` ASan/UBSan, `PC_CONTROLLED=0` | **Class C:** Pure 32-byte numeric timestamp struct write (`vcpu_time_info`) on `v != current`; gated on `v == current` post-fix |
| `03` `11327-03` | `00f` (`W2-1-01`) | `compat_memory_op` @ `0xffff82d040240ee0` (1604 insns, 7 traps) | `0` | `0` | `exit=0`, `0` ASan/UBSan, `PC_CONTROLLED=0` | **Class A1:** Deterministic `ud2` `BUG_ON` trap on stale high 32 bits in per-vCPU compat xlat buffer |
| `04` `11327-04` | `00f` (`W2-1-02`) | `arch_domain_soft_reset` @ `0xffff82d0402fb970` (178 insns) | `0` | `0` | `exit=0`, `0` ASan/UBSan, `PC_CONTROLLED=0` | **Class A1:** Unreferenced `PGC_xen_heap` `shared_info` `put_page()` refcount underflow -> deterministic `BUG()` trap |
| `05` `11327-05` | `00f` (`W22-02`) | `pv_emulate_sw_interrupt` @ `0xffff82d0402eb430` + `x86emul_decode` @ `0xffff82d0402f1b60` | `0` (`pv_emulate_sw_interrupt`) | `0` | `exit=0`, `0` ASan/UBSan, `PC_CONTROLLED=0` | **Class A1:** `addr_size == 0` 32-bit RIP fetch truncation -> deterministic `decode.c:1125` `ud2` `BUG()` trap |
| `06` `11327-06` | `00f` (`W22-04`) | `x86_emulate` (`vcvtps2ph` `stmxcsr` @ `0xffff82d04033da63`) | n/a (trap before stub) | `0` | `exit=0`, `0` ASan/UBSan, `PC_CONTROLLED=0` | **Class A1:** Missing `get_fpu()` raises deterministic Ring -1 `#NM` hardware trap on `stmxcsr` when `CR0.TS == 1` |
| `07` `11327-07` | `00f` (`M5-03` / `W22-03`) | `ioreq_send` @ `0xffff82d040229dd0` (250 insns) + `ioreq_server_dm_op` @ `0xffff82d04022a550` | `0` | `0` | `exit=0`, `0` ASan/UBSan, `PC_CONTROLLED=0` | **Class A1:** Deterministic `NULL + 0x1e` data fault (`SIGSEGV` at `addr=0x1e`, `pc_in_rx_text=1`, `ind_br_fault=0`) when `s->ioreq.va == NULL` |
| `08` `11327-08` | `00f` (`W2-1-03`) | `p2m_pod_zero_check_superpage` @ `0xffff82d0402de070` + `ept_set_entry` @ `0xffff82d0402dc630` | `0` (`ept_set_entry`) | `0` | `exit=0`, `0` ASan/UBSan, `PC_CONTROLLED=0` | **Class A1:** Deterministic `ud2` `BUG_ON(level > 1 && nt == p2m_ioreq_server)` trap in `p2m_entry_modify()` |
| `09` `11327-09` | `00f` (`W2-1-04`) | `get_paged_frame` @ `0xffff82d04021f300` (50 insns) | `0` | `0` | `exit=0`, `0` ASan/UBSan, `PC_CONTROLLED=0` | **Class C + A1:** 0 indirect calls; self-GFN writable grant acquisition on `p2m_ram_ro`/`p2m_ioreq_server` + `-EPERM` `ASSERT_UNREACHABLE` |
| `10` `h10-02` | `22-MEDIUM` (`H10-02`) | `guest_physmap_add_page` @ `0xffff82d0402e4c40` (84 insns) + `gnttab_transfer` @ `0xffff82d040221e80` | `0` | `0` | `exit=0`, `0` ASan/UBSan, `PC_CONTROLLED=0` | **Class C:** 0 indirect calls; PV-only 64-bit integer write to `machine_to_phys_mapping[mfn]` (PVH immune) |
| `11` `11327-xenstored` | `26-HIGH-UPSTREAM` (`+0010,0017,0018`) | `do_release` @ `0x409640`, `do_introduce` @ `0x4093a0`, `do_reset_watches` @ `0x4098d0`, `talloc_free` @ `0x40c920` | `1` (`talloc_free` @ `0x40c9a3`) | `1` (upstream standalone) / **`0` (Qubes R4.3 boundary)** | `exit=0`, `0` ASan/UBSan/LSan, `PC_CONTROLLED=0` | **`talloc_destructor_t` (`call *%rbp`):** Reachable in standalone upstream Xen 4.19 soft-reset (`canary_hits=1`), blocked on Qubes R4.3 by `XS_FLAG_PRIV` + `libxl` `0612/1003/0618`, `0` post-fix |
| — `08-LOW` | `08-LOW` (`qubes-vmm-xen-r4.3.patch`) | `subpage_mmio_write_accept` @ `0xffff82d040311cf0` (20 insns) + toolstack helpers | `0` | `0` | `PC_CONTROLLED=0` | **Class A1 / A2:** Off-by-default `console=xhci` MMIO offset, dom0-only unused GVT-g hypercall, dead sync QMP reader, `xl console -e` ESC filter, `array_index_nospec` |

---

## 3. Static ELF Disassembly & Struct-Field Audit (`xen-syms` & `xenstored`)

### 3.1 `11327-02`: `struct vcpu_time_info` & `update_vcpu_system_time` (`xen-syms`)

In `xen/include/public/xen.h:647-676`, `struct vcpu_time_info` is a fixed 32-byte numeric timestamp structure containing **zero pointers**:

| Offset | Size | Field | Type & Role |
|---:|---:|---|---|
| `+0x00` | `4` | `version` | `uint32_t` seqlock counter (`version_update_begin` / `version_update_end`) |
| `+0x04` | `4` | `pad0` | `uint32_t` explicit padding |
| `+0x08` | `8` | `tsc_timestamp` | `uint64_t` hypervisor TSC value |
| `+0x10` | `8` | `system_time` | `uint64_t` nanoseconds since boot |
| `+0x18` | `4` | `tsc_to_system_mul` | `uint32_t` frequency scaling multiplier |
| `+0x1c` | `1` | `tsc_shift` | `int8_t` frequency shift |
| `+0x1d` | `1` | `flags` | `uint8_t` (`XEN_PVCLOCK_TSC_STABLE_BIT`) |
| `+0x1e` | `2` | `pad1[2]` | `uint8_t[2]` alignment padding |

`elf_cfg_check.py` against `/srv/qubes-lab/runs/wave4-xen-qemu/wt-xen-4.19/xen/xen-syms` confirms **0 dynamic indirect calls** and **0 dynamic indirect jumps** across the entire call chain:
- `update_vcpu_system_time @ 0xffff82d0403236b0`: `3` insns, `dyn_indirect_calls=0`
- `force_update_vcpu_system_time @ 0xffff82d040323b10`: `3` insns, `dyn_indirect_calls=0`
- `__update_vcpu_system_time @ 0xffff82d040323580`: `81` insns, `dyn_indirect_calls=0`
- `update_secondary_system_time @ 0xffff82d040322d60`: `145` insns, `dyn_indirect_calls=0`

Exact `objdump -d` of the inlined `write_time_guest_area(map, u)` block in `update_secondary_system_time` (`0xffff82d040322e68..0xffff82d040322e91`):
```asm
ffff82d040322e68:  8b 16             mov    (%rsi),%edx
ffff82d040322e6a:  89 10             mov    %edx,(%rax)        ; map->version = u->version
ffff82d040322e6c:  48 8b 16          mov    (%rsi),%rdx
ffff82d040322e6f:  48 89 10          mov    %rdx,(%rax)        ; qword 0 (+0x00)
ffff82d040322e72:  48 8b 56 08       mov    0x8(%rsi),%rdx
ffff82d040322e76:  48 89 50 08       mov    %rdx,0x8(%rax)     ; qword 1 (+0x08: tsc_timestamp)
ffff82d040322e7a:  48 8b 56 10       mov    0x10(%rsi),%rdx
ffff82d040322e7e:  48 89 50 10       mov    %rdx,0x10(%rax)    ; qword 2 (+0x10: system_time)
ffff82d040322e82:  48 8b 56 18       mov    0x18(%rsi),%rdx
ffff82d040322e86:  48 89 50 18       mov    %rdx,0x18(%rax)    ; qword 3 (+0x18: mul/shift/flags)
ffff82d040322e8a:  8b 16             mov    (%rsi),%edx
ffff82d040322e8c:  83 c2 01          add    $0x1,%edx
ffff82d040322e8f:  89 10             mov    %edx,(%rax)        ; map->version = u->version + 1
```
Nothing is ever loaded from `(%rax)` into `RIP` or any pointer register.

### 3.2 `11327-06`, `11327-07`, `11327-08` (& `11327-03/04/05`): Deterministic Class A1 Traps & NULL-Data Faults

1. **`11327-06` (`vcvtps2ph` `#NM` exception):** In `xen/arch/x86/x86_emulate/x86_emulate.c:7407-7468`, pre-fix VEX/EVEX `vcvtps2ph` omitted `get_fpu()` before executing `stmxcsr -0x220(%rbp)` (`0xffff82d04033da63`). When hardware `CR0.TS == 1`, `stmxcsr` raises `#NM` (vector 7) synchronously in Ring -1 before the instruction stub executes — a pure hardware exception trap (`Class A1`, `PC_CONTROLLED == 0`). Post-fix `xen-syms` invokes `x86emul_get_fpu` prior to stub setup.
2. **`11327-07` (`ioreq` `s->ioreq.va == NULL` data fault):** `ioreq_send` (`0xffff82d040229dd0`, `250` insns, `dyn_indirect_calls=0`) and `ioreq_server_dm_op` (`0xffff82d04022a550`, `483` insns, `dyn_indirect_calls=0`) contain **0 indirect calls**. In `ioreq_send`:
   ```asm
   ffff82d040229e0a:  48 83 7f 28 00    cmpq   $0x0,0x28(%rdi)   ; post-fix !s->ioreq.va guard
   ...
   ffff82d040229e54:  49 63 45 00       movslq 0x0(%r13),%rax    ; curr->vcpu_id
   ffff82d040229e5d:  48 c1 e0 05       shl    $0x5,%rax         ; vcpu_id * 32
   ffff82d040229e61:  48 03 43 28       add    0x28(%rbx),%rax   ; + s->ioreq.va (0x0 pre-fix)
   ffff82d040229e68:  f6 40 1e 0f       testb  $0xf,0x1e(%rax)   ; faults reading 0x1e!
   ```
   Pre-fix faults deterministically on a data read at virtual address `0x1e + vcpu_id * 32` (`addr=0x1e` on `vcpu0`, `pc_in_rx_text=1`, `ind_br_fault=0`, `PC_CONTROLLED=0`).
3. **`11327-08` (`p2m-pod` `BUG_ON` trap):** `ept_set_entry` (`0xffff82d0402dc630`, `dyn_indirect_calls=0`, `traps=1`) and `p2m_pt_set_entry.cold` (`0xffff82d040210ff3`, `dyn_indirect_calls=0`, `traps=3`) inline `p2m_entry_modify()` (`asm/p2m.h:1032`), whose `BUG_ON(level > 1 && (nt == p2m_ioreq_server || nt == p2m_map_foreign))` compiles to a deterministic `ud2` instruction inside `.text` (`Class A1`, `PC_CONTROLLED == 0`). (The single indirect call in `p2m_pod_zero_check_superpage` @ `0xffff82d0402de128` is `p2m->get_entry`, a fixed hypervisor P2M backend ops pointer `ept_get_entry`/`p2m_pt_get_entry`, never guest data.)
4. **`11327-03`, `11327-04`, `11327-05`:** Likewise terminate at deterministic `ud2` `BUG_ON`/`BUG` instructions in `compat_memory_op` (`0xffff82d040240ee0`, `0` indirect calls, `7` `ud2` traps), `mark_page_free()` on `PGC_xen_heap` refcount underflow from `arch_domain_soft_reset` (`0xffff82d0402fb970`, `0` indirect calls), and `x86emul_decode` (`decode.c:1125` `ud2` trap on `def_ad_bytes == 0` from `pv_emulate_sw_interrupt` @ `0xffff82d0402eb430`, `0` indirect calls).

### 3.3 C `xenstored` (`f41-xenstored/xenstored`): `talloc_destructor_t` Audit & Qubes R4.3 Boundary Gate

Inspection of `tools/xenstored/talloc.c:103-112` and `objdump -d` of `/srv/qubes-lab/runs/live-cow-xen-kernel/f41-xenstored/xenstored` (`talloc_free @ 0x40c920`) reveals:

```c
struct talloc_chunk {
    struct talloc_chunk *next, *prev;       /* +0x00, +0x08 (-0x50, -0x48 from ptr) */
    struct talloc_chunk *parent, *child;    /* +0x10, +0x18 (-0x40, -0x38 from ptr) */
    struct talloc_reference_handle *refs;   /* +0x20        (-0x30 from ptr) */
    unsigned int null_refs;                 /* +0x28        (-0x28 from ptr) */
    /* 4-byte alignment padding */
    talloc_destructor_t destructor;         /* +0x30        (-0x20 from ptr) <-- CALLBACK PTR */
    const char *name;                       /* +0x38        (-0x18 from ptr) */
    size_t size;                            /* +0x40        (-0x10 from ptr) */
    unsigned flags;                         /* +0x48        (-0x08 from ptr, TALLOC_MAGIC 0xe814ec70) */
}; /* TC_HDR_SIZE = 0x50 (80 bytes) */
```

Disassembly of `talloc_free` in `f41-xenstored/xenstored`:
```asm
  40c945:  8b 43 f8                 mov    -0x8(%rbx),%eax          ; tc->flags
  40c94d:  81 fa 70 ec 14 e8        cmp    $0xe814ec70,%edx         ; TALLOC_MAGIC check
  40c953:  0f 85 2a 4d ff ff        jne    401683 <talloc_free.cold>; TALLOC_ABORT -> abort()
  40c959:  a8 01                    test   $0x1,%al                 ; TALLOC_FLAG_FREE check
  40c95b:  0f 85 22 4d ff ff        jne    401683 <talloc_free.cold>; TALLOC_ABORT -> abort()
  ...
  40c981:  48 8b 6b e0              mov    -0x20(%rbx),%rbp         ; load tc->destructor
  40c985:  48 85 ed                 test   %rbp,%rbp
  40c988:  0f 84 78 01 00 00        je     40cb06 <talloc_free+0x1e6>
  ...
  40c9a0:  48 89 df                 mov    %rbx,%rdi
  40c9a3:  ff d5                    call   *%rbp                    ; INDIRECT CALL!
```

While `do_reset_watches` (`0x4098d0`), `conn_delete_all_watches` (`0x40f880`), `domain_deinit` (`0x409b10`), `destroy_domain` (`0x408630`), `do_release` (`0x409640`), `do_introduce` (`0x4093a0`), `destroy_conn` (`0x4035f0`), and `perm_for_conn` (`0x404730`) all have **0 dynamic indirect calls**, `conn_delete_all_watches()` frees each watch via `talloc_free(watch)`, reaching `0x40c9a3: call *%rbp` (`tc->destructor`).

- **Standalone Upstream Xen 4.19 Soft-Reset Harness (`PC_CONTROLLED == 1` Pre-Fix):** When an HVM guest paired via `XS_SET_TARGET` buffers a `2048`-byte message (`in->buffer` = `2128`-byte malloc chunk > glibc `1032`-byte tcache limit) and triggers `do_release(G)` (`M1-XENSTORED-02`) followed by `do_introduce(G)` -> `domain_conn_reset(G)` (`M1-XENSTORED-01`), `in->buffer` enters the glibc unsorted bin while `conn->in` remains non-NULL. Registering a watch splits `watch` out of the freed `2128`-byte buffer so `watch`'s `struct talloc_chunk` header sits inside `conn->in->buffer`; the next ring read in `handle_input()` overwrites `watch`'s `tc->destructor`, and `do_reset_watches()` -> `talloc_free(watch)` invokes `pc_canary_observer` (`canary_hits == 1`, `PC_CONTROLLED == 1`).
- **Why Qubes OS 4.3.2 Cross-Boundary Reachability Is Blocked (`PC_CONTROLLED == 0` on R4.3):**
  1. `XS_INTRODUCE` (`core.c:2033`) and `XS_RELEASE` (`core.c:2035`) enforce `XS_FLAG_PRIV` (`EACCES` to any unprivileged guest or stubdomain).
  2. Default Qubes AppVMs/NetVMs run as `PVH`, which `libxl_create.c:2421` rejects from soft-reset immediately (`ERROR_INVAL`).
  3. For HVM qubes (`sys-net`, `sys-usb`), Qubes `libxl` patches `0612-libxl-Properly-suspend-stubdomains.patch` (`linux-stubdom=1`), `1003-libxl-do-not-start-qemu-in-dom0-if-possible.patch`, and `0618-libxl-do-not-start-qemu-in-dom0-just-for-extra-conso.patch` (`linux-stubdom=0`) prevent `qemu-save.<domid>` from being created, causing `domain_soft_reset_cb()` to fail at `rename()` (`ENOENT`) **before** `xs_introduce_domain()` (`M1-XENSTORED-01`) is ever called. Only `do_release(G)` (`M1-XENSTORED-02`) runs, and `perm_for_conn` (`0` indirect calls) only reads 4-byte `target->id` while `destroy_conn` hits `TALLOC_ABORT` (`abort()`, `PC_CONTROLLED == 0`).
- **Post-Fix (`11327-xen-419-xenstored-domain-uaf.patch` + `p1-xen-419/{0010,0017,0018}`):** `disconnect_domain()` + `ignore_connection()` (`conn->in = NULL`, `ref_list`, `delayed`, `lu_abort_for_conn` cleanup), `domain_conn_reset()` (`conn->in = NULL`), `conn_free_target()` (`null_refs` steal-back to `talloc_autofree_context()`), and cyclic `XS_SET_TARGET` rejection eliminate all UAFs (`exit == 0`, `0` ASan/UBSan/LSan errors, `canary_hits == 0`, `PC_CONTROLLED == 0`).

---

## 4. Reproducible Verification Commands & Verbatim Output Summary

Run the standalone verification suite on `aws`:

```bash
python3 reproducers/pc-control-proofs/lane-04-11327-xen-ring-minus1/tests/run_test.py
```

Excerpt from `results.log` (`gcc` & `clang` matrices + `elf_cfg_check.py`):

```text
=== Lane 04 PC-Control Suite: PRE-FIX (UNPATCHED) [ASan=0, direct=0] ===
[01:11327-01] exit=0 sig=0 pc=0x62678b71ce90 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[02:11327-02] exit=0 sig=0 pc=0x62678b71ce90 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[03:11327-03] exit=132 sig=4 pc=0x62678b71c3ad addr=0x62678b71c3ad pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[04:11327-04] exit=132 sig=4 pc=0x62678b71c3ab addr=0x62678b71c3ab pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[05:11327-05] exit=132 sig=4 pc=0x62678b71c3af addr=0x62678b71c3af pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[06:11327-06] exit=132 sig=4 pc=0x62678b71c3b5 addr=0x62678b71c3b5 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[07:11327-07] exit=139 sig=11 pc=0x62678b71d2e0 addr=0x1e pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[08:11327-08] exit=132 sig=4 pc=0x62678b71c3b1 addr=0x62678b71c3b1 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[09:11327-09] exit=132 sig=4 pc=0x62678b71c3b3 addr=0x62678b71c3b3 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[10:h10-02] exit=0 sig=0 pc=0x62678b71ce90 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[11:11327-xenstored] exit=0 sig=0 pc=0x62678b71ce90 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=1 PC_CONTROLLED=1
  -> PRE-FIX REPRODUCED=1 | upstream_standalone_PC_CONTROLLED=1 (canary_hits=1) | qubes_r43_cross_boundary_PC_CONTROLLED=0 (libxl_0612_1003_0618_gate=1)
=== SUMMARY PRE-FIX: 11/11 defects reproduced ===

=== Lane 04 PC-Control Suite: POST-FIX (-DFIX_APPLIED) [ASan=1, direct=1] ===
[01:11327-01] DIRECT exit=0 canary_hits=0 PC_CONTROLLED=0 post_verified=1
...
[11:11327-xenstored] DIRECT exit=0 canary_hits=0 PC_CONTROLLED=0 post_verified=1
=== SUMMARY POST-FIX: 11/11 subtests clean, post_failures=0 ===
```
