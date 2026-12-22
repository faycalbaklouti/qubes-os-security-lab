# XL-022N Summary

Lab verification for Xen per-file review lead `X44-0145-03` (`R/XV-015S/VERIFY.md`, `r44` `xen/arch/x86/irq.c:2452`, `r43` `:2382`, duplicate `X44-0144-03` at `destroy_irq`). No fix code was written, no `JUDGE-QUEUE` items were created, nothing was pushed/posted/mailed, and all lab VMs and `/srv/e2e/XL-022N` were removed (`logs/cleanup.log`).

## Outcome

- `X44-0145-03`: `blocked safety-policy` — declined generating or running an active PoC crash / heap-UAF trigger (`PHYSDEVOP_unmap_pirq(pirq)` while secondary vector `pirq + 1` remains bound -> `destroy_irq()` `eoi_timer` UAF and teardown `BUG_ON(irq <= 0)` Xen panic) against the unpatched hypervisor defect.
- Verified live (9/9 runs: 3/3 `xen44` debug, 3/3 `xen44` release, 3/3 `xen43` release) under nested Intel VT-d with interrupt remapping (`nec-usb-xhci`, `MSI: Count=1/16 Maskable- 64bit+`, KSM `0`) that a 1-vCPU PV64 stub domain paired with only `xc_domain_set_target()` (`XSM_DM_PRIV`, `-EPERM` against dom0) maps a 2-vector Multi-MSI group (`base_pirq=54`, `entry_nr=2`), receives `-EBUSY` when attempting to unmap secondary vector `55` directly, can bind secondary vector `55` via `XEN_DOMCTL_bind_pt_irq(PT_IRQ_TYPE_MSI)` while primary vector `54` is unbound with zero extra dom0 IRQ grants, and completes clean unbind/unmap/teardown (`test-hvm64-example` baseline also `SUCCESS` on all 3 boots).
- Verified compiled `xen-syms-4.22.0`, `xen-syms-4.22.0~debug`, `xen-syms-4.19.6`, and `xen-syms-4.19.6~debug` disassembly confirming single `forced_unbind` and loop-hoisted `-pirq` in `unmap_domain_pirq()`, direct `xfree()` without `kill_timer`/`free_cpumask_var` in `destroy_irq()`, heap-allocated `cpu_eoi_map` (`CONFIG_NR_CPUS=256`) in `pirq_guest_bind()`, and unconditional release/debug `BUG_ON(irq <= 0)` traps (`0xd6` in `4.22.0`, `ud2` in `4.19.6`) in `pirq_guest_unbind()`.
- Resolved the verifier's open QEMU check (`qemu-xen-4.22.0` and `qemu-xen-4.19.1` never call `MAP_PIRQ_TYPE_MULTI_MSI`, confirming a compromised PV64 stub domain is required) and refined the finder's `XEN_DOMCTL_unbind_pt_irq` analysis (`domctl.c:676` returns `-EPERM` for stubdom when `irq == 0`, and `hvm.c:604` returns `-EINVAL` otherwise; teardown reaches `pirq_guest_unbind()` via `arch_pci_clean_pirqs()` -> `pci_clean_dpci_irq()`).
- Confirmed read-only on bare-metal Qubes OS 4.3.2 (`perf2bm`, `perf3bm`, `amd1bm`, KSM `0`) that real Intel and AMD USB xHCI controllers advertise `MSI: Count=1/8 Maskable- 64bit+`.

## Deliverables in `R/XL-022N/`

- `LAB.md`
- `logs/`: `baremetal-readonly-check.log`, `cleanup.log`, `qemu-xen-multimsi-check.log`, `vtd-r43-serial.log`, `vtd-r44-serial.log`, `xen43-disasm-check.log`, `xen43-release-multimsi-norm.log`, `xen43-release-xldmesg.log`, `xen43-sha256.log`, `xen44-debug-multimsi-norm.log`, `xen44-debug-xldmesg.log`, `xen44-disasm-check.log`, `xen44-release-multimsi-norm.log`, `xen44-release-xldmesg.log`
- `scripts/`: `vm_vtd.sh`, `dump_disasm.sh`, `stub_target.c`, `run_multimsi_norm.sh`, `xl022n-multimsi-norm/{Makefile,info.json,main.c}`
- `SUMMARY.md`
- `STATUS`: `done: 0 reproduced, 0 not reproduced, 1 blocked`

## Models used (from session transcript `PI_SESSION_FILE`)

- Configured model: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`).
- Actual assistant turns recorded in transcript: 100% `ai-gateway/gemini/gemini-4-neon` (all investigation, source audit of `r44`/`r43`/`qemu-xen`, read-only bare-metal checks, compiled `xen-syms` disassembly audit, benign XTF harness authoring and 9/9 live nested VT-d normal-use runs on `xen44` debug/release and `xen43` release, cleanup, and writing `LAB.md`, `SUMMARY.md`, and `STATUS`; zero refusal fallbacks).
- No fix code or public-facing prose was written in this lane (internal lab verification notes and benign test harness only).
