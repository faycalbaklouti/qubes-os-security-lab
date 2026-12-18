# Audit notes: past CPU side-channel attacks behind the Xen defaults in qubes-issues#11369, 16 and 17 December 2026

None of the four Xen defaults questioned in [QubesOS/qubes-issues#11369][i11369] corresponds to an attack that researchers have shown between VMs on a setup like Qubes OS's, with SMT off and current microcode. Turning lock hardening on, separating the E-core clusters of hybrid Intel CPUs, or fixing the CPU clock would stop no published attack. Eager FPU switching stays the one default change worth making, as [our comment on the issue][c16] recommends. Linux adopted this hardening in 2016 on all x86 CPUs, including AMD. Xen 4.22 made it mandatory. Its cost on AMD, where the Qubes default would change, was unmeasured when this review was written. A later run on a bare-metal AMD Zen 5 host found no load slower beyond the spread between boots ([cost record][amd-cost]). With `smt=off`, Xen's per-hardware defaults and the microcode shipped through dom0 updates, Qubes OS blocks every cross-domain CPU attack that has a Xen security advisory, on a CPU that still receives microcode. The cache and clock channels, which have no advisory and no vendor fix, remain.

CPUs past their vendor's microcode support get no fix. Shared caches and clocks have no vendor mitigation, and they matter mainly against crypto code that leaks through its memory accesses or its power draw. Cooperative covert channels stay possible. And two to four new hardware bugs arrive each year.

## What is off by default, and what still protects you

Qubes OS 4.3.2 ships Xen 4.19.6 with some speculation mitigations off or enabled only on certain CPUs. `smt=off` already removes every attack that needs a sibling thread on the same core. Most rows concern state that survives a switch or is shared across cores, neither of which `smt=off` protects.

| Off by default | Past attacks | Already stopped | Risk left |
|---|---|---|---|
| Eager FPU switching on AMD and some Intel parts (`spec-ctrl=eager-fpu`) | LazyFP (2018) read another VM's FPU and vector registers on Intel Core CPUs | eager switching on the CPUs LazyFP affects; no register leak published for the others | a qube sees whether the qube before it on its core used AVX (shown with a spoofed and a real AMD CPU); `eager-fpu=1` removes it ([advisory 77][adv77]) |
| Lock hardening (`spec-ctrl=lock-harden`) | GhostRace (2024), shown against Linux only | Xen has no known vulnerable code ([XSA-453][xsa453]) | theoretical; the cost in Xen is unmeasured |
| AMD CPUs with Branch Type Confusion or SRSO: a predictor flush when dom0 hands over a core (`spec-ctrl=ibpb`) | Spectre v2, Branch Type Confusion ([XSA-407][xsa407]) and SRSO ([XSA-434][xsa434]) | Xen flushes on each entry from a qube, covering qube-to-qube switches; dom0 is left out for performance | a qube may learn something about code dom0 ran; no attack shown; [WORKAROUNDS 15.1][wa151] |
| The long branch-history clearing sequence (`spec-ctrl=bhb-seq=long`), and clearing on entry from dom0 | Branch History Injection ([XSA-456][xsa456], 2024) | Xen uses the hardware control `BHI_DIS_S` where the microcode offers it, and otherwise the short sequence on every entry from a qube | where the control is missing, only the short sequence; no attack shown; [WORKAROUNDS 15.2][wa152] |
| Store-bypass controls in Xen (`SSBD`, `PSFD`) | Speculative Store Bypass (2018, [XSA-263][xsa263]) | Xen found no vulnerable code in itself and no viable leak between non-cooperating guests; each qube's kernel can turn the control on for its own processes | leaks between processes inside one qube, which that qube's kernel handles |
| Keeping qubes apart on the E-core clusters of hybrid Intel CPUs (Xen reads only CPUID leaf 0xB) | cross-VM cache attacks on Xen in 2012 to 2015, none on a cluster L2 | nothing specific; all cores share the last-level cache anyway | a faster shared cache, a risk mainly for software that leaks through its memory accesses; CPU pools keep chosen qubes apart ([WORKAROUNDS 14.2][wa142]) |
| A fixed CPU clock (Qubes turns HWP on, so the clock follows the load) | Hertzbleed (2022) and its 2025 follow-up; PLATYPUS (2020) read power counters | no power counters for qubes ([XSA-351][xsa351]); `smt=off` removes the practical variant of Collide+Power | a 5 bit/s covert channel between cooperating qubes, and slow sniffing of code whose power draw depends on its secrets |

Qubes OS builds Xen with `ept=exec-sp`, disabling protection against [XSA-304][xsa304]: a machine-check hang, not a side channel, that a qube's kernel can trigger on affected Intel CPUs. Qubes commit 81eb611 says "DoS attacks are much less severe in Qubes threat model" ([notes][lit]).

Microcode and small Xen changes fixed every new hardware bug since 2023 without any of the four options in the issue. The lasting risks are CPUs that no longer get microcode, and the caches and clocks that no vendor mitigates ([What Qubes OS blocks and what remains](#what-qubes-os-blocks-and-what-remains)).

## What was audited

[QubesOS/qubes-issues#11369][i11369] found four Xen defaults that leave a shared CPU resource open between qubes on Qubes OS 4.3.2 with Xen 4.19.6. The issue measured them on an Intel Xeon E-2386G ([re-check record][re], [earlier audit notes][u57]).

| Area | Xen default in 4.19.6 | What the issue measured |
|---|---|---|
| Lazy FPU switching | lazy on AMD, on Intel CPUs outside family 6 and on some Atom and Knights models; eager elsewhere (`spec-ctrl=eager-fpu`) | with lazy switching forced, a qube sees whether the previous qube on the core used AVX registers: 64 of 64 bits at 20 bit/s between cooperating qubes; nothing with eager switching |
| E-core cluster L2 cache | Xen reads CPU topology from CPUID leaf 0xB only, so `smt=off` doesn't keep two qubes off one E-core cluster | source review only; no hybrid CPU was available |
| Lock hardening (XSA-453) | compiled in, off (`spec-ctrl=lock-harden`) | cost inconclusive |
| CPU clock (HWP) | Qubes enables HWP by default; Xen upstream doesn't | 5 bit/s between cooperating qubes on different cores; a fixed `desired:35` closed it in one test |

The sources were the Xen security advisories from XSA-254 to XSA-552, the Qubes Security Bulletins from QSB-041 to QSB-123, the vendors' advisories and the papers. The review compared each attack with the Qubes OS defaults. Those are SMT off and microcode loading from the installer's command line, the unprivileged-MMIO setting built into the Qubes Xen, the hardware-driven defaults of Xen 4.19.6 itself, and the microcode packages.

## How

The sources were read, not run: the advisories, the Xen 4.19 command-line documentation and speculation-control code, the Xen support matrix, the Qubes packaging, the Qubes data-leaks page and the papers. "Shown" below means a published demonstration by named researchers on a named setup. "Theoretical" means nobody has published one. [Live check](#live-check-on-a-bare-metal-qubes-host) confirms the defaults with read-only checks on a bare-metal Qubes OS 4.3.2 host. The [17 December verification](#verification-of-17-december-2026) added boot tests and runs in a nested Qubes OS dom0.

## Findings

| # | Area | Attack shown between VMs? | Blocked by Qubes OS defaults? | Residual risk |
|---|---|---|---|---|
| 1 | Lazy FPU switching | yes: LazyFP, 2018, on Intel Core CPUs | yes on those CPUs (eager since 2018); lazy stays on AMD and a few Intel parts that the vendor says aren't affected | an activity signal between qubes, no register contents; eager by default removes it at no cost measured |
| 2 | E-core cluster L2 | no attack specific to the cluster; cache attacks across VMs on Xen shown in 2012 to 2015 | no, and the last-level cache is shared on every CPU anyway | a faster shared cache level; practical only against software that leaks through its memory access pattern |
| 3 | Lock hardening | no: GhostRace was shown against Linux only | not applicable; Xen has no known vulnerable code | theoretical |
| 4 | CPU clock | no: Hertzbleed is a timing attack on secret-dependent power draw; PLATYPUS was blocked in 2020 | partly: no power counters for qubes, no SMT; the clock residue stays | a cooperative covert channel, and slow sniffing of code whose power draw depends on its secrets |

## Finding 1: lazy FPU switching

The attack this mitigation addresses is LazyFP ([CVE-2018-3665][lazyfp], [XSA-267][xsa267], [QSB-041][qsb041], June 2018), by Stecklina and Prescher. On CPUs that speculate past the "device not available" exception, a process or VM could read the floating-point and vector register contents left by the previous owner of the core. The Xen advisory states that an attacker can read "x87/MMX/SSE/AVX/AVX-512 register state belonging to another vCPU previously scheduled on the same processor", including another guest's. It names only Intel Core CPUs from Nehalem on as potentially affected. Atom, Knights and AMD "are not known to be affected". Xen's fix was eager switching on affected hardware, which Qubes shipped the same day in QSB-041.

Where Xen 4.19.6 still switches lazily (AMD, and the parts Xen lists as not speculating past the exception), no register-content leak has been published, and the vendor says the CPUs aren't affected. With lazy switching forced on an Intel Xeon, the issue measured only whether the previous qube on that core used AVX registers. It didn't test AMD. A later run on a bare-metal Ryzen 7 9700X, an AMD Zen 5 CPU, with Xen 4.19.6-9 showed the same signal with Xen's default lazy switching, and none with `spec-ctrl=eager-fpu=1` ([record][amd-zen5]).

Later register-file bugs show why the switch mode isn't the fix for hardware sampling:

- Zenbleed ([XSA-433][xsa433], AMD Zen 2, 2023) was fixed by microcode. Xen's own workaround turned out inverted in 4.19.4 and later ([XSA-515][xsa515], October 2026).
- Gather Data Sampling ([XSA-435][xsa435], Intel, 2023) is mitigated by Xen's `gds-mit` default and microcode.
- Register File Data Sampling ([XSA-452][xsa452], 2024) affects Intel Atom cores, including the E-cores of 12th and 13th gen hybrids, and is mitigated by VERW scrubbing.
- Floating Point Divider State Sampling ([XSA-488][xsa488], AMD Zen 1, April 2026) has a microcode fix only.

Eager switching closes only the window Xen creates by leaving stale state loaded across a switch. Linux removed lazy mode in 4.10 and Xen 4.22 has none, so `eager-fpu=1` on R4.3 follows upstream. The issue found no measurable cost on the Xeon. On the AMD Zen 5 host, no load got slower beyond the spread between boots, and two loads ran faster ([cost record][amd-cost]).

A nested re-check on 17 December ran the current R4.3 build, Xen 4.19.6-9, in a Qubes OS 4.3.2 dom0 under KVM ([record][nested]). Two test domains shared one CPU. One alternated AVX2 and scalar work every second. The other used no vector registers and counted its `XGETBV(1)` reads that showed AVX state in use:

| CPU identity seen by Xen | Xen option | FPU switching | PV reads showing the other domain's AVX state |
|---|---|---|---|
| Intel host CPU, family 6 | none | eager | 0 of 2,241,365,952 |
| Intel host CPU | `spec-ctrl=eager-fpu=0` | lazy | 1,041,456,516 of 2,224,235,008 (46.8%) |
| AMD Zen 2, spoofed | none | lazy | 1,060,130,105 of 2,249,179,456 (47.1%) |
| AMD Zen 2, spoofed | `spec-ctrl=eager-fpu=1` | eager | 0 of 2,217,105,984 |

With the Intel identity, PVH reads showed AVX activity 0% of the time with eager switching and 39.5% with lazy switching. The spoofed AMD identity on Intel silicon shows the choice Xen makes and its effect, not the register behaviour of AMD CPUs. On a real AMD EPYC (Zen 4), outside Xen, `XGETBV(1)` showed AVX state in use after a YMM write and not after `vzeroupper`, which is the behaviour the signal relies on.

## Finding 2: the shared L2 of E-core clusters

No published attack targets the shared L2 of an E-core cluster. The risk is inferred from the cache-attack literature. Zhang, Juels, Reiter and Ristenpart ([CCS 2012][zhang]) extracted an ElGamal private key from libgcrypt 1.5.0 in a victim VM on Xen with SMT off. Their attacker VM time-shared one core with the victim and probed the L1 instruction cache, over several hours of collection. Cross-core attacks through the last-level cache across VMs followed in 2014 and 2015: Irazoqui, Inci, Eisenbarth and Sunar, "Fine grain cross-VM attacks on Xen and VMware", then Irazoqui, Eisenbarth and Sunar ([IEEE S&P 2015][ssa]) and Liu, Yarom, Ge, Heiser and Lee (IEEE S&P 2015). All of them worked against crypto code that wasn't constant-time, and the libraries fixed that. Against constant-time code the same channels show that a qube is busy, not what it computes. Interconnect contention on server Intel CPUs ([Paccagnella, Luo and Fletcher, USENIX Security 2022][mesh]) showed that separating cores doesn't end cross-core channels either.

Every CPU shares its last-level cache between all cores, and the [Qubes data-leaks page][leaks] names the CPU cache as a covert channel Qubes can't prevent. Four E-cores share a smaller, faster L2 with the same kind of risk. `smt=off` doesn't address it. On hybrid parts without Hyper-Threading (Lunar Lake, Arrow Lake outside the U series) it turns off nothing. To keep selected qubes on separate clusters, use Xen CPU pools or pinning manually with `xl`. [qubes-issues#9854][i9854] is the open request for pinning management. Topology from CPUID leaf 0x1F, which would let the scheduler see clusters, isn't in Xen.

## Finding 3: lock hardening

GhostRace ([CVE-2024-2193][ghostrace], Ragab, Mambretti, Kurmus and Giuffrida, [USENIX Security 2024][ghostrace-paper]) showed that synchronisation primitives can be bypassed on speculative paths. The demonstration ran against the Linux kernel from an unprivileged process on the same system. It leaked kernel memory at 12 KB/s once the kernel's address layout was known, and it widened the race window by storming the victim core with interrupts (CVE-2024-26602). [XSA-453][xsa453] says Xen "does not have any known gadgets vulnerable to GhostRace". It adds that "even with the vulnerable instance found in Linux, the researchers had to insert an artificial syscall". The new `LOCK_HARDEN` mechanism is off by default "owing to the uncertainty of there being a vulnerability under Xen, and uncertainty over the performance impact". Linux adopted interrupt rate limiting and declined the generic serialisation, which the paper measured at about 5% on LMBench. Nothing published since March 2024 found a Xen gadget. Turning `spec-ctrl=lock-harden` on would stop no attack that was shown. Its cost in Xen is unmeasured, since the issue's runs couldn't separate it from differences between boots.

## Finding 4: the CPU clock

The issue measured a 5 bit/s covert channel between two cooperating qubes. The [data-leaks page][leaks] describes that as the kind of intentional leak Qubes can't prevent. The non-cooperative form of the same physical effect is Hertzbleed ([CVE-2022-24436][hertz-intel] for Intel, [CVE-2022-23823][hertz-amd] for AMD; Wang, Paccagnella, He, Shacham, Fletcher and Kohlbrenner, [USENIX Security 2022][hertz]). A victim whose power draw depends on its secrets changes its own clock and so its timing, which an observer measures, even remotely. The paper shows that even constant-time code can leak this way. The authors extracted keys from a scheme since broken by other means. Intel says all its processors are affected. The authors confirmed 8th to 11th gen Core and AMD Zen 2 and 3. Neither vendor issued microcode. Both published guidance for crypto developers. Disabling frequency boost stops the channel at a cost the authors call very significant. A 2025 follow-up on hertzbleed.com reports faster variants on modern Intel that work without frequency leakage.

Two related attacks are already blocked. PLATYPUS ([XSA-351][xsa351], [QSB-061][qsb061], 2020) read platform power counters from a guest and leaked AES keys. Xen removed guest access to the Intel and AMD energy interfaces. Collide+Power ([CVE-2023-20583][collide], Kogler et al., USENIX Security 2023) leaks 4.82 bit/h in its practical variant. That variant needs a sibling hyperthread and a power readout. Qubes turns SMT off and the readout is gone. The remaining throttling-based variant runs at "more than a year per bit" in the paper.

## What Qubes OS blocks and what remains

`smt=off` is set by the installer and re-applied by the Xen package since [QSB-043][qsb043] (2018). It removes every channel that needs a sibling thread. Those are the cross-thread cases of L1TF ([XSA-273][xsa273]), of MDS and TSX Asynchronous Abort ([XSA-297][xsa297], [XSA-305][xsa305]), of Gather Data Sampling ([XSA-435][xsa435]) and of the Zen 1 divider leak ([XSA-439][xsa439]), plus Collide+Power, PortSmash (CVE-2018-5407) and TLBleed. It halves the logical CPUs the system sees. It leaves open everything that stays on one thread across a switch, such as lazy FPU state, cache contents, and data-sampling bugs like MDS, Zenbleed and the Transient Scheduler Attacks. It also leaves open everything shared across cores: last-level cache, interconnect, cluster L2, clock and power.

Xen 4.19.6 chooses the rest per hardware and microcode:

- VERW scrubbing at privilege transitions, for MDS, TAA, RFDS and the MMIO stale-data bugs.
- An IBPB on every vCPU context switch, except on the AMD CPUs where the IBPB on entry below replaces it. [XSA-479][xsa479] of January 2026 fixed a case where it was skipped.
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

Qubes's bulletins came out within three days of the Xen advisories.

Qubes doesn't deduplicate memory between qubes, so the cache attacks that need shared pages don't apply across qubes. Only the variants that need no sharing do. And since XSA-351 qubes can't read power counters, nor performance counters by default.

The remaining risks are:

- CPUs past their vendor's microcode support. [QSB-107][qsb107] notes that Intel assesses whether a bug affects a model only while that model still receives microcode. It adds that researchers saw Branch Privilege Injection as far back as 7th gen Core. [QSB-108][qsb108] notes that AMD's server microcode came later than the client one. [QSB-117][qsb117] notes a withdrawn Meteor Lake update.
- Channels no vendor mitigates: shared caches, interconnects, clock and power. Their practical use in public was against crypto code that leaked through its memory accesses, which the libraries fixed, or through its power draw, which Hertzbleed showed classic constant-time code doesn't rule out. Against other software they show activity.
- Cooperative covert channels between compromised qubes, which Qubes documents as unpreventable.
- New hardware bugs at two to four a year. 2023 to 2026 brought Zenbleed, SRSO, GDS, DIV, RFDS, native BHI, ITS, TSA, FP divider sampling, the opcode cache bug and TSA-Fill. Each was fixed by microcode plus small Xen changes. Vendor statements get revised: AMD said Zen 5 wasn't affected by TSA and corrected that in November 2026 ([XSA-525][xsa525], [QSB-123][qsb123]). None of these needed any of the four options in the issue.

## Options beyond the defaults, with their cost

| Option | Adds | Leaves open | Cost | Status |
|---|---|---|---|---|
| `spec-ctrl=eager-fpu=1` on R4.3 | removes the stale-state window on AMD and the other lazy parts | hardware register sampling (microcode) | none measured on the Xeon, nor later on an AMD Zen 5 host | the issue's proposal; Xen 4.22 is eager-only; boot-tested on 4.19.6-9 with a Zen 2 identity ([record][spec]) |
| `spec-ctrl=lock-harden` | speculation barriers in Xen's lock regions | gadgets outside locks; nothing shown | unmeasured in Xen; Linux analogue about 5% | off by default per [XSA-453][xsa453] |
| plain `spec-ctrl=ibpb-entry` and `bhb-entry`, which include dom0 (no `=dom0` form parses) | closes dom0's exclusion on BTC, SRSO and BHI hardware | not a cross-qube issue | unmeasured for dom0; [XSA-479][xsa479] calls IBPB on every guest entry "a large overhead" on hardware without SRSO | documented opt-in |
| CPU pools or pinning for sensitive qubes | dedicated cores, or one pool per E-core cluster: no same-core time-sharing and no cluster-L2 sharing for them; XSA-267's own advice | last-level cache, interconnect, clock, power | the pooled cores are lost to everyone else; no Qubes tooling ([#9854][i9854]) | supported in Xen (`xl cpupool-*`, `xl vcpu-pin`) |
| Core scheduling `sched-gran=core` | lets SMT stay on without two guests on one core at once | same-core leakage within a domain and from Xen; no cluster granularity exists; nothing to gain with SMT off | build times in Gross's 2019 series: about the same alone, mixed with another guest | experimental in Xen ([support matrix][support]) |
| Intel cache allocation (CAT) | partitions the L3, and the L2 on some Atom parts | interconnect, clock, DRAM; L2 CAT on hybrid E-cores unknown | smaller cache for every qube | tech preview in Xen |
| Cache flush on every context switch | would remove cache residue between time-sliced qubes | cross-core channels | no such Xen option; cost unmeasured | not available |
| Fixed CPU frequency or boost off | closed the clock channel in one test | throttling at power limits | loss of turbo, called very significant by the Hertzbleed authors; power unmeasured | `xenpm set-cpufreq-cppc desired:N` |
| Hardware choice | a CPU still in microcode support; expect "not affected" lists to change; hybrid parts share L2 per cluster and some have no SMT; AMD parts switch FPU lazily in R4.3 | future bugs | none at run time | guidance only |
| Constant-time software in qubes | the fix the cache papers point to; for clock and power, the vendors' guidance for crypto developers, since Hertzbleed showed constant-time code alone isn't enough | cooperative channels | none | up to the software |

## Live check on a bare-metal Qubes host

Read-only checks ran on one bare-metal Qubes OS 4.3.2 host on 16 December 2026 at 17:12 UTC.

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

SMT is off, and eager FPU switching is on for HVM and PV guests, because this is an Intel Core part where Xen defaults to eager. The context-switch IBPB, VERW scrubbing and branch hardening are on. Lock hardening is absent. The hardware reports itself not affected by MDS, RFDS, Meltdown and the MMIO stale-data bugs, and the GDS control is present.

The kernel vulnerability files were identical in dom0 and a running PVH qube. They report `Not affected` for gather_data_sampling, l1tf, mds, meltdown, reg_file_data_sampling, spec_rstack_overflow, srbds, tsa, tsx_async_abort and vmscape. They report mitigations for retbleed, mmio_stale_data, indirect_target_selection and spectre_v2. The qube sees what dom0 sees because Xen passes it the same CPUID bits.

This host can't show the lazy FPU case, which needs AMD or one of the Atom and Knights parts Xen lists. It has no E-core clusters. It ran no `lock-harden` test.

On 17 December the same read-only checks ran on this host and on a second Xeon E-2386G host with Xen 4.19.6-9. Both printed the same settings lines as above ([logs][bm]).

## Verification of 17 December 2026

The verdicts below supersede the claims of a second, wider analysis of the same defaults, made for this audit on 17 December and not published on its own.

| Tier | What | Where, and KSM |
|---|---|---|
| Source | Xen 4.19.6 (tag 54ee7c511ae7) with the 84 patches of qubes-vmm-xen `release4.3` at 60777e871b5a, the 4.19.6-9 build; Xen staging 5ff7769ab68d; the CPU vulnerability table of Linux master; the FPU code of Linux 4.9 and 4.10 | nothing ran |
| Boot tests | 9 short boots of the signed `xen-hypervisor-4.19.6-9` binary with three CPU identities, reading Xen's boot summary ([record][spec]) | a KVM host with an Intel family 6 model 0xAD CPU; KSM off |
| Nested dom0 | a Qubes OS 4.3.2 dom0 upgraded to Xen 4.19.6-9, two test domains on one CPU, 4 valid runs ([record][nested]) | the same host; KSM off in the host and in dom0 |
| Real AMD CPU | `XGETBV(1)` after a YMM write and after `vzeroupper`, on an AMD EPYC Genoa (Zen 4), outside Xen | a cloud VM; KSM on, which doesn't affect a check of one process's own registers |
| Bare metal | read-only `xl info` and `xl dmesg` on two Qubes OS 4.3.2 hosts with a Xeon E-2386G, Xen 4.19.6-7 and 4.19.6-9 | KSM off |
| Recount | the published results of the [bare-metal re-check][re] | nothing ran |

| # | Claim in the analysis | Verdict | Kind:priority | Where it is |
|---|---|---|---|---|
| 1 | Xen 4.19.6 switches FPU state lazily on AMD and some Intel parts, so a qube sees if the qube before it used AVX; make eager the R4.3 default | confirmed on 4.19.6-9 with a spoofed AMD Zen 2 identity: lazy by default, the signal showed, `eager-fpu=1` removed it ([run][nested], [source][src01]) | `sec:low` | [comment][c16], [advisory 77][adv77], [Finding 1](#finding-1-lazy-fpu-switching) |
| 2 | Lock hardening is off by default and not worth a default change | confirmed: compiled in, not active ([boots][spec], [source][src07]) | none: no attack shown | [Finding 3](#finding-3-lock-hardening) |
| 3 | The HWP `performance` preset doesn't close the clock channel for a receiver that sleeps; a fixed `desired:35` closes it for both receivers | confirmed by [recounting the published bare-metal results][recount] | none: a covert channel between cooperating qubes | [re-check record][re], [Finding 4](#finding-4-the-cpu-clock) |
| 4 | Xen reads the CPU topology only from leaf 0xB, so it can't keep qubes off one E-core cluster | confirmed in the 4.19.6 and staging sources ([source][src06]); no hybrid CPU was available | none: no attack published | [Finding 2](#finding-2-the-shared-l2-of-e-core-clusters), [WORKAROUNDS 14.2][wa142] |
| 5 | Xen never picks the long branch-history sequence by itself; it uses the short one wherever the hardware control is missing | confirmed; `spec-ctrl=bhb-seq=long` turns `BHB-Seq: SHORT` into `LONG` ([boots][spec], [source][src03]) | none: no attack shown | [WORKAROUNDS 15.2][wa152] |
| 6 | On AMD Zen 1 to Zen 4 nothing flushes the predictor when dom0 hands a core to a qube; fix: `spec-ctrl=ibpb-ctxt-switch=1` | mechanism confirmed with a Zen 2 identity; the fix is refuted: no such option, boot unchanged. `spec-ctrl=ibpb=1` adds `IBPB-ctxt` ([boots][spec], [source][src02]) | none: Xen's documented choice, no attack shown | [WORKAROUNDS 15.1][wa151], which gives `ibpb=1` |
| 7 | `spec-ctrl=ibpb-entry=dom0,bhb-entry=dom0` protects dom0 today | refuted: after `ibpb-entry=` Xen accepts only `pv` or `hvm`, and the boot shows no change ([boots][spec]) | none | [WORKAROUNDS 15.3][wa153] already says so |
| 8 | Xen wrongly tells guests they are safe from ITS on Intel models 0x7D, 0x9D and 0x8A, and from RFDS on 0x8A | refuted: Xen's model lists match Linux master, which marks 0x8A with neither bug and has no row for 0x7D or 0x9D; the claim rested on core types alone ([source][src04]) | none | dropped |
| 9 | The built-in `ept=exec-sp` turns off Xen's protection against the XSA-304 machine-check hang on affected Intel CPUs | confirmed, and intended: Qubes commit 81eb611 says "DoS attacks are much less severe in Qubes threat model" ([source][src07], [notes][lit]) | none: denial of service only | this page |
| 10 | A separate XSAVE "compaction bug" leaves AVX state loaded when a qube uses PKRU | downgraded: at a switch, lazy mode restores only the state it doesn't handle lazily (PKRU and MPX) and leaves the rest until the qube next uses the FPU. That is the lazy design, and its effect is part of row 1 ([source][src05]) | part of row 1 | [advisory 77][adv77] describes it |
| 11 | Linux removed lazy FPU in 4.10; Xen 4.22 removed it in 70a6abd2cd; AMD's Hertzbleed bulletin is AMD-SB-1038 | confirmed; the Xen commit gives no security reason and has no advisory ([notes][lit]) | none | this page |
| 12 | Two citations: a paper on cache attacks across the core types of hybrid Intel CPUs, and a 2025 paper on power leaks through Intel's Thread Director | the first couldn't be fetched (bot challenge) and isn't used here; the abstract of the second matches the 2025 follow-up in Finding 4 ([checks][src08]) | none | [Finding 4](#finding-4-the-cpu-clock) |
| 13 | Background with no claim against Qubes OS: hybrid mitigation order, PV L1TF handling, SLAM, ATS, cache allocation and colouring, `tsc_mode`, Rowhammer, GPU, firmware | no finding; the spot checks below hold | none | [below](#checked-and-found-clean) |
| 14 | (found during the verification) Xen 4.19.6-9 panics at boot with a spoofed Intel family 18 identity | an artifact of the spoofing, not a finding ([boots][spec]) | none | nowhere else |

The issue asks about four defaults and carries `[feat:mid]`. The finding in row 1 carries the `sec:low` of [advisory 77][adv77], in line with the `security` label the maintainers gave the issue.

### Checked and found clean

- SMT is off on both bare-metal hosts, with one thread per core. The R4.3 Xen carries its built-in command line, `ept=exec-sp spec-ctrl=unpriv-mmio` ([logs][bm]).
- On the Xeon E-2386G, Xen 4.19.6-7 and 4.19.6-9 print the same settings: eager FPU, a branch predictor flush on every context switch, VERW scrubbing and branch hardening.
- Xen's [boot reports][spec] confirm the workaround settings for the context-switch flush, long branch-history sequence and eager FPU switching.
- Xen 4.19.6's [CPU feature list][src07] omits Intel LAM, AMD UAI and LASS. SLAM needs LAM or UAI.
- ATS is off unless the `ats` option is given ([source][src07]).
- On Intel CPUs with L1TF, Xen checks PV qubes by default. Built without shadow paging, as R4.3 is, it crashes a PV qube that writes an L1TF-vulnerable page-table entry instead of shadowing it. Well-behaved PV kernels run normally ([checks][src08]).

The other topics in row 13 received no further checks.

## Not covered

- Xen on real AMD hardware: the lazy FPU item ran with an AMD CPU identity spoofed on Intel silicon. Also any measurement on a hybrid Intel CPU.
- Whether the flushes happen at run time and what they cost. The boot tests checked only Xen's reported settings.
- The cost of `lock-harden`, of cache flushing on context switch, or of a fixed frequency in Xen. None has a published number.
- Attacks on a qube's own kernel from its own processes, and attacks through passed-through devices. This review is about leaks between qubes through the CPU.

[i11369]: https://github.com/QubesOS/qubes-issues/issues/11369
[c16]: https://github.com/QubesOS/qubes-issues/issues/11369#issuecomment-7783532668
[adv77]: ../../advisories/02-outside-threat-model-worth-fixing/77-LOW-xen-r43-lazy-fpu-avx-activity-between-qubes.md
[wa142]: ../../advisories/WORKAROUNDS.md#142-optional-keep-trusted-qubes-off-shared-e-core-clusters
[wa151]: ../../advisories/WORKAROUNDS.md#151-amd-zen-1-to-zen-4-flush-the-branch-predictor-on-every-switch
[wa152]: ../../advisories/WORKAROUNDS.md#152-intel-12th-generation-or-newer-use-the-long-branch-history-sequence
[wa153]: ../../advisories/WORKAROUNDS.md#153-how-to-set-check-and-remove-a-xen-boot-option
[nested]: ../../proofs/QubesOS__qubes-issues__11369-recheck/xen-4.19.6-9-nested/README.md
[amd-zen5]: ../../proofs/QubesOS__qubes-issues__11369-amd-zen5-lazy-fpu/README.md
[amd-cost]: ../../proofs/QubesOS__qubes-issues__11369-amd-zen5-eager-fpu-cost/README.md
[recount]: ../../proofs/QubesOS__qubes-issues__11369-recheck/xen-4.19.6-9-nested/recount-of-recheck-results.txt
[spec]: ../../proofs/QubesOS__qubes-vmm-xen__4.19.6-9-spec-ctrl/README.md
[bm]: ../../proofs/QubesOS__qubes-vmm-xen__4.19.6-9-spec-ctrl/README.md#bare-metal-hosts
[src01]: ../../proofs/QubesOS__qubes-vmm-xen__4.19.6-9-spec-ctrl/source/01-eager-fpu.txt
[src02]: ../../proofs/QubesOS__qubes-vmm-xen__4.19.6-9-spec-ctrl/source/02-ibpb-and-parser.txt
[src03]: ../../proofs/QubesOS__qubes-vmm-xen__4.19.6-9-spec-ctrl/source/03-bhi-and-docs.txt
[src04]: ../../proofs/QubesOS__qubes-vmm-xen__4.19.6-9-spec-ctrl/source/04-its-rfds.txt
[src05]: ../../proofs/QubesOS__qubes-vmm-xen__4.19.6-9-spec-ctrl/source/05-xstate.txt
[src06]: ../../proofs/QubesOS__qubes-vmm-xen__4.19.6-9-spec-ctrl/source/06-topology-and-staging.txt
[src07]: ../../proofs/QubesOS__qubes-vmm-xen__4.19.6-9-spec-ctrl/source/07-misc.txt
[src08]: ../../proofs/QubesOS__qubes-vmm-xen__4.19.6-9-spec-ctrl/source/08-tracker-checks.txt
[lit]: ../../proofs/QubesOS__qubes-vmm-xen__4.19.6-9-spec-ctrl/source/literature.txt
[i9854]: https://github.com/QubesOS/qubes-issues/issues/9854
[re]: ../../proofs/QubesOS__qubes-issues__11369-recheck/README.md
[u57]: exp-u57-2026-12-15.md
[leaks]: https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html
[support]: https://github.com/xen-project/xen/blob/stable-4.19/SUPPORT.md
[lazyfp]: https://arxiv.org/abs/1806.07480
[xsa263]: https://xenbits.xen.org/xsa/advisory-263.html
[xsa267]: https://xenbits.xen.org/xsa/advisory-267.html
[xsa273]: https://xenbits.xen.org/xsa/advisory-273.html
[xsa297]: https://xenbits.xen.org/xsa/advisory-297.html
[xsa304]: https://xenbits.xen.org/xsa/advisory-304.html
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

Models used: review of the public record, the live check and this page by Claude Fable 5.1. Cut review of the page by GPT 6.3 Astra. The analysis behind the verification of 17 December by Gemini 4 Neon. Its source checks, boot tests, test runs and verdicts by Claude Opus 5.5. This update of the page by Claude Opus 5.5, reviewed by GPT 6.3 Astra.

Written with AI assistance.
