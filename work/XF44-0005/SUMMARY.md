# Chunk X44-0005 Summary

Chunk: `X44-0005` | tree `r44` (Xen 4.22.0-1) | class `G` | `xen/arch/x86/domctl.c:1-1446`

## Function Counts

| Category | Count | Functions |
|---|---:|---|
| Total functions | 5 | `update_domain_cpu_policy`, `vcpu_set_vmce`, `arch_get_domain_info`, `do_vmtrace_op`, `arch_do_domctl` |
| `clean` | 1 | `arch_get_domain_info` |
| `lead` | 1 | `arch_do_domctl` (5 distinct leads: `X44-0005-01` .. `X44-0005-05`) |
| `unreachable` | 3 | `update_domain_cpu_policy`, `vcpu_set_vmce`, `do_vmtrace_op` |
| `not-built` | 0 | none |

`ledger_check.py X44-0005 LEDGER.tsv`: `OK X44-0005 rows=5`.

## Reachability Note Check (`scope.tsv`)

`scope.tsv` notes reachability for `xen/arch/x86/domctl.c` as the `XSM_DM_PRIV` subset usable by a stub domain. Code inspection confirms that `arch_get_domain_info` (via `XEN_DOMCTL_getdomaininfo`, `XSM_XS_PRIV` -> `XSM_DM_PRIV`) and `arch_do_domctl` (`bind_pt_irq`, `unbind_pt_irq`, `ioport_mapping`) are reachable post-XSM by a PV64 stub domain, and additionally finds that **any unprivileged domain** (HVM, PVH, stub domain, or driver domain) reaches `arch_do_domctl` pre-XSM for all seven sub-ops dispatched at `xen/common/domctl.c:535-542` (`ioport_permission`, `ioport_mapping`, `irq_permission`, `gsi_permission`, `bind_pt_irq`, `unbind_pt_irq`, `getpageframeinfo3`). The other three functions and remaining `arch_do_domctl` cases are dom0-only (`xsm_domctl(XSM_PRIV)` at `xen/common/domctl.c:550`).

## Leads by Confidence

1. **High defect / High trigger** — `X44-0005-02` (`xen/arch/x86/domctl.c:639`): `XEN_DOMCTL_bind_pt_irq` lacks a `d->is_dying` check (and `domctl_lock`), allowing a PV64 stub domain to re-allocate `hvm_irq_dpci` and re-bind a hardware PIRQ on a dying/dead target domain after `arch_pci_clean_pirqs(d)`, causing a guaranteed Xen heap leak and hypervisor NULL-pointer dereference or release-build `get_knownalive_domain` UAF crash. Confirmed as **unpatched XSA-509 / CVE-2026-62437** (fixed upstream in `4.23-unstable` commit `328a1461430f`; missing from both Qubes `r44` and `r43`).
2. **High defect / High trigger** — `X44-0005-03` (`xen/arch/x86/domctl.c:638`): `XEN_DOMCTL_bind_pt_irq` holds global `pcidevs_lock()` (and `read_lock(&currd->caps_lock)`) across `pt_irq_create_bind()`, which spins forever in `cpu_relax(); goto restart;` on `pt_pirq_softirq_active(pirq_dpci)` without running softirqs or returning `-ERESTART`. When the bound hardware IRQ interrupts the calling pCPU, `ret_from_intr` returns directly to Xen without draining `dpci_softirq`, permanently deadlocking that pCPU and global `pcidevs_lock()` (host hang / NMI watchdog panic). Unfixed in `r44`, `r43`, and `4.23-unstable`.
3. **High defect / Medium trigger** — `X44-0005-01` (`xen/arch/x86/domctl.c:255`): `XEN_DOMCTL_ioport_permission(allow=0)` (used by `libxl_pci.c:2099` on PCI detach) revokes `d->arch.ioport_caps` without cleaning `d->arch.hvm.g2m_ioport_list`, `XEN_DOMCTL_ioport_mapping` mishandles overlaps, target permissions, and `found == 1` error rollback, and `g2m_portio_{read,write}` (`xen/arch/x86/hvm/io.c:183-249`) performs raw host `in`/`out` without checking `ioports_access_permitted(d, ...)`. An HVM qube retains host hardware I/O port access after PCI detach and capability revocation. Core revocation/consumer defect is unfixed in `r44`, `r43`, and `4.23-unstable` (`r44` and `r43` also lack `3845d3854d` and `fa61af950b`).
4. **Medium defect / High trigger** — `X44-0005-04` (`xen/arch/x86/domctl.c:302`): `XEN_DOMCTL_gsi_permission` runs `gsi_2_irq(gsi)` before `xsm_irq_permission(XSM_PRIV, ...)`, letting any unprivileged qube enumerate host `highest_gsi()` and IO-APIC GSI mappings (`-ERANGE` / `-EINVAL` / `-EPERM`) and trigger un-rate-limited `printk(KERN_ERR)` console spam via `mp_find_ioapic()` on hosts with GSI gaps. Unfixed in `r44` and `4.23-unstable`; not present in `r43`.
5. **Low defect / High trigger** — `X44-0005-05` (`xen/arch/x86/domctl.c:696`): Pre-XSM domain-type, parameter, and `domain_pirq_to_irq()` checks across six `arch_do_domctl` sub-ops dispatched before `xsm_domctl()` let any unprivileged qube enumerate every live domain ID and classify PV (dom0 / stub domains) vs HVM/PVH domains (plus trigger a pre-XSM `d->pirq_tree` radix-tree lookup in `unbind_pt_irq:656`). Unfixed in `r44`, `r43` (type oracle + `unbind_pt_irq`), and `4.23-unstable`.

Non-security dom0-only bug noted during review: `domctl_psr_get_val` (`xen/arch/x86/domctl.c:1350`) leaves `uint32_t v_` uninitialized and copies 4 bytes of stack back to dom0 when `psr_get_val()` fails (fixed post-4.22 in upstream commit `015aa2e11f`).

## Model Record (from Session Transcript)

All steps in this session (metadata setup, sequential function review, ledger logging, twelve-class audit pass, duplicate/r43/variant checks, and writing `LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, and `STATUS`) were performed exclusively by `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`), with no refusal fallbacks.
