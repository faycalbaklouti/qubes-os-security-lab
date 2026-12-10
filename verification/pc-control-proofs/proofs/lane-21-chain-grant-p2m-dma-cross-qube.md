# Lane 21 Multi-Step Grant-Table & P2M Page-Reuse Program Counter (`PC` / `RIP`) Chain Proof (`lane-21-chain-grant-p2m-dma-cross-qube`)

Single-step checks of Xen grant-table hypercalls and Windows PV grant-revocation routines observe zero dynamic indirect branches inside those functions themselves (`PC_CONTROLLED = 0` in one step). Modeling full multi-step cross-qube page-reuse lifecycles shows two pre-fix cross-domain `PC` hijack chains (`Class D`, closed post-fix) — Xen `XSA-543` / `QSB-126` (`#11327-01`) and a newly surfaced two-step Windows `xenbus` `Attempt == 101` (`PV-F2`) page-reuse chain — while combining `#11327-09`, `#11327-02`, and `H10-02` (`22-MEDIUM`) remains `PC_CONTROLLED = 0` pre-fix and post-fix.

- **Evidence tier:** Standalone C multi-step state-machine models compiled with `gcc 13.3.0` and `clang 18.1.3` (`-O2 -g -Wall -Wextra -Werror`, native and `-fsanitize=address,undefined` with `-fno-sanitize=function` on Clang) under `common/pc_guard.h`, paired with static ELF control-flow and disassembly checks (`common/elf_cfg_check.py`, `objdump -d`) on compiled `xen-syms` (`4c07ce2efc...`) and verified patch/source baselines. No new live Qubes hypervisor exploit or live Windows HVM test was executed.
- **Recorded traces:** Baseline single-step and `M6`/`M12` suite in `Trace 46` (`traces/46-pc-register-control-absence-and-boundary-proofs.txt`); multi-step cross-qube chain suite in `Trace 47` (`traces/47-multi-step-cross-boundary-pc-chain-proofs.txt`).

---

## 1. Multi-Step Chain Summary

| Chain ID | Multi-Step Cross-Boundary Sequence | 1-Step Boundary Indirect Branches | Pre-Fix Multi-Step Result (`pc_guard.h` & ASan) | Post-Fix (`-DFIX_APPLIED`) Result | Classification |
|---|---|---|---|---|---|
| **`Chain C3-A`** (`#11327-01` / `XSA-543` / `CVE-2026-142564` / `QSB-126`) | Stage 1: Grantor exports page RW; HVM/PVH attacker maps RW (`GFN 0x100`) + RO (`GFN 0x101`). Stage 2: Attacker unmaps RW handle at RO `GFN 0x101`, dropping `PGT_writable_page` to `0` while keeping `p2m_grant_map_rw` live at `GFN 0x100`. Stage 3: Grantor reallocates `MFN 0x7001` to a callback/vtable struct; attacker overwrites callback across VM boundary. | `0` in `create_grant_p2m_mapping` & `replace_grant_p2m_mapping` (`step1_2_ring_minus1_pc = 0`) | `mismatch_rc = 0`, `stale_ept_rw = 1`, `canary_hits = 1`, **`chain_xsa543_grantor_pc = 1` (`PC_CONTROLLED = 1`)**; ASan catches `use-after-poison` | `mismatch_rc = -1` (`GNTST_general_error`), `stale_ept_rw = 0`, `canary_hits = 0`, **`chain_xsa543_grantor_pc = 0` (`PC_CONTROLLED = 0`)**, `0` ASan/UBSan errors | **`Class D`** pre-fix (modeled; backed by official `QSB-126`) -> **Closed post-fix** |
| **`Chain C3-B`** (`40-MEDIUM-OPTIN` `PV-F2` + `PV-F6`, newly surfaced 2-step chain) | Stage 1: Untrusted Linux `qvm-block` / NetVM backend pins `GTF_writing` across 100 spins; pre-fix `Attempt == 101` falsely returns `STATUS_SUCCESS`, so Windows frees `PFN 0x3100` to its pool while backend keeps R/W grant access. Stage 2: Windows reallocates `PFN 0x3100` to a driver callback object; backend overwrites callback across VM boundary. | `0` in `GnttabRevokeForeignAccess` (`step1_gnttab_pc = 0`) | `pinned_status = 0x00000000`, `attempts = 101`, `cb_pfn = 0x3100`, `handle0_leaked = 1`, `canary_hits = 1`, **`chain_pvf2_windows_pc = 1` (`PC_CONTROLLED = 1`)**; ASan catches `heap-use-after-free` | `pinned_status = 0xC0000001` (`STATUS_UNSUCCESSFUL`), `attempts = 100`, `quarantined = 1`, `cb_pfn = 0x3101`, `spin100_status = 0x00000000`, `handle0_leaked = 0`, **`chain_pvf2_windows_pc = 0` (`PC_CONTROLLED = 0`)**, `0` ASan/UBSan errors | **`Class D`** pre-fix (newly surfaced 2-step cross-VM chain; opt-in QWT) -> **Closed post-fix** (with `xenvbd` quarantine) |
| **`Chain C3-C`** (`#11327-09` + `#11327-02` + `22-MEDIUM` `H10-02`) | Step 1: `#11327-09` self-GFN writable `get_paged_frame` on `p2m_ram_ro` / `p2m_ioreq_server` / `p2m_mmio_direct`. Step 2: `GNTTABOP_transfer` (`-ENOSYS` on PVH) + `H10-02` PV `guest_physmap_add_page` `M2P` race. Step 3: `#11327-02` cross-vCPU 32-byte `vcpu_time_info` write. | `0` across all `13` audited `xen-syms` functions (`4,457` insns) | `mmio_trap_sig = 4` (`SIGILL` `ud2`, `pc_in_rx_text = 1`), `pvh_transfer_rc = -38`, `canary_hits = 0`, **`chain_c3c_combined_pc = 0` (`PC_CONTROLLED = 0`)**; ASan catches `vcpu_time` `heap-use-after-free` | `ro_write_rc = -9`, `ioreq_write_rc = -9`, `mmio_eperm_rc = -9`, `pvh_transfer_rc = -38`, `physmap_stale_rc = -22`, `dom0_m2p = 0x5`, `remote_vcpu_time_ver = 0`, **`chain_c3c_combined_pc = 0` (`PC_CONTROLLED = 0`)**, `0` ASan/UBSan errors | **`Class A1` / `Class C`** (`PC_CONTROLLED = 0` pre-fix and post-fix on tested paths) |

---

## 2. Chain-by-Chain Mechanics & Verification Scope

### 2.1 Chain C3-A: Three-Step `#11327-01` (`XSA-543` / `QSB-126`) Grantor Page-Reuse Chain

1. **Why 1-step Ring -1 analysis sees `PC_CONTROLLED = 0`:**
   - Static ELF analysis of compiled `xen-syms` confirms `0` dynamic indirect calls and `0` dynamic indirect jumps in `create_grant_p2m_mapping` (`0xffff82d0402b1890`, 26 insns), `replace_grant_p2m_mapping` (`0xffff82d0402b18f0`, 72 insns), `map_grant_ref` (`0xffff82d040222a80`, 990 insns), and `unmap_common.constprop.0` (`0xffff82d0402202c0`, 380 insns).
   - Running Stage 1 and Stage 2 inside `pc_guard_run_forked` reports `step1_2_ring_minus1_pc = 0` (`msg_valid = 1, pc_unknown = 0`). Note that `!SEPARATE_XENHEAP` shared-heap page reuse by Xen itself was not tested here, so hypervisor compromise cannot be excluded from static indirect-call counts alone.
2. **How the 3-step cross-domain chain reaches `PC_CONTROLLED = 1` pre-fix:**
   - **Stage 1:** A grantor domain exports `MFN 0x7001` writable (`GTF_permit_access`). The HVM or PVH attacker maps the same grant twice: writable (`GNTMAP_host_map`) at `GFN 0x100` (`p2m_grant_map_rw`, incrementing `PGT_writable_page` to `1` and setting `GTF_writing`) and read-only (`GNTMAP_host_map | GNTMAP_readonly`) at `GFN 0x101` (`p2m_grant_map_ro`).
   - **Stage 2:** The attacker unmaps the writable handle while passing the read-only `GFN 0x101` as `host_addr`. Pre-fix `replace_grant_p2m_mapping()` (`xen/arch/x86/hvm/grant_table.c:49`) checks only `p2m_is_grant(type) && mfn_eq(old_mfn, frame)`. It removes the read-only `P2M` entry at `GFN 0x101` and returns `GNTST_okay (0)`, causing `unmap_common()` to drop `PGT_writable_page` (`1 -> 0`) and clear `GTF_writing` while `GFN 0x100` retains hardware-writable `p2m_grant_map_rw` access in both CPU EPT and shared VT-d/AMD-Vi IOMMU P2M tables.
   - **Stage 3:** Observing zero writable references (`PGT_writable_page == 0` and `GTF_writing == 0`), the grantor reuses `MFN 0x7001` for a `grantor_vtable_obj_t` callback structure. The attacker writes `&pc_canary_observer` through its retained `GFN 0x100` mapping (`c3a_hvm_ept_write_gfn` returns `0`), hijacking the grantor's callback dispatch (`canary_hits = 1, chain_xsa543_grantor_pc = 1`). Official bulletin `QSB-126` notes that a compromised HVM or PVH qube can attack other qubes including `dom0`.
3. **Post-fix closure (`11327-01` / official `xen-4.19.6-7` `0510-xsa543.patch`):**
   - `replace_grant_p2m_mapping()` computes `expected_type = (flags & GNTMAP_readonly) ? p2m_grant_map_ro : p2m_grant_map_rw` (`add $0x7, %r13d; cmp %edx, %r13d` at `0xffff82d0402b1914..0xffff82d0402b1985` in `xen-syms`).
   - Stage 2 rejects the mismatched unmap with `GNTST_general_error (-1)`, keeping `PGT_writable_page == 1` until `GFN 0x100` is legitimately unmapped (`chain_xsa543_grantor_pc = 0`, `0` ASan errors).

### 2.2 Chain C3-B: Newly Surfaced Two-Step `40-MEDIUM-OPTIN` `PV-F2` Windows `xenbus` Page-Reuse Chain

1. **Why 1-step `GnttabRevokeForeignAccess` was `PC_CONTROLLED = 0` in earlier single-step lanes:**
   - In Qubes-pinned `xenbus` (`1647577a1f2e`, `src/xenbus/gnttab.c:550-605`), `GnttabRevokeForeignAccess` performs an atomic compare-exchange loop over `Frame->Entry[Index].flags` with zero dynamic indirect calls (`c3b_win_xenbus_gnttab_revoke_foreign_access`: `53` insns, `0` indirect branches; `C3B_1step_xenbus_gnttab_revoke` reports `step1_gnttab_pc = 0`).
   - Evaluating `gnttab.c` in one isolated step stops at the return value (`stale_backend_rw = 1, PC_CONTROLLED = 0`) and misses what the Windows frontend and kernel memory manager do next with that physical page.
2. **How the 2-step cross-VM chain reaches `PC_CONTROLLED = 1` pre-fix:**
   - **Stage 1 (Pinned Grant + False `STATUS_SUCCESS`):** A Windows HVM qube with opt-in Qubes Windows Tools grants physical page `PFN 0x3100` read-write to an untrusted Linux `qvm-block` storage backend or untrusted NetVM (`domid = 2`). The Linux backend maps the grant R/W in Xen (setting `GTF_reading | GTF_writing` and holding a live host mapping to `PFN 0x3100`) and keeps it mapped across all 100 `SchedYield()` spins. Pre-fix `while (Attempt++ < 100)` post-increments `Attempt` to `101` on loop exit, bypassing `if (Attempt == 100) goto fail1;`, zeroing the guest grant slot (which does not unmap the backend's live Xen host mapping), and falsely returning `STATUS_SUCCESS (0x00000000)`. Trusting `STATUS_SUCCESS`, the Windows frontend releases `PFN 0x3100` back to the Windows physical page pool while the untrusted Linux backend retains live R/W access (`AddressSanitizer: heap-use-after-free` in `--probe-c3b-uaf`).
   - **Stage 2 (Windows Page Reallocation + Cross-VM Callback Overwrite):** Windows reallocates freed `PFN 0x3100` from its pool to a `win_driver_cb_obj_t` callback object (`cb_pfn = 0x3100`). The untrusted Linux backend writes `&pc_canary_observer` through its retained R/W grant mapping across the VM boundary, hijacking callback execution (`canary_hits = 1, chain_pvf2_windows_pc = 1`). This matches the cross-VM retained-grant page-reuse class of `QSB-078` (`XSA-396`) and `QSB-082` (`XSA-403` / `XSA-405`).
3. **Post-fix closure (`pvdrivers-xenbus.patch` + frontend failed-revoke quarantine caveat):**
   - Patch 1/2 (`b1ca5cabe0a7`) replaces `while (Attempt++ < 100)` with `for (Attempt = 0; Attempt < 100; Attempt++)`. After 100 failed spins `Attempt == 100`, returning `STATUS_UNSUCCESSFUL (0xC0000001)` (`attempts = 100`), while a revoke succeeding on the 100th spin (`spin_idx = 99`) now returns `STATUS_SUCCESS` instead of spuriously failing.
   - Patch 2/2 (`PV-F6`) initializes unmapped batch slots in `GrantTableMapForeignPages()` to `XEN_GNTTAB_INVALID_HANDLE ((ULONG)-1)` instead of `0`, unmapping valid Xen grant handle `0` on partial batch failure (`handle0_leaked = 1 -> 0`).
   - **Important `xenvbd` deployment requirement:** As documented in Advisory `40-MEDIUM-OPTIN`, `pvdrivers-xenbus.patch` must be paired in `qubes-vmm-xen-windows-pvdrivers` with upstream `xenvbd` commits `4c4192bc` and `21196dd5` (and equivalent caller quarantine checks), because Qubes's currently pinned `xenvbd` (`db1af4de`, `src/xenvbd/granter.c:364`) only checks `RevokeForeignAccess` inside a debug-only `ASSERT(NT_SUCCESS(status))`. With `STATUS_UNSUCCESSFUL` quarantining `PFN 0x3100` (`quarantined = 1`), Stage 2 allocates disjoint `PFN 0x3101` and backend writes to `PFN 0x3100` cannot touch the callback (`chain_pvf2_windows_pc = 0`).

### 2.3 Chain C3-C: Composite Attempt Combining `#11327-09` + `#11327-02` + `22-MEDIUM` `H10-02`

Attempting to combine the remaining Xen 4.19.6 grant, physmap, and vCPU-time defects into a Ring -1 hypervisor or cross-domain `PC` hijack fails at every stage (`chain_c3c_combined_pc = 0` pre-fix and post-fix):

1. **Zero indirect branches across all 13 compiled `xen-syms` functions (`4,457` instructions):** `elf_cfg_check.py --assert-zero-indirect-calls` verifies `0` dynamic indirect calls and `0` dynamic indirect jumps across `get_paged_frame` (50 insns), `gnttab_copy` (381 insns), `gnttab_transfer` (689 insns), `map_grant_ref` (990 insns), `unmap_common.constprop.0` (380 insns), `do_grant_table_op` (1,376 insns), `create_grant_p2m_mapping` (26 insns), `replace_grant_p2m_mapping` (72 insns), `hvm_grant_table_op` (19 insns), `guest_physmap_add_page` (84 insns), `do_vcpu_op` (192 insns), `update_secondary_system_time` (145 insns), and `force_update_vcpu_system_time` (3 insns).
2. **Step 1 (`#11327-09` `get_paged_frame`):** Even pre-fix, `p2m_is_foreign(p2mt)` is rejected (`GNTST_bad_page = -9`), confining writable `GNTTABOP_copy` (`DOMID_SELF`) to the guest's own `p2m_ram_ro` or `p2m_ioreq_server` GFNs, while `p2m_mmio_direct` (`-EPERM`) hits a deterministic `ud2` trap inside static `.text` (`sig = 4`, `pc_in_rx_text = 1`, `ind_br_fault = 0`, `PC_CONTROLLED = 0`). Post-fix rejects writable `p2m_ram_ro` (`cmp $0x3, %edx`), writable `p2m_ioreq_server` (`cmp $0xf, %edx`), and `-EPERM` with `GNTST_bad_page (-9)`.
3. **Step 2 (`22-MEDIUM` `H10-02` `guest_physmap_add_page`):** Default Qubes user qubes run as `PVH` (or `HVM`), where `hvm_grant_table_op` (`0xffff82d0402bb575: mov $0xd67, %eax; bt %rdi, %rax`) clears bit `4` (`GNTTABOP_transfer`), immediately returning `-ENOSYS (-38)`. Even between cooperating PV domains, Qubes Patch 1015 enforces `gnttab-v1` (32-bit GFNs), so pre-fix `set_gpfn_from_mfn` writes only a numeric 32-bit GFN into `M2P` data without touching `dom0` vtables; post-fix holds `get_page(page, d)` across `set_gpfn_from_mfn` and rejects stale MFNs with `-EINVAL (-22)` (`dom0_m2p = 0x5` preserved).
4. **Step 3 (`#11327-02` `vcpu_time_info`):** Disassembly of `update_secondary_system_time` (`0xffff82d040322e68..0xffff82d040322e91`) confirms Xen writes only four 8-byte hypervisor-computed numeric timestamp words (`32` bytes total, `0` attacker-controlled pointers). Post-fix gates `force_update_vcpu_system_time(v)` on `v == current`, eliminating the cross-vCPU stale write (`remote_vcpu_time_ver = 0`, `0` ASan errors).

---

## 3. Verbatim Verification Console Excerpt (`gcc 13.3.0`)

```text
=== Lane 21 Multi-Step Grant-Table & P2M Page-Reuse PC Chain Suite: PRE-FIX (UNPATCHED) ===
[C3A_step1_2_ring_minus1_gnttab] exit=0 sig=0 pc=0x64d512a487b0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C3A_stage3_grantor_vtable_dispatch] exit=0 sig=0 pc=0x64d512a487b0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=1 msg_valid=1 pc_unknown=0 PC_CONTROLLED=1
[C3-A:11327-01-XSA543-3STEP] PRE-FIX mismatch_rc=0 stale_ept_rw=1 step1_2_ring_minus1_pc=0 chain_xsa543_grantor_pc=1 PC_CONTROLLED=1
[C3B_1step_xenbus_gnttab_revoke] exit=0 sig=0 pc=0x64d512a487b0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C3B_stage2_windows_driver_cb_dispatch] exit=0 sig=0 pc=0x64d512a487b0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=1 msg_valid=1 pc_unknown=0 PC_CONTROLLED=1
[C3-B:40-OPTIN-PV-F2-2STEP] PRE-FIX pinned_status=0x00000000 attempts=101 quarantined=0 cb_pfn=0x3100 spin100_status=0xc0000001 handle0_leaked=1 step1_gnttab_pc=0 chain_pvf2_windows_pc=1 PC_CONTROLLED=1
[C3C_step1_11327_09_mmio_eperm] exit=132 sig=4 pc=0x64d512a47365 addr=0x64d512a47365 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C3C_combined_11327_09_02_h10_02_chain] exit=0 sig=0 pc=0x64d512a487b0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C3-C:11327-09-02-H10-02-COMPOSITE] PRE-FIX ro_write_rc=0 ioreq_write_rc=0 mmio_trap_sig=4 pvh_transfer_rc=-38 pv_m2p_corrupted=1 remote_vcpu_time_ver=5 chain_c3c_combined_pc=0 PC_CONTROLLED=0
PRE_FIX_CHAINS_VERIFIED=3/3
VERDICT_PRE_FIX=C3A_AND_C3B_MULTISTEP_CLASS_D_REPRODUCED__C3C_PC_CONTROLLED_0
[gcc_pre_asan_probe-c3a-uaf] exit=1 matched=True
[gcc_pre_asan_probe-c3b-uaf] exit=1 matched=True
[gcc_pre_asan_probe-c3c-time-uaf] exit=1 matched=True

=== Lane 21 Multi-Step Grant-Table & P2M Page-Reuse PC Chain Suite: POST-FIX (-DFIX_APPLIED) ===
[C3A_step1_2_ring_minus1_gnttab] exit=0 sig=0 pc=0x622c58db9800 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C3A_stage3_grantor_vtable_dispatch] exit=0 sig=0 pc=0x622c58db9800 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C3-A:11327-01-XSA543-3STEP] POST-FIX mismatch_rc=-1 stale_ept_rw=0 step1_2_ring_minus1_pc=0 chain_xsa543_grantor_pc=0 PC_CONTROLLED=0
[C3B_1step_xenbus_gnttab_revoke] exit=0 sig=0 pc=0x622c58db9800 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C3B_stage2_windows_driver_cb_dispatch] exit=0 sig=0 pc=0x622c58db9800 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C3-B:40-OPTIN-PV-F2-2STEP] POST-FIX pinned_status=0xc0000001 attempts=100 quarantined=1 cb_pfn=0x3101 spin100_status=0x00000000 handle0_leaked=0 step1_gnttab_pc=0 chain_pvf2_windows_pc=0 PC_CONTROLLED=0
[C3C_step1_11327_09_mmio_eperm] exit=0 sig=0 pc=0x622c58db9800 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C3C_combined_11327_09_02_h10_02_chain] exit=0 sig=0 pc=0x622c58db9800 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[C3-C:11327-09-02-H10-02-COMPOSITE] POST-FIX ro_write_rc=-9 ioreq_write_rc=-9 mmio_eperm_rc=-9 pvh_transfer_rc=-38 physmap_stale_rc=-22 dom0_m2p=0x5 remote_vcpu_time_ver=0 chain_c3c_combined_pc=0 PC_CONTROLLED=0
POST_FIX_CHAINS_VERIFIED=3/3
VERDICT_POST_FIX=C3A_C3B_CLASS_D_CLOSED_AND_C3C_ZERO_PC_CONTROL_VERIFIED
```

---

## 4. Reproducible Verification Commands

```bash
# 1. Full lab cross-check mode (GCC + Clang native & ASan/UBSan + xen-syms + TCB sources + 5 patches):
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-21-chain-grant-p2m-dma-cross-qube/tests/run_test.py --require-lab

# 2. Mount-isolated clean-clone mode (/srv/qubes-lab masked by empty 4 MiB tmpfs, unprivileged user ubuntu):
CLONE_DIR=$(mktemp -d /tmp/pc_lane21_clone_XXXXXX)
cp -r reproducers/pc-control-proofs/{common,lane-21-chain-grant-p2m-dma-cross-qube} "$CLONE_DIR/"
sudo -n unshare -m bash -c "mount -t tmpfs -o size=4M tmpfs /srv/qubes-lab && runuser -u ubuntu -- env PYTHONDONTWRITEBYTECODE=1 python3 -B \"$CLONE_DIR/lane-21-chain-grant-p2m-dma-cross-qube/tests/run_test.py\""
rm -rf "$CLONE_DIR"
```
