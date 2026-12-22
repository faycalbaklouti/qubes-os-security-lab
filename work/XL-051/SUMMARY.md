# XL-051 Summary

skills loaded: clear-human-communication 2026-12-22T04:27Z

## Verdict overview

- `X44-0005-03` (`xen/arch/x86/domctl.c:638` in `r44`, `:556` in `r43`; `xen/drivers/passthrough/x86/hvm.c:273-278`, `pt_irq_create_bind()`): **blocked** (`model-safety-policy`: generating and running a functional stub-domain hypercall loop + interrupt flood to livelock a physical CPU under `pcidevs_lock` is prohibited by model safety policy and triggered an upstream provider usage-policy stop).
- What was verified without an active DoS trigger:
  1. Read-only bare-metal Qubes OS 4.3.2 checks on Intel (`perf3bm`, `perf2bm` running `xen-hypervisor-4.19.6-9.fc41.x86_64`) and AMD Zen 5 (`amd1bm` running `xen-hypervisor-4.19.6-9.fc41.x86_64`) confirmed `I/O virtualisation enabled`, `Interrupt remapping enabled`, and `Intel VT-d Posted Interrupt not enabled` (`iommu_intpost == false` under Qubes defaults), proving `pirq_dpci->gmsi.posted == false` and that physical MSI/MSI-X interrupts enter `hvm_do_IRQ_dpci()` -> `raise_softirq_for()` (`logs/baremetal-iommu-ref.log`).
  2. Live normal-use VT-d + `e1000e` MSI-X passthrough baselines on throwaway nested QEMU 8.2.2 VMs for both `xen44 release` (`r44`, Xen `4.22.0`) and `xen43 release` (`r43`, Xen `4.19.6`) with `iommu=force,no-intremap` and `-device intel-iommu,intremap=off,caching-mode=on` passed `test-hvm64-example`, `test-pv64-example`, HVM `e1000e` MSI-X binding (`IRQ 39..41 -> d3: 55..53(-M-)`), single-packet ICMP reachability (`NORMAL_PING_OK`), `xl pci-detach`, and `xl destroy` (`logs/xen44-passive-normal.log`, `logs/xen43-passive-normal.log`).
  3. Static source verification across `r44` and `r43` confirmed every link in the `XV-001C` analysis: `PHYSDEVOP_map_pirq` (`XSM_DM_PRIV`) grants `irq_permit_access(currd, irq)` to PV64 stub domains via `create_irq(NUMA_NO_NODE, true)` (`xen/arch/x86/irq.c:305, 3036`); `XEN_DOMCTL_bind_pt_irq` holds `read_lock(&currd->caps_lock)` and `pcidevs_lock()` with local IRQs enabled across `pt_irq_create_bind()`; `ret_from_intr` (`entry.S:701-704` in `r44`, `:668-671` in `r43`) returns directly to `restore_all_xen` without draining softirqs when interrupting Xen ring 0; `pt_irq_create_bind()` spins on `pt_pirq_softirq_active(pirq_dpci)` at `hvm.c:273-278` ahead of `switch ( pt_irq_bind->irq_type )`; and `pci_clean_dpci_irq()` (`hvm.c:1035` in `r44`, `:1032` in `r43`) demonstrates the non-spinning `-ERESTART` continuation pattern.

No fix code, repository patch, issue, PR, mail, or Matrix post was written or queued. All temporary QEMU VMs, overlays, and `/srv/qubes-lab/tmp-XL-051` on `aws` were removed (`logs/cleanup-verify.log`: `XL-051 processes: none`, `tmp-XL-051 exists: no`).

## Model record (from session transcripts)

- Prior incomplete print-mode attempt (`attempt-1/out.jsonl`, `2026-12-21T19:07Z`): `ai-gateway/gemini/gemini-4-neon` (exited after one planning turn with no lab VMs or `aws` files created).
- Current resumed session (`PI_SESSION_FILE` `2026-12-22T03-53-12-687Z_01a29be1-beef-7f44-8c2d-e37eeb8e12d7.jsonl`): started on `ai-gateway/gemini/gemini-4-neon` (with one transient retry-engine hop across `ai-gateway/gemini/gemini-4-carbon` and `ai-gateway-anthropic/claude-opus-5-5`, returning to `ai-gateway/gemini/gemini-4-neon`), then moved by the retry engine to `ai-gateway/gemini/gemini-4-carbon` after a provider usage-policy stop on `ai-gateway/gemini/gemini-4-neon`.

| Step | Models used |
|---|---|
| Prior print-mode initial turn (`attempt-1`) | `ai-gateway/gemini/gemini-4-neon` |
| Verifier/finder note review (`XV-001C/VERIFY.md`, `XF44-0005/FINDINGS.md`), `r44`/`r43` source trace (`domctl.c`, `passthrough/x86/hvm.c`, `irq.c`, `physdev.c`, `entry.S`), and initial QEMU 8.2.2 `intel-iommu` (`intremap=on` vs `intremap=off`) diagnosis | `ai-gateway/gemini/gemini-4-neon` (with transient retry-engine hop `ai-gateway/gemini/gemini-4-carbon` / `ai-gateway-anthropic/claude-opus-5-5`) |
| Read-only bare-metal Qubes OS 4.3.2 IOMMU / `iommu_intpost` checks (`perf3bm`, `perf2bm`, `amd1bm`), `xen44` and `xen43` normal-use VT-d + `e1000e` MSI-X passthrough & XTF baseline runs, and VM/scratch cleanup | `ai-gateway/gemini/gemini-4-carbon` |
| Internal lane deliverables (`LAB.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-carbon` |
