# EXP-U26: Xen PV hypercalls reachable from the Qubes device-model stubdomain (13 Dec 2026)

**Result: no security finding.** I reviewed the PV-only hypercall paths a Qubes device-model stubdomain can reach in Xen 4.19.6-7 (the shipped R4.3 hypervisor), plus xenoprof, vMCE and the compat/multicall/dispatch code, and found no way for a stubdomain to reach beyond itself and its own HVM target. One hardening item stays in the tracker: Qubes still builds the old xenoprof profiler, which every PV domain and, on some Intel hosts, every HVM/PVH qube can reach. A one-line config change removes it; it was tested live with no regression. All gates in the reachable-hypercall table were checked live on the shipped binary.

Tree: Xen `RELEASE-4.19.6` (`54ee7c511a`) + `QubesOS/qubes-vmm-xen` `release4.3` `9a0e6ec` (80 patches, applied cleanly: `logs/02-apply-qubes-queue.log`), compared with `stable-4.19` `43da705865` and `staging` `fd1959f8f6` (12 Dec 2026).

## Ranked findings

| # | Severity | Component | Boundary crossed | Default / opt-in | Evidence tier | PoC result | Upstream |
|---|---|---|---|---|---|---|---|
| EXP-U26-01 | low, hardening (non-security) | `qubes-vmm-xen` `config`: `CONFIG_XENOPROF=y` (`common/xenoprof.c`, `arch/x86/oprofile/`, VMX passive-MSR hook) | none: effects stay in hypervisor bookkeeping | default build | live: shipped binary nested (KSM on) and bare-metal perf3bm (KSM off); patched build live, nested | PV domU gets a xenoprof buffer and the PMU-ownership flag (`rc=0`); PVH guest's `IA32_PERFEVTSEL4..7` reads handled by xenoprof on bare metal (`read-ok`, vs `#GP` without oprofile); with `CONFIG_XENOPROF=n` `xenoprof_op` is `-ENOSYS` and the XTF set plus stubdomain HVMs behave as on stock | tracker-only (code analysis, no user report); adds to advisory 45's existing `CONFIG_XENOPROF=n` advice |

Details: `finding-01/report.md`, proof `finding-01/poc/README.md`, patch `finding-01/patch/0001-config-disable-xenoprof.patch`, machine-readable `findings.json`.

## Facts confirmed first

| Fact | Evidence |
|---|---|
| The stubdomain of a Qubes HVM is a PV domain | source `tools/libs/light/libxl_dm.c:2314`, `:2326`; live on Qubes 4.3.2 (aws3 lab1): `sys-usb-dm` has `/libxl/3/type = pv`, `target = 2` (`sys-usb`, type `hvm`) (`facts/01-stubdomain-is-pv.txt`); same for `sys-net-dm` and `sys-usb-dm` in the private lab (`lab/17-regress-*/run.log`) |
| Build options on `release4.3` `9a0e6ec` (identical on `main` `9b0525df`) | `# CONFIG_PV32`, `# CONFIG_PV_LINEAR_PT`, `# CONFIG_SHADOW_PAGING`, `# CONFIG_XSM`, `# CONFIG_XEN_GUEST` (so no PV shim), `# CONFIG_KEXEC`, `# CONFIG_ARGO`, `# CONFIG_TRACEBUFFER`, `CONFIG_XENOPROF=y`, `CONFIG_COMPAT=y`, `CONFIG_GDBSX=y`, `debug=n` (`facts/02-build-config.txt`) |
| `emul-gate-op.c` and `shim.c` are not built | `pv/Makefile` (`obj-$(CONFIG_PV32)`, `obj-$(CONFIG_PV_SHIM)`); `pv_emulate_gate_op`, `compat_iret`, `compat_set_trap_table` absent from `xen-syms` |

## What a stubdomain can reach

`reachable-hypercalls.md` lists every entry of the PV64 column of `hypercall-defs.c` (44 hypercalls) with the dummy-XSM gate, the handler line, and what a stubdomain may do on itself and on its target, with a live table. In short: on itself it reaches the PV-only trap/callback/descriptor/debug-register/segment code, the PV MMU and PV grant mappings, and the non-privileged xenoprof sub-ops. On its target it can map frames (`mmu_update`/`update_va_mapping_otherdomain`, `XSM_TARGET`), map pirqs it already holds (`physdev_op`, `XSM_DM_PRIV`), set the target's e820, and use `dm_op`/`hvm_op`/the four DM domctls (other lanes). It can't use `mmuext_op` on an HVM/PVH target, can't name it as page-table owner (`-EOPNOTSUPP`), and can't touch dom0 or third domains. `mca`, `platform_op`, `sysctl`, `hypfs_op`, `console_io`, `xsm_op` and (with vPMU off) `xenpmu_op` are refused.

## Reviewed and clean

`covered-clean.md` (every file, the line ranges read, the guard that holds):

| Area | Files |
|---|---|
| PV entry files | `pv/{hypercall,callback,traps,iret,descriptor-tables,misc-hypercalls,domain,mm,emulate,emul-inv-op,ro-page-fault,grant_table}.c`, `pv/mm.h`, `pv/emulate.h`, `x86_64/entry.S` exit and bounce paths |
| PV MMU | `arch/x86/mm.c` 852-4984 and 6363-6674 (PTE validation, type machinery, `mod_l*_entry`, `mmuext_op`, `mmu_update`, `update_va_mapping*`, `arch_memory_op`, per-domain mappings), `x86_64/mm.c` `subarch_memory_op`, `common/page_alloc.c` `get_pg_owner` |
| physdev | `physdev.c` (all), `irq.c` permission paths (`create_irq`, `map_domain_pirq`, `unmap_domain_pirq`, `allocate_*_pirq`) |
| xenoprof | `common/xenoprof.c`, `compat/xenoprof.c`, `oprofile/{xenoprof,nmi_int,backtrace,op_model_ppro}.c` (athlon and p4 skimmed); XSA-313 fixes present |
| vMCE | `cpu/mcheck/vmce.c` (all), `mce.h` bank checks, Intel/AMD vMCE MSR helpers, `do_mca` gate, `mctelem.c` producers/consumers, `msr.c` dispatch |
| compat and dispatch | `common/multicall.c`, `common/compat/{multicall,domain,xlat}.c`, `common/event_2l.c`, `arch/x86/hypercall.c`, `arch/x86/hvm/hypercall.c`, `arch/x86/compat.c`, `x86_64/compat/mm.c` `compat_mmuext_op` |

Checked and not a finding: guest PTE software bits copied into Xen's LDT window (benign in 4.19.6-7: the window is always emptied before the teardown that frees `_PAGE_AVAIL0` pages; upstream hardening `staging` `1cc1f4d7a0`); `get_pg_owner` returning `DOMID_XEN`/`DOMID_IO` (refused later by `XSM_TARGET` or iomem checks). One source misreading was corrected by the live probe: a HAP target can't be an `mmu_update` page-table owner (`mm.c:4090-4092`, live `rc=-95`).

Upstream drift: 50 `staging` commits since June 2024 with `Fixes:`/XSA tags touch these files (`logs/07-staging-scope-fixes.tsv`); each was dry-run against the shipped tree (`logs/08-upstream-fix-presence.tsv`). The relevant missing ones are XSA-516, XSA-550, XSA-551 (tracked by EXP-U24), `f78ced6adbae` (in ledger s1), the sub-page MMIO pair (TCB C-01) and `1cc1f4d7a0` (above). The rest are present, belong to code Qubes doesn't build, or don't apply to 4.19.

## Live checks (shipped binary)

| Check | Result | Log |
|---|---|---|
| PV probe, 3 modes (no target / not my target / my target via `XEN_DOMCTL_set_target`) | all gates as in the table, `Test result: SUCCESS` x3 | `lab/13-pvprobe-final/run.log` |
| PV probe and HVM MSR probe on bare metal | `SUCCESS`; `num_events=8`; `IA32_PERFEVTSEL4..7` read-ok | `lab/15-perf3bm-baremetal.log` |
| XTF regression set (35 runs) | stock 30 SUCCESS, 2 SKIP, 2 ERROR, 1 no result; patched 31/2/1/1. XSA-296 needs 2 vCPUs (stock rerun on perf3bm: SUCCESS); XSA-255 needs grant v2 (disabled by Qubes); `debug-regs` stops at an `IA32_DEBUGCTL` read that 4.19 refuses for PV (also on bare metal) | `lab/17-regress-stock/run.log`, `lab/17-regress-patched/run.log`, `lab/19-perf3bm-xsa296-debugregs.log` |
| HVM qubes with stubdomains (sys-net, sys-usb) | boot and answer qrexec on stock and patched | same logs |

## Known, not repeated

XSA-516, XSA-548, XSA-550, XSA-551 (EXP-U24); advisory 45 patch `0003` (xenoprof printk); TCB C-01, C-02; XK-e2e2's vCPU time-area use-after-free behind `compat_vcpu_op`; advisory 37 S1B-01 (pt-irq domctls).

## Still open

- `arch/x86/msi.c` (MSI-X table handling behind `map_pirq`) was not line-reviewed; it is the largest piece of stubdomain-reachable code left without a record.
- The patched build's effect on the HVM MSR path was not run on bare metal (that needs a hypervisor swap and reboot on perf2bm/perf3bm). In the nested lab, oprofile doesn't initialise on the host CPU, so that path is absent on both builds there.
- The adversarial cross-check (Fable + Gemini) that EXP-RULES asks for before anything goes public was not run inside this lane (lanes can't start subagents). Only the tracker-only item would need it, if the orchestrator decides to publish it.

## Method and models

All review, tests and writing in this lane were done by `anthropic/claude-opus-5-5` (this session); no step was refused or rerun on another model. Lab hygiene: private lab `u26` on aws3, destroyed after use; throwaway XTF domains only; no change to any shared lab or to perf3bm's dom0 files.
