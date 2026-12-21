# Summary — XF44-0169 (`X44-0169`, `xen/drivers/passthrough/x86/hvm.c:1-1160`, r44)

## Counts

- Functions audited: 28
- `clean`: 15
- `lead`: 10
- `unreachable`: 3 (`hvm_gsi_eoi`, `cpu_callback`, `setup_dpci_softirq`)
- `not-built`: 0
- Distinct leads in `FINDINGS.md`: 10 (5 new / partially new, 5 duplicates of earlier tracker/upstream findings; all 10 present in both `r44` and `r43`, 9 unfixed on newest upstream `dev-qubes` `119f9b8f47`, 1 fixed upstream after 4.22.0 as `XSA-509` / `328a146143` but absent from `r44` and `r43`)

## Leads by Confidence (`defect` / `trigger under Qubes defaults`)

### High / High
- **LEAD X44-0169-01** (`hvm.c:122`, **new**): `pt_pirq_softirq_reset()` / `dpci_softirq()` state-machine races — clearing `STATE_SCHED` while `softirq_list` stays queued on a remote CPU enables `struct pirq` UAF via `PHYSDEVOP_unmap_pirq` and double `list_add_tail` list corruption on rebind; clearing `dom = NULL` under `STATE_RUN | STATE_SCHED` causes `hvm_dirq_assist(NULL)` crash and domain refcount leak.
- **LEAD X44-0169-02** (`hvm.c:273`, **new**): `pt_irq_create_bind()` unpreemptible busy-wait (`cpu_relax(); goto restart;`) on `pt_pirq_softirq_active()` while holding `pcidevs_lock()`, `caps_lock`, and RCU read lock — same-CPU permanent deadlock when the IRQ fires on the calling pCPU (and 2-CPU `pcidevs_lock` AB-BA deadlock).
- **LEAD X44-0169-03** (`hvm.c:442`, duplicate of `XF44-0040-01` / `S1B-01`): Unvalidated `uint8_t u.pci.device` and `u.pci.intx` stored unchecked and passed to `hvm_pci_intx_{assert,deassert}` (debug-only `ASSERT`), allowing arbitrary OOB bit set/clear across `struct hvm_irq` (`pci_link.route[]`, `dpci` pointer, `nr_gsis`) and adjacent Xen heap memory.
- **LEAD X44-0169-04** (`hvm.c:426`, partially new; heap allocation noted in `S1B-01` comment and `girq` leak in `EXP-U39-10`): Missing duplicate/limit/flags validation in `pt_irq_create_bind()` (`PT_IRQ_TYPE_PCI`/`MSI_TRANSLATE`) causes unbounded Xen heap exhaustion, permanent `hvm_girq_dpci_mapping` leak in `arch_pci_clean_pirqs()`, `uint8_t link_cnt` wrap, asymmetric `girq`/`digl` unbind (`ASSERT_UNREACHABLE` in `hvm_pirq_eoi`), and MSI/PCI type confusion skipping `hvm_pi_update_irte(NULL, pirq, 0)`.
- **LEAD X44-0169-05** (`hvm.c:611`, duplicate of `EXP-U39-04`): `pt_irq_destroy_bind()` and `pt_irq_create_bind()` (`PT_IRQ_TYPE_MSI`) call `guest_mask_msi_irq()` without checking `desc->msi_desc`, causing immediate Ring -1 NULL pointer dereference crash on legacy GSI pirqs.
- **LEAD X44-0169-08** (`hvm.c:234`, duplicate of upstream `XSA-509` / `328a146143` + `62dbde7a79`, unpatched in `r44` & `r43`): Missing `d->is_dying` check in `pt_irq_create_bind()` leaks `hvm_irq_dpci` on dying domains, plus early `write_unlock(&d->event_lock)` at line `368`.

### High / Medium & Medium / Medium
- **LEAD X44-0169-07** (`hvm.c:1033`, duplicate of `EXP-U39-10`, incomplete `XSA-360` fix; `defect: high`, `trigger: medium`): `pci_clean_dpci_irq()` clears `pirq_dpci->flags = 0` before returning `-ERESTART`, so `pt_pirq_iterate()` skips the pirq on retry and `arch_pci_clean_pirqs()` frees `hvm_irq_dpci` while `dpci_softirq` is still active (`ASSERT_UNREACHABLE()` on debug builds).
- **LEAD X44-0169-06** (`hvm.c:690`, duplicate of `EXP-U39-05` C6b; `defect: medium`, `trigger: medium`): `pt_irq_destroy_bind()` unconditionally calls `msixtbl_pt_unregister()` even when bound with `gtable == 0`, prematurely decrementing `msixtbl_entry->refcnt` and tearing down MSI-X interception for active vectors.

### Medium / Low
- **LEAD X44-0169-09** (`hvm.c:907`, **new**; `defect: medium`, `trigger: low`): Unchecked `--pirq_dpci->pending` underflow (`0 -> 65535`) on spurious guest EOI in `hvm_pirq_eoi()` and `_hvm_dpci_isairq_eoi()` (plus missing `HVM_IRQ_DPCI_TRANSLATE` check in `_hvm_dpci_isairq_eoi`).
- **LEAD X44-0169-10** (`hvm.c:451`, **new**; `defect: medium`, `trigger: low`): Silent truncation of `pirq` into `uint8_t girq->machine_gsi` breaks EOI lookup and makes `pt_irq_destroy_bind()` permanently return `-EINVAL` when `pirq >= 256` (requires `d->nr_pirqs > 256`).

## `scope.tsv` Reachability Check

`scope.tsv` correctly assigns class `G`, but its reachability note inaccurately mentions IOMMU DMA mappings, IOMMU fault handling, and guest MSI-X table writes. `xen/drivers/passthrough/x86/hvm.c` contains none of those (MSI-X table MMIO lives in `xen/arch/x86/hvm/vmsi.c`); it implements HVM passthrough IRQ bind/unbind (`XSM_DM_PRIV` from stubdom/dom0), `HVM_DPCI_SOFTIRQ` delivery, guest EOI forwarding, and PCI pirq teardown.

## Model Record

- Source review, caller/XSM/XSA analysis, variant queries, and deliverable drafting (all steps): `ai-gateway/gemini/gemini-4-neon` (`xhigh`, verified from session transcript `PI_SESSION_FILE`). No subagents or refusal fallbacks were used.
