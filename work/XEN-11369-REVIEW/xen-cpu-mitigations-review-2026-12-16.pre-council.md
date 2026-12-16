# Audit notes: past CPU side-channel attacks behind the four Xen defaults in qubes-issues#11369, 16 December 2026

None of the four Xen defaults questioned in [QubesOS/qubes-issues#11369][i11369] corresponds to an attack that researchers have shown between VMs on a setup like Qubes OS's, with SMT off and current microcode. Turning lock hardening on, separating the E-core clusters of hybrid Intel CPUs, or fixing the CPU clock would stop no published attack. Eager FPU switching stays the one default change worth making. It is hardening that Linux adopted in 2016 and that Xen 4.22 made the only mode. With `smt=off`, Xen's per-hardware defaults and the microcode shipped through dom0 updates, Qubes OS blocks every cross-domain CPU attack in the public Xen record on a CPU that still receives microcode.

The residual risk sits elsewhere. CPUs past their vendor's microcode support get no fix. Shared caches and clocks have no vendor mitigation, and they matter mainly against crypto code that leaks through its memory accesses or its power draw. Cooperative covert channels stay possible. And two to four new hardware bugs arrive each year.

This page answers a question from our status room of 16 December 2026. Which past attacks concern the areas where the mitigations are off? What risk do they pose now and later? How much of what Qubes OS already does against CPU attacks works? The page reviews the public record and adds no new measurement, only one read-only check of a running host. Each attack appears with its references and with what it needed and showed. There are no attack mechanics.

## What was audited

[QubesOS/qubes-issues#11369][i11369] found four Xen defaults that leave a shared CPU resource open between qubes on Qubes OS 4.3.2 with Xen 4.19.6. The issue measured them on an Intel Xeon E-2386G ([re-check record][re], [earlier audit notes][u57]).

| Area | Xen default in 4.19.6 | What the issue measured |
|---|---|---|
| Lazy FPU switching | lazy on AMD, on Intel CPUs outside family 6 and on some Atom and Knights models; eager elsewhere (`spec-ctrl=eager-fpu`) | with lazy switching forced, a qube sees whether the previous qube on the core used AVX registers: 64 of 64 bits at 20 bit/s between cooperating qubes; nothing with eager switching |
| E-core cluster L2 cache | Xen reads CPU topology from CPUID leaf 0xB only, so `smt=off` doesn't keep two qubes off one E-core cluster | source review only; no hybrid CPU was available |
| Lock hardening (XSA-453) | compiled in, off (`spec-ctrl=lock-harden`) | cost inconclusive |
| CPU clock (HWP) | Qubes enables HWP by default; Xen upstream doesn't | 5 bit/s between cooperating qubes on different cores; a fixed `desired:35` closed it in one test |

For each area this review collected the published attacks that the mitigation addresses. The sources were the Xen security advisories from XSA-254 to XSA-552, the Qubes Security Bulletins from QSB-041 to QSB-123, the vendors' advisories and the papers. Each attack was then judged against the Qubes OS defaults. Those are SMT off and microcode loading from the installer's command line, the unprivileged-MMIO setting built into the Qubes Xen, the hardware-driven defaults of Xen 4.19.6 itself, and the microcode packages.

## How

The sources were read, not run. They were the advisories, the Xen 4.19 command-line documentation and its speculation-control code, the Xen support matrix, the Qubes packaging, the Qubes data-leaks page and the papers. "Shown" below means a published demonstration by named researchers on a named setup. "Theoretical" means nobody has published one. One set of read-only checks on a bare-metal Qubes OS 4.3.2 host confirms the defaults as they run; it is under "Live check".

## Findings

| # | Area | Attack shown between VMs? | Blocked by Qubes OS defaults? | Residual risk |
|---|---|---|---|---|
| 1 | Lazy FPU switching | yes: LazyFP, 2018, on Intel Core CPUs | yes on those CPUs (eager since 2018); lazy stays on AMD and a few Intel parts that the vendor says aren't affected | an activity signal between qubes, no register contents; eager by default removes it at no cost measured |
| 2 | E-core cluster L2 | no attack specific to the cluster; cache attacks across VMs on Xen shown in 2012 to 2015 | no, and the last-level cache is shared on every CPU anyway | a faster shared cache level; practical only against software that leaks through its memory access pattern |
| 3 | Lock hardening | no: GhostRace was shown against Linux only | not applicable; Xen has no known vulnerable code | theoretical |
| 4 | CPU clock | no: Hertzbleed is a timing attack on secret-dependent power draw; PLATYPUS was blocked in 2020 | partly: no power counters for qubes, no SMT; the clock residue stays | a cooperative covert channel, and slow sniffing of code whose power draw depends on its secrets |

## Finding 1: lazy FPU switching

The attack this mitigation addresses is LazyFP ([CVE-2018-3665][lazyfp], [XSA-267][xsa267], [QSB-041][qsb041], June 2018), by Stecklina and Prescher. On CPUs that speculate past the "device not available" exception, a process or VM could read the floating-point and vector register contents left by the previous owner of the core. The Xen advisory states that an attacker can read "x87/MMX/SSE/AVX/AVX-512 register state belonging to another vCPU previously scheduled on the same processor", including another guest's. It names only Intel Core CPUs from Nehalem on as potentially affected. Atom, Knights and AMD "are not known to be affected". Xen's fix was eager switching on affected hardware, which Qubes shipped the same day in QSB-041.

So on the hardware where the content leak was shown, Qubes OS has switched eagerly since 2018. Where Xen 4.19.6 still switches lazily (AMD, and the parts Xen lists as not speculating past the exception), no register-content leak has been published, and the vendor says the CPUs aren't affected. What the issue measured there is an activity signal: a qube learns whether the qube before it on the core used AVX registers. That was measured on an Intel Xeon with lazy switching forced. AMD hardware wasn't measured.

Later register-file bugs show why the switch mode isn't the fix for hardware sampling:

- Zenbleed ([XSA-433][xsa433], AMD Zen 2, 2023) was fixed by microcode. Xen's own workaround turned out inverted in 4.19.4 and later ([XSA-515][xsa515], October 2026).
- Gather Data Sampling ([XSA-435][xsa435], Intel, 2023) is mitigated by Xen's `gds-mit` default and microcode.
- Register File Data Sampling ([XSA-452][xsa452], 2024) affects Intel Atom cores, including the E-cores of 12th and 13th gen hybrids, and is mitigated by VERW scrubbing.
- Floating Point Divider State Sampling ([XSA-488][xsa488], AMD Zen 1, April 2026) has a microcode fix only.

Eager switching closes the one window Xen itself creates, stale state left loaded across a switch, and nothing else. Linux removed lazy mode in 2016 and Xen 4.22 has none, so `eager-fpu=1` on R4.3 follows upstream. The issue measured no cost on the Xeon. No AMD number exists.

## Finding 2: the shared L2 of E-core clusters

No published attack targets the shared L2 of an E-core cluster, and one search found none. The risk is inferred from the cache-attack literature. Cache attacks between VMs on Xen were shown in 2012. Zhang, Juels, Reiter and Ristenpart ([CCS 2012][zhang]) extracted an ElGamal private key from libgcrypt 1.5.0 in a victim VM on Xen with SMT off. Their attacker VM time-shared one core with the victim and probed the L1 instruction cache, over several hours of collection. Cross-core attacks through the last-level cache across VMs followed in 2014 and 2015: Irazoqui, Inci, Eisenbarth and Sunar, "Fine grain cross-VM attacks on Xen and VMware", then Irazoqui, Eisenbarth and Sunar ([IEEE S&P 2015][ssa]) and Liu, Yarom, Ge, Heiser and Lee (IEEE S&P 2015). All of them worked against crypto code that wasn't constant-time, and the libraries fixed that. Against constant-time code the same channels show that a qube is busy, not what it computes. Interconnect contention on server Intel CPUs ([Paccagnella, Luo and Fletcher, USENIX Security 2022][mesh]) showed that separating cores doesn't end cross-core channels either.

Every CPU shares its last-level cache between all cores, and the [Qubes data-leaks page][leaks] names the CPU cache as a covert channel Qubes can't prevent. The E-core cluster L2 is a smaller and faster shared level of the same kind between four cores, not a new class. `smt=off` doesn't address it. On hybrid parts without Hyper-Threading (Lunar Lake, Arrow Lake outside the U series) it turns off nothing. Keeping chosen qubes off a shared cluster today takes CPU pools or pinning in Xen, which is supported and done by hand with `xl`. [qubes-issues#9854][i9854] is the open request for pinning management. Topology from CPUID leaf 0x1F, which would let the scheduler see clusters, isn't in Xen.

## Finding 3: lock hardening

GhostRace ([CVE-2024-2193][ghostrace], Ragab, Mambretti, Kurmus and Giuffrida, [USENIX Security 2024][ghostrace-paper]) showed that synchronisation primitives can be bypassed on speculative paths. The demonstration ran against the Linux kernel from an unprivileged process on the same system. It leaked kernel memory at 12 KB/s once the kernel's address layout was known, and it widened the race window by storming the victim core with interrupts (CVE-2024-26602). [XSA-453][xsa453] says Xen "does not have any known gadgets vulnerable to GhostRace". It adds that "even with the vulnerable instance found in Linux, the researchers had to insert an artificial syscall". The new `LOCK_HARDEN` mechanism is off by default "owing to the uncertainty of there being a vulnerability under Xen, and uncertainty over the performance impact". Linux adopted interrupt rate limiting and declined the generic serialisation, which the paper measured at about 5% on LMBench. Nothing published since March 2024 found a Xen gadget. Turning `spec-ctrl=lock-harden` on would stop no attack that was shown. Its cost in Xen is unmeasured, since the issue's runs couldn't separate it from differences between boots.

## Finding 4: the CPU clock

The 5 bit/s channel in the issue is a cooperative covert channel between two qubes. The [data-leaks page][leaks] describes that as the kind of intentional leak Qubes can't prevent. The non-cooperative form of the same physical effect is Hertzbleed ([CVE-2022-24436][hertz-intel] for Intel, [CVE-2022-23823][hertz-amd] for AMD; Wang, Paccagnella, He, Shacham, Fletcher and Kohlbrenner, [USENIX Security 2022][hertz]). A victim whose power draw depends on its secrets changes its own clock and so its timing, which an observer measures, even remotely. The paper's point is that code written to be constant-time can still leak this way. The authors extracted keys from a scheme since broken by other means. Intel says all its processors are affected. The authors confirmed 8th to 11th gen Core and AMD Zen 2 and 3. Neither vendor issued microcode. Both published guidance for crypto developers. Disabling frequency boost stops the channel at a cost the authors call very significant. A 2025 follow-up on hertzbleed.com reports faster variants on modern Intel that work without frequency leakage.

Two related attacks are already blocked. PLATYPUS ([XSA-351][xsa351], [QSB-061][qsb061], 2020) read platform power counters from a guest and leaked AES keys. Xen removed guest access to the Intel and AMD energy interfaces. Collide+Power ([CVE-2023-20583][collide], Kogler et al., USENIX Security 2023) leaks 4.82 bit/h in its practical variant. That variant needs a sibling hyperthread and a power readout. Qubes turns SMT off and the readout is gone. The remaining throttling-based variant runs at "more than a year per bit" in the paper.

## What Qubes OS already does, and how much of it works

`smt=off` is set by the installer and re-applied by the Xen package since [QSB-043][qsb043] (2018). It removes every channel that needs a sibling thread. Those are the cross-thread cases of L1TF ([XSA-273][xsa273]), of MDS and TSX Asynchronous Abort ([XSA-297][xsa297], [XSA-305][xsa305]), of Gather Data Sampling ([XSA-435][xsa435]) and of the Zen 1 divider leak ([XSA-439][xsa439]), plus Collide+Power, PortSmash (CVE-2018-5407) and TLBleed. It halves the logical CPUs the system sees. It leaves open everything that stays on one thread across a switch, such as lazy FPU state, cache contents, and data-sampling bugs like MDS, Zenbleed and the Transient Scheduler Attacks. It also leaves open everything shared across cores: last-level cache, interconnect, cluster L2, clock and power.

Xen 4.19.6 chooses the rest per hardware and microcode:

- VERW scrubbing at privilege transitions, for MDS, TAA, RFDS and the MMIO stale-data bugs.
- An IBPB on every vCPU context switch. [XSA-479][xsa479] of January 2026 fixed a case where it was skipped.
- An IBPB on entry to Xen on AMD CPUs with Branch Type Confusion or Speculative Return Stack Overflow ([XSA-407][xsa407], [XSA-434][xsa434]).
- Branch History clearing on Intel CPUs with BHI ([XSA-456][xsa456]).
- Eager FPU switching on CPUs that speculate past the exception.
- An L1D flush on every VM entry on L1TF hardware.
- Branch hardening, the Special Register Buffer lock ([XSA-320][xsa320]), the GDS and DIV mitigations, and TSX off on TAA hardware.

The Qubes build adds `spec-ctrl=unpriv-mmio`, because sys-net and sys-usb hold devices ([XSA-404][xsa404], [QSB-081][qsb081]). Xen leaves off lock hardening, SSBD and PSFD (left to guests), and the entry-time IBPB and BHB clearing for dom0, "for performance reasons" in Xen's own words.

Microcode comes through dom0 updates and Xen loads it at boot. It carries every fix that is microcode-only:

- The Transient Scheduler Attacks ([XSA-471][xsa471], [XSA-525][xsa525]).
- Floating Point Divider State Sampling ([XSA-488][xsa488]) and the AMD opcode-cache bug ([XSA-490][xsa490]).
- Branch Privilege Injection and Indirect Target Selection ([QSB-107][qsb107]).
- The 2026 Intel firmware advisories ([QSB-114][qsb114], [QSB-117][qsb117]).
- Zenbleed.

Qubes's bulletins came out within three days of the Xen advisories. QSB-108 came with XSA-471 and QSB-123 with XSA-525 the same day, QSB-112 the day after XSA-488, and QSB-107 three days after XSA-469.

Two design properties help as well. Qubes doesn't deduplicate memory between qubes, so the cache attacks that need shared pages don't apply across qubes. Only the variants that need no sharing do. And since XSA-351 qubes can't read power counters, nor performance counters by default.

Against the public record of cross-domain CPU attacks on Xen, this set blocks every attack that was shown, on a CPU that still receives microcode. The residual risk:

- CPUs past their vendor's microcode support. [QSB-107][qsb107] notes that Intel assesses whether a bug affects a model only while that model still receives microcode. It adds that researchers saw Branch Privilege Injection as far back as 7th gen Core. [QSB-108][qsb108] notes that AMD's server microcode came later than the client one. [QSB-117][qsb117] notes a withdrawn Meteor Lake update.
- Channels no vendor mitigates: shared caches, interconnects, clock and power. Their practical use in public was against crypto code that leaked through its memory accesses, which the libraries fixed, or through its power draw, which Hertzbleed showed classic constant-time code doesn't rule out. Against other software they show activity.
- Cooperative covert channels between compromised qubes, which Qubes documents as unpreventable.
- New hardware bugs at two to four a year. 2023 to 2026 brought Zenbleed, SRSO, GDS, DIV, RFDS, native BHI, ITS, TSA, FP divider sampling, the opcode cache bug and TSA-Fill. Each was fixed by microcode plus small Xen changes. Vendor statements get revised: AMD said Zen 5 wasn't affected by TSA and corrected that in November 2026 ([XSA-525][xsa525], [QSB-123][qsb123]). None of these needed any of the four options in the issue.

## Options beyond the defaults, with their cost

| Option | Adds | Leaves open | Cost | Status |
|---|---|---|---|---|
| `spec-ctrl=eager-fpu=1` on R4.3 | removes the stale-state window on AMD and the other lazy parts | hardware register sampling (microcode) | none measured on the Xeon; AMD unmeasured | the issue's proposal; Xen 4.22 is eager-only |
| `spec-ctrl=lock-harden` | speculation barriers in Xen's lock regions | gadgets outside locks; nothing shown | unmeasured in Xen; Linux analogue about 5% | off by default per [XSA-453][xsa453] |
| `spec-ctrl=ibpb-entry` and `bhb-entry` for dom0 | closes dom0's exclusion on BTC, SRSO and BHI hardware | not a cross-qube issue | "a large overhead" on non-SRSO hardware ([XSA-479][xsa479]) | documented opt-in |
| CPU pools or pinning for sensitive qubes | dedicated cores, or one pool per E-core cluster: no same-core time-sharing and no cluster-L2 sharing for them; XSA-267's own advice | last-level cache, interconnect, clock, power | the pooled cores are lost to everyone else; no Qubes tooling ([#9854][i9854]) | supported in Xen (`xl cpupool-*`, `xl vcpu-pin`) |
| Core scheduling `sched-gran=core` | lets SMT stay on without two guests on one core at once | same-core leakage within a domain and from Xen; no cluster granularity exists; nothing to gain with SMT off | build times in Gross's 2019 series: about the same alone, mixed with another guest | experimental in Xen ([support matrix][support]) |
| Intel cache allocation (CAT) | partitions the L3, and the L2 on some Atom parts | interconnect, clock, DRAM; L2 CAT on hybrid E-cores unknown | smaller cache for every qube | tech preview in Xen |
| Cache flush on every context switch | would remove cache residue between time-sliced qubes | cross-core channels | no such Xen option; cost unmeasured | not available |
| Fixed CPU frequency or boost off | closed the clock channel in one test | throttling at power limits | loss of turbo, called very significant by the Hertzbleed authors; power unmeasured | `xenpm set-cpufreq-cppc desired:N` |
| Hardware choice | a CPU still in microcode support; expect "not affected" lists to change; hybrid parts share L2 per cluster and some have no SMT; AMD parts switch FPU lazily in R4.3 | future bugs | none at run time | guidance only |
| Constant-time software in qubes | the fix every cache, clock and power paper points to | cooperative channels | none | up to the software |

## Live check on a bare-metal Qubes host

One bare-metal Qubes OS 4.3.2 host was read on 16 December 2026 at 17:12 UTC, with read-only commands only.

| Item | Value |
|---|---|
| CPU | Intel Xeon E-2386G, 6 cores, `threads_per_core : 1` |
| Xen | `xen-hypervisor-4.19.6-7` |
| Microcode | revision `0x66`, from `microcode_ctl-2.1.20261110-58.qubes1` |
| Kernel (dom0 and qube) | `6.18.66-2.qubes.fc41` |
| Command line | `smt=off ucode=scan` from the installer; `ept=exec-sp spec-ctrl=unpriv-mmio` built in |
| KSM in dom0 | off |
| Boot id | `7824a2b8-eb42-41a8-83e8-a7c58072aefd` |

Xen's own summary at boot:

```text
(XEN) Speculative mitigation facilities:
(XEN)   Hardware hints: RDCL_NO EIBRS SKIP_L1DFL MDS_NO SBDR_SSDP_NO FB_CLEAR RFDS_NO
(XEN)   Hardware features: IBPB IBRS STIBP SSBD PSFD L1D_FLUSH MD_CLEAR GDS_CTRL
(XEN)   Xen settings: BTI-Thunk: JMP, BHB-Seq: SHORT, SPEC_CTRL: IBRS+ STIBP+ SSBD- PSFD-, Other: IBPB-ctxt VERW BRANCH_HARDEN
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU BHB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL EAGER_FPU BHB-entry
(XEN)   PV L1TF shadowing: Dom0 disabled, DomU disabled
```

This confirms the defaults as read from the packaging. SMT is off. Eager FPU switching is on for HVM and PV guests, because this is an Intel Core part where Xen defaults to eager. The context-switch IBPB, VERW scrubbing and branch hardening are on. Lock hardening is absent. The hardware reports itself not affected by MDS, RFDS, Meltdown and the MMIO stale-data bugs, and the GDS control is present.

The kernel's vulnerability files read the same in dom0 and in a running PVH qube, line for line. They report `Not affected` for gather_data_sampling, l1tf, mds, meltdown, reg_file_data_sampling, spec_rstack_overflow, srbds, tsa, tsx_async_abort and vmscape. They report a mitigation in place for retbleed, mmio_stale_data, indirect_target_selection and spectre_v2. The qube sees what dom0 sees because Xen passes it the same CPUID bits.

This host can't show the lazy FPU case, which needs AMD or one of the Atom and Knights parts Xen lists. It has no E-core clusters. It ran no `lock-harden` test.

## Not covered

- AMD hardware measurements for the lazy FPU item, and any measurement on a hybrid Intel CPU.
- The cost of `lock-harden`, of cache flushing on context switch, or of a fixed frequency in Xen. None has a published number.
- Attacks on a qube's own kernel from its own processes, and attacks through passed-through devices. This review is about leaks between qubes through the CPU.

[i11369]: https://github.com/QubesOS/qubes-issues/issues/11369
[i9854]: https://github.com/QubesOS/qubes-issues/issues/9854
[re]: ../../proofs/QubesOS__qubes-issues__11369-recheck/README.md
[u57]: exp-u57-2026-12-15.md
[leaks]: https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html
[support]: https://github.com/xen-project/xen/blob/stable-4.19/SUPPORT.md
[lazyfp]: https://arxiv.org/abs/1806.07480
[xsa267]: https://xenbits.xen.org/xsa/advisory-267.html
[xsa273]: https://xenbits.xen.org/xsa/advisory-273.html
[xsa297]: https://xenbits.xen.org/xsa/advisory-297.html
[xsa305]: https://xenbits.xen.org/xsa/advisory-305.html
[xsa320]: https://xenbits.xen.org/xsa/advisory-320.html
[xsa351]: https://xenbits.xen.org/xsa/advisory-351.html
[xsa404]: https://xenbits.xen.org/xsa/advisory-404.html
[xsa407]: https://xenbits.xen.org/xsa/advisory-407.html
[xsa433]: https://xenbits.xen.org/xsa/advisory-433.html
[xsa434]: https://xenbits.xen.org/xsa/advisory-434.html
[xsa435]: https://xenbits.xen.org/xsa/advisory-435.html
[xsa439]: https://xenbits.xen.org/xsa/advisory-439.html
[xsa452]: https://xenbits.xen.org/xsa/advisory-452.html
[xsa453]: https://xenbits.xen.org/xsa/advisory-453.html
[xsa456]: https://xenbits.xen.org/xsa/advisory-456.html
[xsa471]: https://xenbits.xen.org/xsa/advisory-471.html
[xsa479]: https://xenbits.xen.org/xsa/advisory-479.html
[xsa488]: https://xenbits.xen.org/xsa/advisory-488.html
[xsa490]: https://xenbits.xen.org/xsa/advisory-490.html
[xsa515]: https://xenbits.xen.org/xsa/advisory-515.html
[xsa525]: https://xenbits.xen.org/xsa/advisory-525.html
[qsb041]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-041-2018.txt
[qsb043]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-043-2018.txt
[qsb061]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-061-2020.txt
[qsb081]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-081-2022.txt
[qsb107]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-107-2025.txt
[qsb108]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-108-2025.txt
[qsb114]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-114-2026.txt
[qsb117]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-117-2026.txt
[qsb123]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-123-2026.txt
[zhang]: https://dl.acm.org/doi/10.1145/2382196.2382230
[ssa]: https://doi.org/10.1109/SP.2015.42
[mesh]: https://www.cs.cmu.edu/~rpaccagn/papers/dont-mesh-around-usenix2022.pdf
[ghostrace]: https://www.vusec.net/projects/ghostrace/
[ghostrace-paper]: https://www.usenix.org/conference/usenixsecurity24/presentation/ragab
[hertz]: https://www.hertzbleed.com/
[hertz-intel]: https://www.intel.com/content/www/us/en/security-center/advisory/intel-sa-00698.html
[hertz-amd]: https://www.amd.com/en/resources/product-security/bulletin/amd-sb-1038.html
[collide]: https://collidepower.com/

Models used: review of the public record and this page by Claude Fable 5.1.

Written with AI assistance.
