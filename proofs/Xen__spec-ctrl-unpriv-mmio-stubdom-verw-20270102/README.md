# Xen spec-ctrl=unpriv-mmio gives no VERW to device model stubdomains

Xen does not run VERW before entering the device model stubdomains of Qubes OS qubes with PCI devices, such as sys-net-dm and sys-usb-dm. An adversary who controls such a stubdomain can try to sample fill buffer data that other domains left on the same CPU (Intel MMIO Stale Data, [QSB-081](https://github.com/QubesOS/qubes-secpack/blob/55d65cccbb508c04a47452b98c6c710f2e298901/QSBs/qsb-081-2022.txt), XSA-404). The attack needs an Intel CPU that reports the MDS_NO, FB_CLEAR and RFDS_NO bits, plus Qubes' default `spec-ctrl=unpriv-mmio`. Qubes OS 4.3 with Xen 4.19.6-10 and Qubes OS 4.4 with Xen 4.22.1-1 both set that option. Emulated runs of Xen 4.19.6 observed the missing flag, and no data leak was shown.

## What breaks

Qubes OS enables `spec-ctrl=unpriv-mmio` in its Xen build configuration. Line 105 of the `config` file in qubes-vmm-xen sets it on the [4.3 release branch](https://github.com/QubesOS/qubes-vmm-xen/blob/bc267922e79e60d5e75827c02862807404a43011/config#L105) and on [`main`](https://github.com/QubesOS/qubes-vmm-xen/blob/2b5ce0da24613a60fce335a47cbf0f646e306769/config#L105). The option is Xen's mitigation for cross-domain leakage under XSA-404. On CPUs that enumerate FB_CLEAR, Xen then runs the VERW instruction on every return to a flagged domain, which clears the CPU's fill buffers.

Xen flags domains once, when it creates them. Its per-domain rule sets the VERW flag only if the domain was created with the IOMMU creation flag. libxl creates the device model stubdomain of an HVM qube as a PV domain without that flag. libxl then grants the stubdomain the PCI BARs of the guest's devices with `XEN_DOMCTL_iomem_permission`, and that call never touches the VERW flag. The stubdomain can map the BARs as uncached or write-combining memory, yet Xen enters it without VERW. By the same rule, the guest itself gets VERW, because it was created with the IOMMU flag.

A Rocket Lake host runs Qubes OS 4.3.2 with Xen 4.19.6-9. Its [boot log](../../proofs/QubesOS__qubes-vmm-xen__4.19.6-9-spec-ctrl/baremetal/host2-xen-4.19.6-9.txt#L11-L19) lists VERW in the "Other:" part of the Xen settings line, but not in the HVM or PV support lines. So the MMIO rule is the only reason Xen runs VERW there. Comet Lake, Ice Lake and Tiger Lake parts are expected to report the same bits, but only the Rocket Lake host was observed.

The other half of the option, the SRB lock, is a boot-time register setting that covers every domain. Only the VERW half has this gap.

## Where Xen decides

The links are permalinks at the release tags, and the numbers are line numbers. Master and staging (`c80235986e`, 31 December 2026) have the same code at other line numbers.

| Step (file) | Xen 4.19.6 | Xen 4.22.1 |
|---|---|---|
| Qubes sets the option (`config` of `release4.3` and of `main`) | [105](https://github.com/QubesOS/qubes-vmm-xen/blob/bc267922e79e60d5e75827c02862807404a43011/config#L105) | [105](https://github.com/QubesOS/qubes-vmm-xen/blob/2b5ce0da24613a60fce335a47cbf0f646e306769/config#L105) |
| The option and FB_CLEAR set `opt_verw_mmio` (`spec_ctrl.c`) | [2373-2374](https://github.com/xen-project/xen/blob/54ee7c511ae7f5cac195cce271564a1a339ae99a/xen/arch/x86/spec_ctrl.c#L2373-L2374) | [2310-2311](https://github.com/xen-project/xen/blob/fca4befacbcc427a9f123ca5135ae43f199883e8/xen/arch/x86/spec_ctrl.c#L2310-L2311) |
| Per-domain rule: VERW only if the IOMMU flag is set (`spec_ctrl.c`) | [1946-1951](https://github.com/xen-project/xen/blob/54ee7c511ae7f5cac195cce271564a1a339ae99a/xen/arch/x86/spec_ctrl.c#L1946-L1951) | [1879-1884](https://github.com/xen-project/xen/blob/fca4befacbcc427a9f123ca5135ae43f199883e8/xen/arch/x86/spec_ctrl.c#L1879-L1884) |
| The IOMMU test reads the creation flag and nothing else (`sched.h`) | [1200-1203](https://github.com/xen-project/xen/blob/54ee7c511ae7f5cac195cce271564a1a339ae99a/xen/include/xen/sched.h#L1200-L1203) | [1250-1253](https://github.com/xen-project/xen/blob/fca4befacbcc427a9f123ca5135ae43f199883e8/xen/include/xen/sched.h#L1250-L1253) |
| libxl creates the stubdomain as PV without the flag (`libxl_dm.c`, `libxl_create.c`) | [2317](https://github.com/xen-project/xen/blob/54ee7c511ae7f5cac195cce271564a1a339ae99a/tools/libs/light/libxl_dm.c#L2317), [674-675](https://github.com/xen-project/xen/blob/54ee7c511ae7f5cac195cce271564a1a339ae99a/tools/libs/light/libxl_create.c#L674-L675) | [2073](https://github.com/xen-project/xen/blob/fca4befacbcc427a9f123ca5135ae43f199883e8/tools/libs/light/libxl_dm.c#L2073), [630-631](https://github.com/xen-project/xen/blob/fca4befacbcc427a9f123ca5135ae43f199883e8/tools/libs/light/libxl_create.c#L630-L631) |
| libxl grants the BARs to the stubdomain (`libxl_pci.c`) | [1465-1466](https://github.com/xen-project/xen/blob/54ee7c511ae7f5cac195cce271564a1a339ae99a/tools/libs/light/libxl_pci.c#L1465-L1466) | [1358-1359](https://github.com/xen-project/xen/blob/fca4befacbcc427a9f123ca5135ae43f199883e8/tools/libs/light/libxl_pci.c#L1358-L1359) |
| The grant never sets the flag (`domctl.c`) | [405-413](https://github.com/xen-project/xen/blob/54ee7c511ae7f5cac195cce271564a1a339ae99a/xen/common/domctl.c#L405-L413) | [413-421](https://github.com/xen-project/xen/blob/fca4befacbcc427a9f123ca5135ae43f199883e8/xen/common/domctl.c#L413-L421) |
| The entry code skips VERW without the flag (`entry.S`) | [226](https://github.com/xen-project/xen/blob/54ee7c511ae7f5cac195cce271564a1a339ae99a/xen/arch/x86/x86_64/entry.S#L226), [241](https://github.com/xen-project/xen/blob/54ee7c511ae7f5cac195cce271564a1a339ae99a/xen/arch/x86/x86_64/entry.S#L241) | [261](https://github.com/xen-project/xen/blob/fca4befacbcc427a9f123ca5135ae43f199883e8/xen/arch/x86/x86_64/entry.S#L261), [276](https://github.com/xen-project/xen/blob/fca4befacbcc427a9f123ca5135ae43f199883e8/xen/arch/x86/x86_64/entry.S#L276) |
| The per-CPU copy is refreshed only by a full context switch (`domain.c`) | [2095-2125](https://github.com/xen-project/xen/blob/54ee7c511ae7f5cac195cce271564a1a339ae99a/xen/arch/x86/domain.c#L2095-L2125) | [2204-2234](https://github.com/xen-project/xen/blob/fca4befacbcc427a9f123ca5135ae43f199883e8/xen/arch/x86/domain.c#L2204-L2234) |

In all four trees a single function writes the per-domain flag, when the domain is created. The IOMMU check cannot see MMIO grants made later, and the range set of granted MMIO does not exist yet at that point.

## The candidate patch

[`0001-x86-spec-ctrl-Enable-VERW-for-domains-granted-MMIO-l.patch`](0001-x86-spec-ctrl-Enable-VERW-for-domains-granted-MMIO-l.patch) is one commit against Xen 4.19.6, with 54 lines added and 5 removed in five files. The same change was prepared for 4.22.1, master and staging, which differ only in context and line numbers.

`XEN_DOMCTL_iomem_permission` now calls an architecture hook, `arch_iomem_permit()`, with the domain's caps lock held, after the permission check and before the grant. On x86 the hook sets the VERW flag of the domain if `opt_verw_mmio` is on. The hook then sends an IPI to the CPUs in the domain's dirty mask. The handler sets the flag in the per-CPU copy on a CPU that runs a vCPU of the domain. The handler flushes a vCPU that sits lazily loaded on an idle CPU instead, so its next switch-in merges the flag. Arm, RISC-V and PPC get a no-op macro.

Setting only the domain flag is not enough for a running stubdomain, for example after a later PCI attach, because the per-CPU copy is refreshed only by a full context switch. A flag-only variant left CPU 1 at `0x4` in two control runs, for a running vCPU and for one that resumed lazily. The flag alone would do for a domain that has not run yet. That is the boot-time order in Qubes, because a Qubes patch ("libxl: add pcidevs to stubdomain earlier") grants the BARs before it unpauses the stubdomain.

The merge in `context_switch()` moves ahead of `local_irq_enable()`. An IPI is delivered only while interrupts are on, so the handler cannot run between the read of the domain flag and the store. The C helpers that the merge moves past do not use the outgoing flags. Interrupt and IST entry can read the per-CPU flags, and now see the merged value as soon as interrupts are on.

A revoke never clears the flag, because existing mappings survive a revoke. A revoke-only request and a grant refused by the permission check set nothing. If the later range insertion fails with `-ENOMEM`, the flag stays set although nothing was granted. That only costs extra VERW instructions, and it was not tested.

## What was checked

| Evidence | What it shows |
|---|---|
| [Bare-metal boot log](../../proofs/QubesOS__qubes-vmm-xen__4.19.6-9-spec-ctrl/baremetal/host2-xen-4.19.6-9.txt) of a Rocket Lake host (Qubes OS 4.3.2, Xen 4.19.6-9) | The CPU reports MDS_NO, FB_CLEAR and RFDS_NO. The built-in command line has `spec-ctrl=unpriv-mmio`. VERW appears under "Other:" only. |
| Source trace of Xen 4.19.6, 4.22.1, master and staging (`c80235986e`), libxl and the Qubes `config`, read on 2 January 2027 | Nothing sets the VERW flag after a domain is created. The stubdomain gets its BARs without the IOMMU flag. |
| [33 builds](logs/BUILD-SUMMARY.txt) with gcc 14.3.1 (cross gcc 14.2.1) and clang 19.1.7, `-Werror` on, all exit 0 without compiler warnings | 27 builds carry the patch (x86_64 release and debug, `PV=n`, `HVM=n`, arm64, riscv64, ppc64, and Qubes' own config with all 85 `release4.3` patches). 6 builds of the unmodified trees serve as controls. |
| [34 emulated boots](logs/RT-INDEX.txt) of Xen 4.19.6 in QEMU/TCG, 7 of them on the final patch | GDB reads the domain flag and the per-CPU flags before and after each grant, for running and idle-lazy vCPUs. |
| [Independent review](code-review.md) of the final trees, the builds and the logs, by a model of another family than the writer | Verdict PASS: locking, the IPI wait, the moved merge, the non-x86 stubs, and the logs. |

### How the emulated runs work

QEMU in TCG mode rejects the `arch-capabilities` CPUID bit, so Xen cannot enumerate FB_CLEAR there. The runs therefore add one test line to every hypervisor, stock or patched. The line sets `opt_verw_mmio` to true when `spec-ctrl=unpriv-mmio` is given. Nothing else in Xen was instrumented.

Xen 4.19.6 boots as `xen.efi` in QEMU 8.2.2 (q35, 2 CPUs, OVMF). An XTF test runs as PV dom0 and calls the domctls. GDB attaches with the hypervisor's debug info, breaks in `getdomaininfo()` and prints the domain flag and the per-CPU flag. Three tests cover the cases:

- `iomem-verw` creates three PV domains without the IOMMU flag and never starts them. It grants, revokes, and makes one grant that the permission check refuses.
- `iomem-verw-smp` keeps dom0's second vCPU spinning on CPU 1 and grants a range to dom0 itself.
- `iomem-verw-smp2` first takes that vCPU down, so CPU 1 idles with its state still loaded, then grants, then brings the vCPU back.

### Decisive lines

In the domain flag, `0x8` is VERW. The `0x40` bit is the BHB entry flag, which is set on these domains either way. In the per-CPU flag, `0x4` is the IST RSB bit, and `0xc` adds VERW to it.

| Probe | Stock Xen 4.19.6 | With the patch |
|---|---|---|
| Domain created without the IOMMU flag, before any grant | `scf=0x40` | `scf=0x40` |
| After the first grant of an MMIO range (VERW is bit `0x8`) | `scf=0x40` | `scf=0x48` |
| After a revoke-only request, or a grant the permission check refuses | `scf=0x40` | `scf=0x40` |
| Per-CPU flag on CPU 1 after the grant, with the vCPU running there | `0x4` | `0xc` |
| Per-CPU flag on CPU 1 after the vCPU resumes on a CPU that held its state lazily | `0x4` | `0xc` |

<details>
<summary>GDB lines as logged</summary>

The stock lines come from the control runs named in [`logs/RT-INDEX.txt`](logs/RT-INDEX.txt) (`rt-base-on`, `rt-smp-base`, `rt-smp2-base`). The flag-only variant is `rt-nopause-on`, `rt-smp-nopause` and `rt-smp2-nopause` there. The patched lines come from the linked `rt-v3-*` logs.

```text
# Domain flag. Stock (rt-base-on), the domain after its first grant:
GDB-HIT getdomaininfo d1 options=0x8 scf=0x40 verw_bit=0 opt_verw_mmio=1 | this-CPU cpu_info->scf=0x4 verw_bit=0
# Patched (logs/rt-v3-fix-on.gdb.log, lines 4 and 5), created and after its first grant:
GDB-HIT getdomaininfo d1 options=0x8 scf=0x40 verw_bit=0 opt_verw_mmio=1 | this-CPU cpu_info->scf=0x4 verw_bit=0
GDB-HIT getdomaininfo d1 options=0x8 scf=0x48 verw_bit=1 opt_verw_mmio=1 | this-CPU cpu_info->scf=0x4 verw_bit=0

# Running vCPU. Patched (logs/rt-v3-smp-fix.gdb.log, lines 4 and 5), before and after the grant:
GDB-HIT getdomaininfo d0 options=0x8 scf=0 verw_bit=0 opt_verw_mmio=1 | this-CPU cpu_info->scf=0x4 verw_bit=0 | CPU1 cpu_info->scf=0x4 verw_bit=0 v1.is_running=1 v1.dirty_cpu=1
GDB-HIT getdomaininfo d0 options=0x8 scf=0x8 verw_bit=1 opt_verw_mmio=1 | this-CPU cpu_info->scf=0xc verw_bit=1 | CPU1 cpu_info->scf=0xc verw_bit=1 v1.is_running=1 v1.dirty_cpu=1
# Stock (rt-smp-base), after the grant: CPU 1 stays at 0x4
GDB-HIT getdomaininfo d0 options=0x8 scf=0 verw_bit=0 opt_verw_mmio=1 | this-CPU cpu_info->scf=0x4 verw_bit=0 | CPU1 cpu_info->scf=0x4 verw_bit=0 v1.is_running=1 v1.dirty_cpu=1

# Idle-lazy vCPU. Patched (logs/rt-v3-smp2-fix.gdb.log, lines 5, 6 and 8): vCPU down on CPU 1, right after the grant (state flushed), after the vCPU resumes
GDB-HIT getdomaininfo d0 options=0x8 scf=0 verw_bit=0 opt_verw_mmio=1 | this-CPU cpu_info->scf=0x4 verw_bit=0 | CPU1 cpu_info->scf=0x4 verw_bit=0 v1.is_running=0 v1.dirty_cpu=1
GDB-HIT getdomaininfo d0 options=0x8 scf=0x8 verw_bit=1 opt_verw_mmio=1 | this-CPU cpu_info->scf=0xc verw_bit=1 | CPU1 cpu_info->scf=0x4 verw_bit=0 v1.is_running=0 v1.dirty_cpu=4294967295
GDB-HIT getdomaininfo d0 options=0x8 scf=0x8 verw_bit=1 opt_verw_mmio=1 | this-CPU cpu_info->scf=0xc verw_bit=1 | CPU1 cpu_info->scf=0xc verw_bit=1 v1.is_running=1 v1.dirty_cpu=1
# Stock (rt-smp2-base), after the vCPU resumes: CPU 1 stays at 0x4
GDB-HIT getdomaininfo d0 options=0x8 scf=0 verw_bit=0 opt_verw_mmio=1 | this-CPU cpu_info->scf=0x4 verw_bit=0 | CPU1 cpu_info->scf=0x4 verw_bit=0 v1.is_running=1 v1.dirty_cpu=1
```

</details>

## What was not tested

- Real hardware: the patch never ran on a CPU that enumerates FB_CLEAR. The VERW instruction itself was not seen executing, and no data leak was reproduced. The runs show the flag state only.
- A separately created, running stubdomain: the IPI paths ran on dom0's second vCPU, and the three domains of the first test were never started. A real stubdomain needs a guest image, a toolstack and a PCI device.
- Not tested or measured: HVM, PVH, Viridian and AMD/SVM, the toolstack path (`xl pci-attach`, `qvm-pci`), and the cost of VERW on every stubdomain entry.
- Two races are argued from the code and were not hit on purpose. They are the context-switch merge against the IPI, and the handler against the idle loop.
- Xen's own comment calls VERW a token effort when SMT is active ([`spec_ctrl.c:2368-2371`](https://github.com/xen-project/xen/blob/54ee7c511ae7f5cac195cce271564a1a339ae99a/xen/arch/x86/spec_ctrl.c#L2368-L2371)). So the patch covers the sequential case, where domains run one after another on the same CPU thread.

## Files

| File | Content |
|---|---|
| [`0001-x86-spec-ctrl-Enable-VERW-for-domains-granted-MMIO-l.patch`](0001-x86-spec-ctrl-Enable-VERW-for-domains-granted-MMIO-l.patch) | The candidate patch against Xen 4.19.6, without a Signed-off-by line. |
| [`code-review.md`](code-review.md) | The independent review of the final trees, with verdict PASS. |
| [`logs/RT-INDEX.txt`](logs/RT-INDEX.txt) | Index of the 34 emulated boots: hypervisor, test, option and purpose of each. |
| [`logs/rt-v3-fix-on.gdb.log`](logs/rt-v3-fix-on.gdb.log) | GDB output of the domain flag test on the final patch. |
| [`logs/rt-v3-smp-fix.gdb.log`](logs/rt-v3-smp-fix.gdb.log) | GDB output with a vCPU running on CPU 1. |
| [`logs/rt-v3-smp2-fix.gdb.log`](logs/rt-v3-smp2-fix.gdb.log) | GDB output with a vCPU idle-lazy on CPU 1. |
| [`logs/BUILD-SUMMARY.txt`](logs/BUILD-SUMMARY.txt) | Table of the 33 builds. |
| [Bare-metal boot log](../../proofs/QubesOS__qubes-vmm-xen__4.19.6-9-spec-ctrl/baremetal/host2-xen-4.19.6-9.txt) | The existing Rocket Lake boot log of Xen 4.19.6-9. |

<details>
<summary>Models used</summary>

| Step | Model |
|---|---|
| Patch, commit message, build and boot harness, runs and fix report | Claude Sonnet 5.5. Its first message, which made a plan and read the audit verdict and lane layout, ran on Claude Sonnet 5.6 before an automatic provider fallback. |
| Review of the first version | GPT-6.3 Astra. The verdict was to block, and the findings were fixed. |
| Review of the second version | Gemini 4 Neon. The verdict was to block, and the findings were fixed. |
| Review of the third version | GPT-6.3 Astra. The verdict was to block on a missing prototype and on wording, and both were fixed. The provider's classifier refused the first attempt, so it was repeated. |
| Removal-only review of the exact final trees | Gemini 4 Carbon. The verdict was to ship. |
| Independent review of the final trees, builds and logs | GPT-6.3 Astra. The verdict was PASS. |
| This page, the Qubes issue and the mail to Xen | Claude Sonnet 5.5. Its first message, which made a plan and read the ground-truth files and style guides, ran on Claude Sonnet 5.6 before an automatic provider fallback. |
| Prose review of this page, the Qubes issue and the mail to Xen | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`). The verdict was changes needed, and the findings were fixed. |

</details>

Written with AI assistance: AI models traced the bug and wrote the patch, the emulated tests and this page, other AI models reviewed the patch, and nothing was checked by hand.
