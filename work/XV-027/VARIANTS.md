# XV-027 variants

For each of the 16 leads, none of them refuted, I ran `xenidx.py similar` on the lead's function and two `xenidx.py query` searches that describe the code pattern, all with `-k 10` (48 searches). The driver loads the index once and calls the same `cmd_similar` and `cmd_query` functions as the command line. The raw output is `variants-raw.tsv`, and the search texts are in `run_variants.py`. Two hits are new locations of a lead's pattern; both are below. The other hits are the lead functions themselves, code the reviewers already listed, or code without the pattern (table at the end).

## LEAD V-027-01 | xen/arch/x86/cpu/mcheck/vmce.c:111 | vMCE bank index from the MSR number is checked against 2 banks with no array_index_nospec (read and write)

VERDICT V-027-01: duplicate X44-0026-01 (same code in r44, judged code-note in R/XV-003/VERIFY.md; this entry adds that r43 has the same code)

Found by the X43-0005-02 and X43-0006-02 searches (the `mca_rdmsr` and `guest_rdmsr` hits led to it). `guest_rdmsr()` and `guest_wrmsr()` send MSRs 0x400-0x47f to `vmce_rdmsr()` and `vmce_wrmsr()` for every guest type (r43 xen/arch/x86/msr.c:148-150, 468-470). `bank_mce_rdmsr()` computes `bank = (msr - MSR_IA32_MC0_CTL) / 4`, which is 0 to 31 (vmce.c:95), and reads `v->arch.vmce.bank[bank]` behind `bank < GUEST_MC_BANK_NUM`, where `GUEST_MC_BANK_NUM` is 2 (109-131). There is no `array_index_nospec()`, in r43, r44 (same lines) or dev-qubes HEAD.

This is the same hardening gap as X43-0005-02, with a much smaller window. A mispredicted check reads at most 29 entries of 32 bytes past the 2-entry array, so within about 1 KiB after it, inside the guest's own page-sized `struct vcpu` (xen/arch/x86/domain.c:520-537) or just past it. The value only reaches `*val` and the `if ( *val ) mce_printk(...)` log check. The write side stores only when `val == 0` (vmce.c:248-272), so a speculative store of a guest-chosen value needs two mispredictions.

## LEAD V-027-02 | tools/xenstored/core.c:1351 | send_directory_part() parses the guest's child-list offset with atoi(), like X44-0256-05

VERDICT V-027-02: refuted

Found by the X44-0256-05 query, then confirmed by listing every `atoi(` in tools/xenstored. `off` is an `unsigned int` taken from `atoi()` (core.c:1337, 1351). A negative or too-large value becomes an offset of at least `childlen` and gets an empty reply (1357-1361). An offset in the middle of a name makes the loop at 1367-1372 start mid-name. It still walks NUL-terminated names inside `node->children` and stops at `off + len == childlen`. So the reply holds only bytes of the child list of a node the caller may read (`get_node_const(..., XS_PERM_READ, ...)`, 1346). The other `atoi()` calls in xenstored parse arguments of privileged requests: control.c:138 and 160, domain.c:1176, 1409, 1536 and 1546, lu.c:509 and 512, and lu_minios.c:95.

## Checked hits that are not variants

| Lead | Hits checked and why they are not the pattern |
|---|---|
| X44-0255-01 | The other talloc functions (`talloc_unreference`, `talloc_free`, `talloc_steal`, `talloc_free_children`, `_talloc_realloc`) are the library around the lead, and the reviewer covered them. The only other `talloc_unlink()` caller, domain.c:724, runs outside the connection loop, where no pin exists. `free_pirq_struct`, `xfree`, the credit2 and p2m free helpers and the io_apic pin lists have no null-context pin. |
| X44-0256-01 | Every other dump and read function for the live-update state (domain.c, core.c, lu.c) uses a struct whose size matches its data offset (reviewer's check), and all of them run only during a dom0-started live update. The hypervisor hits (erst, zstd, hvm save) are unrelated. |
| X44-0256-02 | `check_domains()` and `do_check_domains()` are the same firing code. xenconsoled's `watch_domain()` is a dom0 daemon. `@introduceDomain` keeps dom0-only permissions. |
| X44-0256-03 | `domain_adjust_node_perms()` and `chk_domain_generation()` are the protection, and `domain_tree_remove_sub()` is the lead's other half. Of the direct `db_write()` callers, only `finalize_transaction()` skips the adjustment. The live-update restore (`read_state_node()`) sets the ignore flag itself (core.c:3303) and is dom0 only. |
| X44-0256-04 | `struct transaction` is limited to 10 per domain. Watch events are covered by tracker patch 05. The hypervisor allocation hits are unrelated to xenstored quotas. |
| X44-0256-05 | See V-027-02. The hypervisor parsing helpers (`simple_strtoul` and its relatives, boot cmdline) don't take xenstore input. |
| X44-0256-06 | `child_name()`, `get_parent()`, `strends()`, `delete_child()` and `add_child()` compare whole names or split at the last `/`. The libxl, EFI and boot string helpers are dom0 or boot code. |
| X43-0001-01 | The other `unmap_guest_area()` callers (domain.c:2479, common/domain.c:1040-1041 and 1497-1498, pv/shim.c) hold no p2m lock. `map_guest_area()` drops the gfn before it takes `domain_lock` (reviewer). |
| X43-0001-02 | Every other `page_get_owner_and_reference()` caller checks the result before it drops a reference: mm/p2m.c:351, mm.c:878, 2568 and 4399, asm/p2m.h:1054, pv/ro-page-fault.c:325, grant_table.c and page_alloc.c:1680. |
| X43-0002-01, X43-0002-02 | `put_old_guest_table()`, `vcpu_destroy_pagetables()`, `new_guest_cr3()` and the MMUEXT paths first drain the current vCPU's `old_guest_table`. Only `arch_set_info_guest()` reuses the saved table of another vCPU or stores a table before its second check. |
| X43-0003-01 | `vcpu_info_populate()` zeroes a new vcpu_info when a vCPU moves off `dummy_vcpu_info` (common/domain.c:1818-1824), so the stale shared bit is not copied into the newly registered area. The `evtchn_2l` writes are already V-001B-04, and the time-area writes are in R/XV-011/VARIANTS.md. |
| X43-0005-01, X43-0006-01 | `core2_vpmu_msr_common_check()` and `core2_vpmu_alloc_resource()` check `VPMU_CONTEXT_ALLOCATED` and run only with vPMU on. svm.c doesn't call the passive-domain read and write hooks. The xenoprof hypercall paths are PV only and dom0 gated, apart from init and get_buffer, which EXP-U26 covers. |
| X43-0005-02, X43-0006-02 | See V-027-01. `guest_rdmsr_xen()` (traps.c:987-1001) switches on a single value. The MTRR and DR-mask arrays (hvm.c:3620-3637, msr.c:288 and 602) and the synic code use `array_index_nospec()` or `array_access_nospec()`. `is_core2_vpmu_msr()` runs only with vPMU on. `vmx_find_msr()` and `locate_msr_entry()` search Xen's own MSR list. |
