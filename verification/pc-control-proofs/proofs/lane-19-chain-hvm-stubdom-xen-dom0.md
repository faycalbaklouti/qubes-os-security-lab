# Multi-Stage Regression Report: HVM to QEMU Stubdomain to Xen 4.19 (`lane-19-chain-hvm-stubdom-xen-dom0`)

This suite tests two multi-stage failure chains crossing from an HVM guest through its PV device-model stubdomain into Xen 4.19 page and interrupt state machines. Applying the QEMU device-model fixes, the Xen `#11325` `ioreq` P2M fix, or the combined patch set (`-DFIX_APPLIED`) independently reduces `pc_canary_observer` hits to `0` and closes all sanitizer faults.

## Scope and Evidence Tier

- **What was tested:** Standalone C11 state-machine models (`tests/test_chain_hvm_stubdom_xen.c` with `common/pc_guard.h`) compiled under `gcc` 13.3.0 and `clang` 18.1.3 across native `-O2` and `-fsanitize=address,undefined` (`-fno-sanitize=function` on `clang`), paired with static ELF control-flow analysis (`common/elf_cfg_check.py`, `readelf`, `nm`, `objdump`) of compiled Xen 4.19 `xen-syms` and QEMU 9.0.2 `qemu-system-i386` binaries.
- **Recorded traces:** Extends the single-component baselines in `Trace 46` (`traces/46-pc-register-control-absence-and-boundary-proofs.txt`, covering `#11325`, `#11326`, `s1-xen-boot`, and `p1-xen-419`) into the multi-stage chain regression run recorded in `Trace 47`.
- **What was not tested:** No live Qubes OS VM exploit chain was executed. Live QEMU PIE/ASLR and Full-RELRO (`GNU_RELRO` + `BIND_NOW`) heap layout inside a running `<qube>-dm` stubdomain was not tested. Unassisted physical MFN discovery or `xenheap` page grooming in a live Xen hypervisor was not tested. Bare-metal VT-d or AMD-Vi PCI passthrough hardware was not tested.

---

## Summary of Verification Results

| Model & Stage | Pre-Fix Observable | Independent Stage Fix | Full Post-Fix (`-DFIX_APPLIED`) |
|---|---|---|---|
| **C1-A Stage 1:** `piix3-ide` BMDMA (`P3-0018`) & `lsi53c895a` unplug (`#11326c` / `P3-0009`) | Uncorrupted `bm->dma_cb` traps on `SIGFPE` (`canary_hits=0`, `PC_CONTROLLED=0`); unit-test dangling callback reaches `pc_canary_observer` (`stage1_stubdom_pc=1`) | `-DFIX_STAGE1_QEMU`: `stage1_stubdom_pc=0`, `canary_hits=0`, `exit=0` | `stage1_stubdom_pc=0`, `canary_hits=0`, `PC_CONTROLLED=0`, `exit=0` |
| **C1-A Stage 2:** `XSM_DM_PRIV` target check & `#11325` `ioreq` GFN `0xfeff0` P2M teardown | `xsm_dm_op` rejects `domid=0` (`-EPERM`); 5-step teardown on paired HVM leaves `stale_p2m_mapped=1` (`PROBE_MAPPED=1`) on freed `MFN 0` | `-DFIX_STAGE2_XEN`: `get_info` returns `-EBUSY` (`-16`), `PROBE_MAPPED=0`, `stale_p2m_mapped=0`, write returns `-EFAULT` (`-14`) | All 5 `#11325` orderings: `PROBE_MAPPED=0`, `stale_p2m_mapped=0`, write returns `-EFAULT` (`-14`) |
| **C1-A Stage 3a:** Shared allocator reuse by separate victim domain callback page | Stale `P2M[0xfeff0]` write mutates reclaimed `MFN 0` (`stage3a_victim_pc=1`, `canary_hits=1`) | `0` `pc_canary_observer` hits under `-DFIX_STAGE1_QEMU` alone or `-DFIX_STAGE2_XEN` alone | `stage3a_victim_pc=0`, `canary_hits=0`, `PC_CONTROLLED=0`, `exit=0` |
| **C1-A Stage 3b:** Shared x86 `!SEPARATE_XENHEAP` `vcpu` timer callback reuse | Stale `P2M[0xfeff0]` write mutates `periodic_timer.function` on reclaimed `MFN 0` (`stage3b_xenheap_vcpu_timer_pc=1`, `canary_hits=1`) | `0` `pc_canary_observer` hits under `-DFIX_STAGE1_QEMU` alone or `-DFIX_STAGE2_XEN` alone | `stage3b_xenheap_vcpu_timer_pc=0`, `canary_hits=0`, `PC_CONTROLLED=0`, `exit=0` |
| **C1-B Stages 1 & 2:** `pt_irq_{create,destroy}_bind` (`s1/0012`) + MSI-X `msi_list` RCU (`p1/0013`) | Native: data-load `SIGSEGV` in `.text` (`canary_hits=0`, `PC_CONTROLLED=0`). ASan: `heap-buffer-overflow` (+43B past 116B `hvm_irq`) & `heap-use-after-free` (`msi_desc+0x10`), `canary_hits=0`, `PC_CONTROLLED=UNKNOWN` | Covered by `s1-xen-boot/0012` (`-EINVAL` bounds) + `p1-xen-419/0013` (`list_del_rcu` / `call_rcu` / `desc->msi_desc` check) | `exit=0`, `0` ASan/UBSan/LSan errors, `canary_hits=0`, `PC_CONTROLLED=0` |

---

## Model C1-A: 3-Stage Device-Model, `ioreq` P2M, and Shared Page Reuse

### Stage 1: QEMU Stubdomain Callback Lifecycles (`piix3-ide` BMDMA and `lsi53c895a`)

In Qubes OS 4.3.2, HVM device emulation runs inside a per-qube unprivileged Linux PV stubdomain (`<qube>-dm`), not in `dom0`. Compiled `qemu-system-i386` builds use Position-Independent Executable (`Type: DYN`, `PIE`) and Full RELRO (`GNU_RELRO` with `BIND_NOW`).

1. **`piix3-ide` BMDMA unstarted `bm->dma_cb` across `SRST` (`hw/ide/pci.c`, `46-MEDIUM` Patch `0018`):**
   - In QEMU 9.0.2 source, `bm->dma_cb` is assigned only from `{NULL, &ide_dma_cb, &ide_atapi_cmd_read_dma_cb}`. Without separate heap corruption, invoking a stale `bm->dma_cb` on a companion `IDE_CD` drive (`heads=0, sectors=0`) triggers a divide-by-zero fault (`SIGFPE` in `c1a_s1_bmdma_static_text`, `pc_in_rx_text=1`, `canary_hits=0`, `PC_CONTROLLED=0`).
   - When `bm->dma_cb` is initialized in a unit test (`c1a_s1_bmdma_dangling_cb_unit`) to a benign `pc_canary_observer()` wrapper to test callback lifetime across `SRST`, pre-fix leaves `bm->dma_cb` live (`canary_hits=1`), whereas `-DFIX_STAGE1_QEMU` (`bmdma_cancel_unstarted`) clears `bm->dma_cb = NULL` on reset (`canary_hits=0`).
2. **`lsi53c895a` reentrant unplug callback lifetime (`hw/scsi/lsi53c895a.c`, `#11326c` / `P3-0009`):**
   - Note: default Qubes Linux HVMs unplug emulated SCSI at boot; this device remains active only on non-unplugging HVM configurations with SCSI attached.
   - Pre-fix `lsi_execute_script` drops the last reference during reentrant `lsi_scsi_unplug` and then calls `lsi_set_irq` on the freed `IRQState`. When the unit-test slab reinitializes that slot to `pc_canary_observer()`, pre-fix records `stage1_stubdom_pc = 1`.
   - Under `-DFIX_STAGE1_QEMU`, `object_ref`/`object_unref` and `!s->realized` checks abort post-unplug IRQ dispatch (`stage1_stubdom_pc = 0`).

### Stage 2: `XSM_DM_PRIV` Confinement and `#11325` `ioreq` GFN `0xfeff0` P2M State Machine

Xen gates `dm_op` through `is_hvm_domain(d)` and `xsm_dm_op(XSM_DM_PRIV, d)` (`xen/arch/x86/hvm/dm.c:358-364`, `xen/include/xsm/dummy.h:93-100, 717-721`). Static ELF inspection of `xen-syms` confirms `0` dynamic indirect calls and `0` dynamic indirect jumps across `dm_op` (`804` instructions) and all `11` `ioreq` lifecycle symbols (`823` instructions).

- **Target confinement:** `xsm_dm_op` rejects direct HVM self-calls (`-EPERM`), rejects `<qube>-dm` calls targeting `domid = 0` (`-EPERM`, `-1`), and rejects non-paired guest domains (`-EPERM`). `<qube>-dm` can issue `dm_op` only against its single paired HVM target.
- **Pre-fix stale P2M retention:** Executing `create -> enable(1) -> get_info(0xfeff0) -> decrease_reservation(0xfeff0) -> destroy` against the paired HVM frees `MFN 0` back to the page allocator while re-inserting `P2M[0xfeff0] -> MFN 0` as `p2m_ram_rw` (`PROBE_MAPPED = 1`, `stale_p2m_mapped = 1`).
- **Stage-2 mitigation (`-DFIX_STAGE2_XEN` / `11325-xen-419-ioreq-p2m-uaf.patch`):** Rejects `get_info` mapping requests on an enabled server with `-EBUSY` (`-16`), records `iorp->p2m_removed` only after validated removal, and requires `iorp->p2m_removed` and `PGC_allocated` before re-inserting into the P2M. Verified across `Path-A`, `Path-B1`, `Path-B2-race`, `Path-B2-serial`, and `Path-B3`: `PROBE_MAPPED = 0`, `stale_p2m_mapped = 0`, and HVM writes to `0xfeff0` fail with `-EFAULT` (`-14`).

### Stage 3a & Stage 3b: Defense-in-Depth Matrix Across Unified Page Pool Reuse

On x86 Xen (`!CONFIG_SEPARATE_XENHEAP`, `xen/common/page_alloc.c:2279-2299`), `alloc_xenheap_pages()` allocates from `alloc_domheap_pages(NULL, ...)` on the same physical page pool and sets `PGC_xen_heap`. Stage 3a reallocates from that shared C pool to a separate victim domain callback page, while Stage 3b reallocates via `alloc_xenheap_page()` to a `vcpu` timer struct (`xen/include/xen/timer.h:17-37`, `xen/include/xen/sched.h:174-194`) holding a benign `void (*function)(void *)`.

| Preprocessor Configuration | Stage 1 Relay Reached | `stale_p2m_mapped` (`0xfeff0`) | Reclaimed Page MFN (`3a` / `3b`) | HVM Write `0xfeff0` `rc` | `stage3a_victim_pc` | `stage3b_xenheap_vcpu_timer_pc` | Total Chain `pc_canary_observer` Hits |
|---|---:|---:|---:|---:|---:|---:|---:|
| **Pre-fix (none)** | `1` | `1` | `0` / `0` | `0` | **`1`** | **`1`** | **`2`** |
| **`-DFIX_STAGE1_QEMU` only** | `0` | `0` | `1` / `1` | `0` *(own `MFN 0`)* | **`0`** | **`0`** | **`0`** |
| **`-DFIX_STAGE2_XEN` only** | `1` | `0` | `0` / `0` | `-14` (`-EFAULT`) | **`0`** | **`0`** | **`0`** |
| **`-DFIX_APPLIED` (combined)** | `0` | `0` | `1` / `1` | `0` *(own `MFN 0`; all 5 Stage-2 paths `-14`)* | **`0`** | **`0`** | **`0`** |

---

## Model C1-B: 2-Stage Passthrough `pt_irq_create_bind` Bounds & `0013` MSI-X RCU Lifecycle

Model C1-B exercises the PCI passthrough device-model boundary (`xsm_bind_pt_irq` under `XSM_DM_PRIV`, rejecting `domid = 0` with `-EPERM`) across `s1-xen-boot/0012` (`Advisory 37-MEDIUM` `S1B-01`) and `p1-xen-419/0013` (`Advisory 45-MEDIUM`).

### Static ELF CFG Analysis on `xen-syms`

| Symbol in `xen-syms` | Virtual Address | Instructions | Dynamic Indirect Calls | Dynamic Indirect Jumps | Notes |
|---|---|---:|---:|---:|---|
| `dpci_softirq` | `0xffff82d040273440` | `184` | `0` | `0` | Direct calls only; `struct hvm_irq_dpci` has `0` function pointers |
| `pt_irq_create_bind` | `0xffff82d040273c50` | `565` | `1` *(post-boot RO `.rodata`)* | `0` | `0xffff82d040274162: call *0xe7050(%rip)` -> `hvm_funcs+0x1d8` (`0xffff82d04035b1b8`); `0` register/heap indirect calls |
| `pt_irq_destroy_bind` | `0xffff82d040273790` | `297` | `1` *(post-boot RO `.rodata`)* | `0` | `0xffff82d040273ae7: call *0xe76cb(%rip)` -> `hvm_funcs+0x1d8` (`0xffff82d04035b1b8`); `0` register/heap indirect calls |
| `msixtbl_addr_to_desc` | `0xffff82d0402c6b30` | `35` | `0` | `0` | Pure `msi_list` traversal and byte/word comparisons |
| `msixtbl_write.part.0.isra.0` | `0xffff82d0402c7160` | `167` | `0` | `0` | Direct calls only |

**Post-boot read-only `.rodata` note for `hvm_funcs`:** In `xen-syms`, `hvm_funcs` (`0xffff82d04035afe0`, slot `+0x1d8` = `pi_update_irte` at `0xffff82d04035b1b8`) lies inside `[__ro_after_init_start, __ro_after_init_end)` (`0xffff82d04035a000 .. 0xffff82d04035f000`) within `[_srodata, _erodata)` (`0xffff82d04035a000 .. 0xffff82d04039948c`). Because the ELF section header carries link-time `WA` flags for `__init` setup, `elf_cfg_check.py` conservatively lists `call *disp(%rip)` into `.rodata` under `dynamic_indirect_calls`. Before scheduling any domain, Xen locks both the virtual `.rodata` range and its direct-map alias read-only (`PAGE_HYPERVISOR_RO`) via `modify_xen_mappings()` in `xen/arch/x86/setup.c:775-778` and `1689-1691`. Post-fix `s1-xen-boot/0012` enforces `device <= 0x1f` and `intx <= 3` bounds checks in both `pt_irq_create_bind` and `pt_irq_destroy_bind`, and `patched/xen-syms` adds the `free_msi_entry` RCU callback (`p1-xen-419/0013`).

### Pre-Fix vs Post-Fix Dynamic Results (`gcc` and `clang`)

| Subtest | Pre-Fix Native (`-O2`) | Pre-Fix `ASan+UBSan` | Post-Fix (`-DFIX_APPLIED`, Native & `ASan+UBSan+LSan`) |
|---|---|---|---|
| `c1b_stage1_pt_irq_bounds` | `SIGSEGV` (`sig=11`, non-canonical `dpci` data load in `dpci_softirq`), `pc_in_rx_text=1`, `ind_br_fault=0`, `canary_hits=0`, `PC_CONTROLLED=0` | `AddressSanitizer: heap-buffer-overflow` (43B past 116B `struct hvm_irq`), `canary_hits=0`, `msg_valid=0`, `pc_unknown=1`, `PC_CONTROLLED=UNKNOWN` | `-EINVAL` rejection on OOB `(device, intx)`; valid `(5, 1)` bind/EOI/unbind passes: `exit=0`, `canary_hits=0`, `PC_CONTROLLED=0` |
| `c1b_stage2_msix_rcu_lifecycle` | `SIGSEGV` (`sig=11`, `LIST_POISON1` data load in `msixtbl_addr_to_desc`), `pc_in_rx_text=1`, `ind_br_fault=0`, `canary_hits=0`, `PC_CONTROLLED=0` | `AddressSanitizer: heap-use-after-free` (`READ of size 8` at `msi_desc+0x10`), `canary_hits=0`, `msg_valid=0`, `pc_unknown=1`, `PC_CONTROLLED=UNKNOWN` | `list_del_rcu` + `call_rcu` + `desc->msi_desc != msi_desc` guard: `exit=0`, `0` leaks, `canary_hits=0`, `PC_CONTROLLED=0` |
| `c1b_chained_2stage_passthrough` | `SIGSEGV` (`sig=11`), `pc_in_rx_text=1`, `ind_br_fault=0`, `canary_hits=0`, `PC_CONTROLLED=0` | `AddressSanitizer: heap-buffer-overflow`, `canary_hits=0`, `msg_valid=0`, `pc_unknown=1`, `PC_CONTROLLED=UNKNOWN` | End-to-end 2-stage passthrough lifecycle clean: `exit=0`, `0` leaks, `canary_hits=0`, `PC_CONTROLLED=0` |

---

## Reproduction Commands

1. **Full lab cross-check mode (`rc = 0`):**
   ```bash
   PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-19-chain-hvm-stubdom-xen-dom0/tests/run_test.py --require-lab
   ```
2. **Mount-isolated standalone clean-clone mode (`rc = 0`):**
   ```bash
   sudo -n unshare -m bash -c 'mount -t tmpfs -o size=4M tmpfs /srv/qubes-lab && runuser -u ubuntu -- env PYTHONDONTWRITEBYTECODE=1 python3 -B /tmp/pc_lane19_clone/reproducers/pc-control-proofs/lane-19-chain-hvm-stubdom-xen-dom0/tests/run_test.py'
   ```
3. **Fail-closed negative gate when `--require-lab` is passed without `/srv/qubes-lab` (`rc = 1`):**
   ```bash
   sudo -n unshare -m bash -c 'mount -t tmpfs -o size=4M tmpfs /srv/qubes-lab && runuser -u ubuntu -- env PYTHONDONTWRITEBYTECODE=1 python3 -B /tmp/pc_lane19_clone/reproducers/pc-control-proofs/lane-19-chain-hvm-stubdom-xen-dom0/tests/run_test.py --require-lab'
   ```
