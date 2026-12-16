# CPU side-channel risk review for QubesOS/qubes-issues#11369

Internal record, lane XEN-11369-REVIEW, 16 Dec 2026. Written for the user's request in the status room (16 Dec 16:24 UTC): review the past side-channel attacks in the areas where #11369 found Xen's mitigations off, judge the concrete historical and future risk, and say what Qubes OS already does against CPU attacks and what else it could do.

Scope and limits:

- Defensive review only. Each attack is named with its published references and what it needed and showed; no attack mechanics or steps.
- The claim bar applies. "Shown" means a published demonstration by named researchers on a named setup. "Theoretical" means nobody has published a demonstration. Nothing here states impact beyond what the source shows.
- Qubes OS defaults as read in this lane: `qubes-anaconda` sets `smt=off ucode=scan` on the Xen command line (`qubesos.conf:56`) and `qubes-vmm-xen`'s `xen.spec.in` adds `smt=off` on upgrade (lines 781-795); the Qubes Xen build has `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`, `CONFIG_SPECULATIVE_HARDEN_LOCK=y`, no shadow paging, credit2 by default, and patch `1016-cpufreq-enable-HWP-by-default.patch`. Xen in R4.3 is 4.19.6 (4.19.6-9 on `release4.3` as of 16 Dec, carrying XSA-537/538/552).
- Live checks on a bare-metal Qubes host: done at 17:12 UTC on 16 Dec on `perf3bm` (read-only; part 3). The hosts had timed out until 16:45 UTC.

The four areas come from the issue body: (1) lazy FPU switching, (2) the shared L2 of E-core clusters on hybrid Intel CPUs, (3) lock hardening (XSA-453), (4) the CPU clock (HWP) channel.

## Part 1: past attacks per area, and whether Qubes defaults block them

Column meanings: "cross-VM shown?" is whether a published demonstration crossed a VM or domain boundary, on which hypervisor. "Blocked by Qubes defaults?" is judged against the defaults above with current microcode.

### 1. Lazy FPU switching (`spec-ctrl=eager-fpu`)

What is off: Xen 4.19.6 uses fully eager FPU switching only "on hardware believed to speculate past #NM exceptions" (`docs/misc/xen-command-line.pandoc`, `eager-fpu=`); `should_use_eager_fpu()` in `xen/arch/x86/spec_ctrl.c` returns false on AMD, on Intel CPUs outside family 6 and on the listed Atom and Knights models, so those switch lazily. Xen 4.22 has no lazy mode (issue body). Linux removed its lazy mode in 2016 (kernel 4.9, "x86/fpu: Hard-disable lazy FPU mode"; from memory, not re-checked in this lane).

| attack | year | reference | cross-VM shown? | preconditions | blocked by Qubes defaults? | residual risk |
|---|---|---|---|---|---|---|
| LazyFP (lazy FP state restore) | 2018 | CVE-2018-3665; XSA-267 (2018-06-13); Stecklina and Prescher, arXiv:1806.07480; QSB-041 (2018-06-13) | Yes. The paper states "practical attacks ... leaking FPU register state across process and virtual machine boundaries" (hypervisor not named in the parts read). XSA-267: "An attacker can read x87/MMX/SSE/AVX/AVX-512 register state belonging to another vCPU previously scheduled on the same processor", including another guest's. | Attacker runs on the same logical CPU after the victim; a CPU that speculates past #NM. XSA-267: only Intel Core (Nehalem onwards) is potentially affected; "Intel Atom/Knights range" and AMD "are not known to be affected". | Yes on affected hardware: Xen switches eagerly by default there (QSB-041 shipped it in 2018). On AMD and the other lazy-default parts the vendor says the register-content leak does not exist. | Register contents: none shown on lazy-default parts. The issue's own measurement (Xeon E-2386G forced lazy, `smt=off`) shows only an activity signal: 64/64 bits at 20 bit/s between cooperating qubes, and AVX2 or SHA-512 work told apart from idle in 20 of 20 windows; eager switching removed it (0 of 7,954,615,477 reads). No AMD hardware was measured. |
| Zenbleed | 2023 | CVE-2023-20593; XSA-433 (2023-07-24); XSA-515 (2026-10-13, inverted workaround in Xen 4.19.4+); QSB-090 | XSA-515 impact: "read data from different contexts on the same core", including AES-NI key material and `REP MOVS` contents. | AMD Zen 2 only; out-of-date microcode ("Microcode fixing Zenbleed was published in late 2023", XSA-515). | Yes with current microcode (Qubes ships `amd-ucode-firmware`); the Xen chicken-bit workaround was ineffective in 4.19.4 to 4.19.6-before-the-fix, so microcode currency is what blocks it. | Low on updated systems; shows that register-file bugs are fixed in microcode, not by the FPU switch mode. |
| Gather Data Sampling (Downfall) | 2023 | CVE-2022-40982; XSA-435 (2023-08-08); QSB-093 | XSA-435: "infer data from different contexts on the same core", "from the sibling thread, or from a more privileged context". | Intel parts listed by Intel; AVX gather; the register file is "competitively shared between sibling threads". | Yes: `gds-mit` is on by default (GDS_CTRL with August 2023 microcode, else AVX disabled); `smt=off` removes the sibling case. | Low on updated systems. |
| Register File Data Sampling | 2024 | CVE-2023-28746; XSA-452 (2024-03-12); QSB-101 | Same logical processor only; XSA-452: "None of the vulnerable processors support HyperThreading". | Atom cores from Goldmont to Gracemont, including the E-cores of Alder Lake and Raptor Lake hybrids. | Yes: VERW scrubbing (`verw=`) on affected parts with the March 2024 microcode. | Low on updated systems; relevant to area 2 because it affects the E-cores. |
| Floating Point Divider State Sampling | 2026 | CVE-2025-54505; XSA-488 (2026-04-17); QSB-112 | XSA-488 impact: "infer data belonging to other contexts, including data belonging to other guests". | AMD Zen 1 only (Fam17h); "There are no mitigations" in Xen; fix is microcode. | Only by microcode where AMD provides it. | Unquantified; no published rate in the sources read. |

Residual risk now: with the shipped defaults, every register-leak attack that was shown in public is blocked on hardware that receives microcode. What stays is the activity signal that lazy switching gives on AMD and the other lazy-default parts (whether the previous qube on that core used AVX). Nobody has published a register-content leak through lazy switching on those parts, and AMD says they are not affected by CVE-2018-3665.

Likely future risk: the register file keeps producing bugs (LazyFP 2018, Zenbleed 2023, GDS 2023, RFDS 2024, FP divider 2026). Eager switching closes the one window that Xen itself creates (stale state left loaded across a switch) and does nothing for hardware sampling bugs. Both Linux (2016) and Xen 4.22 dropped lazy mode, so a default of `eager-fpu=1` on R4.3 follows upstream. Cost: the issue measured no difference on the Xeon; no AMD measurement exists.

### 2. Shared L2 cache of E-core clusters (hybrid Intel, 12th gen and later)

What is off: nothing in Xen targets this. `smt=off` keeps qubes off sibling threads of one core; it does not keep them off the four E-cores of one cluster, which share an L2 (2 MB per cluster on Alder Lake, 2 or 4 MB on Raptor Lake; Intel data as summarised on the Alder Lake and Raptor Lake pages). Xen 4.19.6 and 4.22.0 read topology from CPUID leaf 0xB only (issue body, source review). The last-level cache is shared by all cores on every CPU, hybrid or not.

| attack | year | reference | cross-VM shown? | preconditions | blocked by Qubes defaults? | residual risk |
|---|---|---|---|---|---|---|
| Cross-VM L1 instruction-cache attack on Xen | 2012 | Zhang, Juels, Reiter, Ristenpart, "Cross-VM Side Channels and Their Use to Extract Private Keys", CCS 2012 | Yes, on Xen, with SMT off: an ElGamal private key (4096-bit key, 457-bit exponent) extracted from libgcrypt 1.5.0 in a victim VM after several hours. | Attacker and victim time-share one core; the attacker's VM must get scheduled on that core often; a non-constant-time crypto implementation; cross-VM noise handling. | No. `smt=off` does not stop time-sharing of a core, and Xen does not flush L1 or L2 on a context switch (it flushes L1D only on VMEntry on L1TF hardware). | Shown practical against 2012 crypto code. Modern libgcrypt, OpenSSL and GnuPG use constant-time paths for these operations, which was the fix the authors asked for; against such code the channel yields timing of activity, not key bits. |
| Cross-core last-level-cache attacks across VMs | 2014-2015 | Irazoqui, Inci, Eisenbarth, Sunar, "Fine grain cross-VM attacks on Xen and VMware" (BdCloud 2014); Irazoqui, Eisenbarth, Sunar, "S$A: A Shared Cache Attack That Works across Cores and Defies VM Sandboxing" (IEEE S&P 2015); Liu, Yarom, Ge, Heiser, Lee, "Last-Level Cache Side-Channel Attacks are Practical" (IEEE S&P 2015) | Yes, across VMs and across cores (titles and abstracts; the first names Xen and VMware). | A shared LLC; a victim with secret-dependent memory access; the attacker can run concurrently on another core. Flush+Reload variants need shared pages (not available between qubes: Xen does not deduplicate memory); Prime+Probe variants do not. | No. Every CPU shares its LLC across cores; Qubes documents this class of leak as something it cannot prevent (data-leaks page). | Same as above: practical against non-constant-time code; the E-core cluster L2 adds a second, smaller and faster shared level, not a new class. |
| Interconnect contention ("Don't Mesh Around") | 2022 | Paccagnella, Luo, Fletcher, USENIX Security 2022 | Cross-core on server Intel mesh; the paper reports a 1.53 Mbps covert channel and key extraction from a victim, both cross-core. | Server parts with a mesh interconnect; knowledge of core and slice placement; non-constant-time victim. | No. | Shows that separating cores does not end cross-core channels. |
| E-core L2 cluster, specifically | - | none found | No published attack specific to the shared E-core L2 was found in this review (one search). | A qube on one E-core of a cluster while another qube runs on another E-core of the same cluster; `smt=off` allows that. | No. | Inferred from the L1/L2/LLC literature, not shown. The issue's proposals (a cpupool or scheduling unit per cluster, or leaf 0x1F topology in Xen) are untested. |

Residual risk now: cross-core cache channels between qubes exist on every CPU through the LLC, and their practical use in public was against crypto code that has since been made constant-time. The E-core L2 narrows the sharing to four cores and gives higher resolution, which matters only if a victim leaks through cache access patterns in the first place. Nobody has measured it on Qubes or Xen.

Likely future risk: cache side channels are a stable research area, and Intel sells hybrid parts without Hyper-Threading at all (Lunar Lake, Arrow Lake outside the U series), where `smt=off` turns off nothing. Whether the cluster L2 ever becomes the decisive channel depends on the victim software, not on Xen.

### 3. Lock hardening (`spec-ctrl=lock-harden`, XSA-453)

What is off: Xen builds `CONFIG_SPECULATIVE_HARDEN_LOCK=y` but "This mitigation won't be engaged by default, and needs to be explicitly enabled on the command line" (`xen-command-line.pandoc`). `branch-harden` (Spectre-v1 barriers on selected conditional branches) is on by default.

| attack | year | reference | cross-VM shown? | preconditions | blocked by Qubes defaults? | residual risk |
|---|---|---|---|---|---|---|
| GhostRace (speculative race conditions) | 2024 | CVE-2024-2193 (SRC), CVE-2024-26602 (IPI storming); Ragab, Mambretti, Kurmus, Giuffrida, USENIX Security 2024; XSA-453 (2024-03-12) | No. Shown against the Linux kernel from an unprivileged process on the same OS: arbitrary kernel memory at 12 KB/s with a speculative concurrent use-after-free, after kernel address layout was broken. | A speculative-race gadget in the victim (1,283 candidates found in Linux); a way to widen the race window (IPI storming via `sys_membarrier`); XSA-453: "even with the vulnerable instance found in Linux, the researchers had to insert an artificial syscall to make the instance more accessible". | Not applicable in the shown form: XSA-453 states "Xen does not have any known gadgets vulnerable to GhostRace at the time of writing" and "The Xen Security Team does not believe that immediate action is required"; LOCK_HARDEN was added "out of caution". Linux's upstream response was IPI rate limiting only; the generic serialisation (≈5% geomean on LMBench per the paper) was not adopted (vusec.net project page, Phoronix 2024-03-12). | Theoretical for Xen. Turning `lock-harden` on blocks no attack that was shown. Cost in Xen unmeasured (the issue's run was inconclusive); the Linux analogue cost ≈5% on LMBench. |

Likely future risk: XSA-453 says "we expect more research to happen in this area". A Xen gadget would need to be found and reachable from a guest; Xen's branch hardening already covers the selected Spectre-v1 sites. There is nothing in the public record since March 2024 that found a Xen gadget (XSA list to 552, read in this lane).

### 4. CPU clock channel (HWP, frequency and power)

What is off: Qubes enables HWP by default (`1016-cpufreq-enable-HWP-by-default.patch`); upstream Xen's `cpufreq=hwp` default is disabled, HDC default enabled under HWP. The issue measured 5 bit/s between two cooperating qubes on different cores through clock changes; `hdc=no` and the `performance` preset did not close it, a fixed `xenpm set-cpufreq-cppc desired:35` did (one level tested, power not measured).

| attack | year | reference | cross-VM shown? | preconditions | blocked by Qubes defaults? | residual risk |
|---|---|---|---|---|---|---|
| Hertzbleed | 2022 | CVE-2022-24436 (Intel), CVE-2022-23823 (AMD); Wang, Paccagnella, He, Shacham, Fletcher, Kohlbrenner, USENIX Security 2022; INTEL-SA-00698 | Not cross-VM. Shown as a remote timing attack: the victim's own data-dependent power changes its frequency and so its response time; keys extracted from SIKE (a scheme broken by other means in 2022). Intel: all Intel processors affected; the authors confirmed 8th to 11th gen Core and AMD Zen 2 and Zen 3. | A victim whose power draw depends on secrets (classic constant-time code included; Intel's guidance for crypto developers is the fix); long measurement. No microcode fix from either vendor; Intel issued software guidance for crypto developers. Disabling frequency boost stops it (paper), but Intel notes throttling at power limits happens regardless of Turbo Boost. The S&P 2025 follow-up (hertzbleed.com update) reports 5x faster attacks on modern Intel that work without frequency leakage. | No. It needs no shared core; it is a property of the package. | Slow and victim-specific: practical against secret-dependent power draw, which the paper shows classic constant-time code does not rule out; the vendors' guidance for crypto developers is the fix. For Qubes this is the "intentional sniffing" class the data-leaks page describes. |
| PLATYPUS | 2020 | CVE-2020-8694/8695; Lipp et al., IEEE S&P 2021; XSA-351 (2020-11-10); QSB-061 | XSA-351: guests could read platform power interfaces; "The research demonstrates using this sidechannel to leak the AES keys used elsewhere in the system". | Guest access to RAPL or similar MSRs. | Yes: XSA-351 removed guest access to the Intel and AMD RAPL and energy interfaces; Qubes shipped it in QSB-061. | None through RAPL. The clock channel in the issue is the timing residue of the same physical effect. |
| Collide+Power | 2023 | CVE-2023-20583; Kogler et al., USENIX Security 2023 | MDS-Power variant: 4.82 bit/h from "another security domain co-located on a sibling hardware thread" with RAPL; Meltdown-Power 0.136 bit/h; through throttling instead of RAPL "more than a year per bit". | SMT sibling (MDS-Power) and a power readout or throttling observation. | Mostly: `smt=off` removes the MDS-Power precondition and XSA-351 removes RAPL; only the throttling-timing path remains. | Impractical rates in the published form. |

Residual risk now: a cooperating covert channel at single-digit bit/s (the issue's measurement), which Qubes already documents as unpreventable ("Intentional leaks" on the data-leaks page, which names the CPU cache as an example at "a few tens of bits/sec"). Sniffing a non-cooperating qube through frequency works only against secret-dependent power draw, slowly, and the authors note that classic constant-time code does not rule that out. The issue does not propose a default change here; a fixed frequency would cost turbo performance (the Hertzbleed authors advise against disabling boost because it would "very significantly impact performance") and its power cost was not measured.

Likely future risk: power and frequency channels got faster between 2022 and 2025 but stay in the bits-per-hour range for non-cooperating victims. Vendors treat them as a software (constant-time) problem.

### Summary of part 1

| area | attack shown cross-VM in public? | blocked by Qubes defaults now? | what turning the mitigation on would stop |
|---|---|---|---|
| lazy FPU | Yes (LazyFP, Intel Core, 2018), fixed by XSA-267 and eager default on that hardware | Yes on affected hardware; lazy mode stays on AMD and a few Intel parts where no content leak is known | The activity signal measured in the issue, and any future LazyFP-like bug on those parts; no cost measured on Intel, none measured on AMD |
| E-core L2 cluster | No cluster-specific attack; cross-core cache attacks across VMs on Xen were shown in 2012-2015 against non-constant-time crypto | No; the LLC is shared on every CPU anyway | A faster shared cache level between four E-cores; nothing shown |
| lock hardening | No; GhostRace was shown against Linux only, no Xen gadget known | Not applicable to anything shown | Nothing shown; theoretical gadgets |
| clock channel | Not cross-VM; Hertzbleed is a remote timing attack on secret-dependent power; PLATYPUS blocked by XSA-351 | Partly (RAPL, SMT); the frequency residue remains | A 5 bit/s cooperating channel (one fixed-frequency level tested); sniffing against vulnerable code |

## Part 2: what Qubes OS does now against CPU attacks, how much of it works, and what else it could do

### 2.1 Current measures and their coverage

| measure | since | covers | leaves open | cost (source) |
|---|---|---|---|---|
| `smt=off` (installer and `xen.spec.in`) | QSB-043, 2018-09-02 | Every channel that needs a sibling thread: L1TF cross-thread (XSA-273), MDS and TAA (XSA-297, XSA-305: "when hyper-threading is enabled, adjacent threads"), GDS sibling case (XSA-435), DIV (XSA-439, "one divider ... both threads"), Collide+Power MDS-Power, PortSmash (CVE-2018-5407, Aldaya et al. 2018) and TLBleed (Gras et al., USENIX Security 2018) port and TLB sharing | Same-core time-sliced residue (LazyFP activity, L1/L2 contents, MDS "previously executing context" on the same thread), cross-core channels (LLC, interconnect, E-core L2 cluster, frequency and power, DRAM), and sampling bugs that latch data across a context switch on one thread (MDS, Zenbleed, TSA, FP divider), which VERW, microcode and eager switching handle | Halves the logical CPUs the system sees (QSB-043). XSA-297: Xen upstream does not disable SMT by default because it is "too disruptive to existing configurations" |
| Xen's hardware-driven spec-ctrl defaults in 4.19.6 (`spec_ctrl.c`) | per XSA | `msr-sc`, `rsb`, VERW scrubbing at privilege transitions (MDS, TAA, RFDS, MMIO stale data), IBPB on vCPU context switch (`ibpb=`, default on; XSA-479 of 2026-01-27 fixed the skipped case), IBPB on entry on BTC and SRSO hardware (XSA-407, XSA-434), BHB clearing or BHI_DIS_S on BHI hardware (XSA-456), eager FPU on #NM-speculating hardware, L1D flush on VMEntry on L1TF hardware, `branch-harden`, `srb-lock` (XSA-320), `gds-mit`, `div-scrub`, `bp-spec-reduce` where available, TSX off on TAA hardware | `lock-harden` (off), `ssbd` and `psfd` (off; left to guests), dom0 excluded from `ibpb-entry` and `bhb-entry` "for performance reasons", lazy FPU on AMD and some Intel parts, no cache flush on context switch | Each default is chosen per hardware; XSA-407: "Due to performance concerns, dom0 is excluded from IBPB-on-entry protections by default"; XSA-479 calls `ibpb-entry=hvm,ibpb-entry=pv` on non-SRSO hardware "a large overhead" |
| `spec-ctrl=unpriv-mmio` in the Qubes build | QSB-081 (XSA-404), 2022 | Cross-domain fill-buffer leakage and RNG data when less privileged domains hold MMIO mappings (sys-net, sys-usb) | Nothing in this class on Intel with the May 2022 microcode; AMD not affected | FB_CLEAR and SRBDS_CTRL on transitions; no number in the sources read |
| Microcode via dom0 updates (`microcode_ctl`, `amd-ucode-firmware`, Xen `ucode=scan`) | ongoing; QSB-107, 108, 109, 112, 113, 114, 117, 123 in May 2025 to Nov 2026 | Every fix that is microcode-only (TSA, FP divider, opcode cache, BPRC, ITS part, the 2026 Intel IPUs, Zenbleed) | CPUs past their vendor's servicing date (QSB-107: Intel assesses only models that still receive microcode; COMSEC saw BPRC "as far back as 7th Generation Intel Core"); AMD server microcode lag (QSB-108: AMD had published only non-server microcode at QSB time); withdrawn updates (QSB-117: Meteor Lake update withdrawn "due to functional issues") | Per-update, workload dependent; not quantified by Qubes |
| No guest access to power counters (XSA-351) and no vPMU by default | QSB-061, 2020 | PLATYPUS, RAPL-based Collide+Power, performance-counter side channels | Timing-based observation of the same effects (the clock channel) | None |
| No memory deduplication between qubes (Xen has no KSM-like sharing; KSM is a lab-host setting, not a dom0 one) | design | Flush+Reload-class attacks that need shared pages across qubes | Prime+Probe-class attacks that need no sharing | None |
| Guest kernels with their own mitigations (`kernel-qubes-vm`) | ongoing | Intra-qube user-to-kernel attacks; XSA-466 (hypercall page) was about guests' own `ret` mitigations | Outside this review's cross-qube scope | Linux's own numbers |
| Documented acceptance of cooperative covert channels (data-leaks page) | design | Sets expectations: "Qubes cannot prevent" cooperative leaks; CPU cache named as an example | Everything cooperative | None |

How much of it works: against the public record of cross-domain CPU attacks on Xen-class setups (XSA-254 through XSA-552), the combination of `smt=off`, Xen's per-hardware defaults and current microcode blocks every attack that was shown, on a CPU that still receives microcode. The documented exceptions are the classes no vendor mitigates: shared-cache and interconnect channels (practical against non-constant-time code), frequency and power timing (slow), and cooperative covert channels.

### 2.2 Options, what each would add, and its cost

| option | what it adds | what it still leaves open | cost | status and source |
|---|---|---|---|---|
| `spec-ctrl=eager-fpu=1` on R4.3 (the issue's proposal) | Removes the stale-state window on AMD and the other lazy-default parts; matches Linux (2016) and Xen 4.22 | Hardware register sampling (microcode) | No measurable difference on the Xeon E-2386G (issue); unmeasured on AMD | `xen-command-line.pandoc` `eager-fpu=`; issue #11369 |
| `spec-ctrl=lock-harden` | Speculation barriers in Xen's lock critical regions | Any gadget outside locks; nothing shown | Unmeasured in Xen (issue run inconclusive); Linux analogue ≈5% LMBench geomean (GhostRace paper) | XSA-453 resolution: "off by default, owing to the uncertainty of there being a vulnerability under Xen, and uncertainty over the performance impact" |
| `spec-ctrl=ibpb-entry` (protect dom0 too) and `bhb-entry` | Closes the dom0 exclusion for BTC, SRSO and BHI hardware | Not a cross-qube issue unless dom0 is attacked through its own entry points | "a large overhead" on non-SRSO hardware (XSA-479); dom0 excluded "due to performance concerns" (XSA-407) | `xen-command-line.pandoc`; tracker WORKAROUNDS section 15 already lists `bhb-seq=long` |
| Core scheduling `sched-gran=core` | Lets SMT stay on while "never running different guests at the same time on the same physical core" | Cross-privilege leakage within one domain and from Xen on the same core (XSA-297 discussion); nothing for `smt=off` systems; no cluster granularity exists (only `cpu`, `core`, `socket`), so it does not address the E-core L2 | Gross's `make -j4` on a 2-core/4-thread box: 116/178/208 s (`cpu`) vs 114/175/207 s (`core`) alone, 202/334/385 s vs 207/293/371 s with another guest (xen-devel v6 cover letter, 2019-10-02); Faggioli's mmtests run found "Significant overhead introduced by core scheduler patches, with sched-gran=cpu and HT enabled" in some tests | SUPPORT.md 4.19: "Status, x86: Experimental"; `sched-gran` doc: a non-`cpu` value rejects runtime `smt` changes |
| CPU pools or pinning for sensitive qubes | Dedicated cores (or one pool per E-core cluster on hybrids) for chosen qubes: removes same-core time-sharing and cluster-L2 sharing for them; XSA-267's own mitigation advice was "cpupools or cpu pinning" | LLC, interconnect, frequency and power, DRAM | Static partitioning: the pooled cores are lost to everyone else; no Qubes tooling (qubes-issues#9854 "User-friendly CPU pinning management", open since 2025-03-20; #1381 closed) | SUPPORT.md 4.19: CPU Pools "Status: Supported"; `xl cpupool-*`, `xl vcpu-pin` |
| Intel CAT / CDP cache partitioning | Partitions the L3 (and L2 on some Atom parts) between domains | Interconnect, frequency, DRAM; availability of L2 CAT on hybrid E-cores unknown | Smaller cache slices for every domain | Xen `docs/features/intel_psr_cat_cdp.pandoc`: "Status: Tech Preview"; L3 CAT Haswell and beyond, L2 CAT Atom Goldmont and beyond |
| Cache flush on every context switch | Would remove L1/L2 residue between time-sliced qubes (the Zhang 2012 class) | Cross-core and LLC channels; interconnect | No Xen option exists for this (L1D flush is per VMEntry on L1TF hardware only); cost unmeasured, every switch refills the caches | `xen-command-line.pandoc` `l1d-flush=` |
| Topology from CPUID leaf 0x1F in Xen | Would let the scheduler see E-core clusters (module level) | Needs a scheduler policy to use it | Development work in Xen; none planned that this lane found | Issue body (source review) |
| Fixed CPU frequency (`xenpm set-cpufreq-cppc desired:N`) or boost off | Closed the clock channel in the issue's one-level test | Throttling at power limits (Intel on Hertzbleed), power-domain sniffing | Loss of turbo; the Hertzbleed authors warn disabling boost would "very significantly impact performance"; power not measured | Issue #11369; hertzbleed.com |
| Microcode currency as a hardware-choice rule | Keeps the microcode-only fixes flowing | Nothing for channels without a microcode fix | None at run time; limits hardware choice | QSB-107 (ESU dates), QSB-108, QSB-117 |
| Hardware choice guidance | Prefer CPUs in vendor microcode support; expect "not affected" statements to be revised (XSA-525: AMD corrected Zen 5 for TSA); hybrid parts share L2 per E-core cluster and some have no SMT at all; AMD parts switch FPU lazily in R4.3 until the issue's proposal lands | Future bugs | None at run time | XSA-525, QSB-123; issue #11369; Intel Alder Lake and Raptor Lake data |
| Constant-time software in qubes | The fix the cache, Hertzbleed and PLATYPUS papers all point to; modern libgcrypt, OpenSSL and GnuPG removed the leaks those papers used | Cooperative channels; unknown software | None | Zhang 2012; Hertzbleed paper; Intel guidance for crypto developers |

### 2.3 Trend of recent disclosures (what to expect)

Counting x86 speculative and side-channel XSAs with a new hardware bug: 2023: XSA-433, 434, 435, 439 (4). 2024: XSA-452, 453, 456 (3). 2025: XSA-469, 471 (2). 2026 to date: XSA-479 (Xen software), 488, 490, 515 (Xen software), 525 (3 hardware, 2 software). Plus Intel firmware advisories without an XSA that Qubes bulletined: QSB-109 (2025-08), QSB-114 (2026-05), QSB-117 (2026-08). Qubes's bulletin for each landed within three days (QSB-108 same day as XSA-471; QSB-123 same day as XSA-525; QSB-113 same day as XSA-490; QSB-112 the day after XSA-488; QSB-107 three days after XSA-469).

Pattern: new bugs arrive two to four times a year, mostly in AMD scheduler and register structures (TSA, FP divider, opcode cache, Zenbleed) and Intel branch predictors (BHI, ITS, BPRC) and firmware; they are fixed by microcode plus small Xen changes, and `smt=off` keeps reducing their reach. Vendor "not affected" statements get revised (XSA-525). None of the 2023-2026 bugs needed any of the four options in #11369 to be mitigated.

## Part 3: live checks on a bare-metal Qubes host

Run read-only over ssh on `perf3bm` (Qubes OS 4.3.2, bare metal, KSM off) at 17:12 UTC on 16 Dec 2026, after the hosts came back; no package was changed. The session log of this lane holds the full output.

- `boot_id` `7824a2b8-eb42-41a8-83e8-a7c58072aefd`; `uptime` 1 day 12:57; `/sys/kernel/mm/ksm/run` = `0` (KSM off in dom0).
- CPU: `Intel(R) Xeon(R) E-2386G CPU @ 3.50GHz` (Rocket Lake, family 6), microcode `0x66` (`BSP microcode revision: 0x00000066`); `microcode_ctl-2.1.20261110-58.qubes1.fc41`, `amd-ucode-firmware-20261124-1.fc41`.
- Xen: `xen-hypervisor-4.19.6-7.fc41` installed (the `release4.3` branch is at 4.19.6-9, so this host is two builds behind); `xl info`: `nr_cpus : 6`, `cores_per_socket : 6`, `threads_per_core : 1`; `xen_commandline : placeholder console=com1,vga com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off`; `Built-in command line: ept=exec-sp spec-ctrl=unpriv-mmio`.
- `xl dmesg`, speculative mitigation summary, verbatim:

```
(XEN) Speculative mitigation facilities:
(XEN)   Hardware hints: RDCL_NO EIBRS SKIP_L1DFL MDS_NO SBDR_SSDP_NO FB_CLEAR RFDS_NO
(XEN)   Hardware features: IBPB IBRS STIBP SSBD PSFD L1D_FLUSH MD_CLEAR GDS_CTRL
(XEN)   Xen settings: BTI-Thunk: JMP, BHB-Seq: SHORT, SPEC_CTRL: IBRS+ STIBP+ SSBD- PSFD-, Other: IBPB-ctxt VERW BRANCH_HARDEN
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU BHB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL EAGER_FPU BHB-entry
(XEN)   PV L1TF shadowing: Dom0 disabled, DomU disabled
```

- dom0 `/sys/devices/system/cpu/vulnerabilities/*` (kernel `6.18.66-2.qubes.fc41.x86_64`): `Not affected` for gather_data_sampling, ghostwrite, itlb_multihit, l1tf, mds, meltdown, old_microcode, reg_file_data_sampling, spec_rstack_overflow, srbds, tsa, tsx_async_abort, vmscape; `indirect_target_selection: Mitigation: Aligned branch/return thunks`; `mmio_stale_data: Mitigation: Clear CPU buffers; SMT Host state unknown`; `retbleed: Mitigation: Enhanced IBRS`; `spec_store_bypass: Mitigation: Speculative Store Bypass disabled via prctl`; `spectre_v1: Mitigation: usercopy/swapgs barriers and __user pointer sanitization`; `spectre_v2: Mitigation: Enhanced / Automatic IBRS; IBPB: conditional; PBRSB-eIBRS: SW sequence; BHI: SW loop, KVM: SW loop`.
- One running qube, `e2e-rcaw-mgmt` (PVH, 2 vCPUs, kernel `6.18.66-2.qubes.fc41.x86_64`): the same 19 vulnerability lines, word for word; CPU flags include `arch_capabilities flush_l1d ht ibpb ibrs_enhanced md_clear smap smep ssbd stibp` (`ht` is still advertised in CPUID although `threads_per_core` is 1).

What this shows against part 1 and part 2:

- SMT is off (`threads_per_core : 1`, `smt=off` on the command line), microcode is loaded by Xen at boot (`ucode=scan`), and the Qubes build's `spec-ctrl=unpriv-mmio` is in the built-in command line, as read from the packaging.
- Eager FPU switching is on for both HVM and PV guests (`EAGER_FPU` in both "Support for" lines): this is an Intel family 6 Core part, where Xen already defaults to eager. The lazy case of area 1 cannot be observed on this host; it needs AMD or one of the listed Atom and Knights parts.
- The "Other:" line is `IBPB-ctxt VERW BRANCH_HARDEN`: IBPB on context switch, VERW scrubbing and branch hardening are on; `LOCK_HARDEN` is absent, which is the area 3 default as documented. `BHB-Seq: SHORT` and `BHB-entry` for guests show the XSA-456 mitigation; `SSBD-` and `PSFD-` show the guest-left settings.
- The hardware hints (`MDS_NO`, `RFDS_NO`, `RDCL_NO`, `SBDR_SSDP_NO`, `FB_CLEAR`) and `GDS_CTRL` match an Intel part with current microcode: MDS, RFDS, Meltdown and the MMIO stale-data bugs are reported as not affected or mitigated, and the GDS control exists for `gds-mit`. The dom0 and qube kernels add their own VERW (`Clear CPU buffers`) and eIBRS-based mitigations on top.
- The qube sees the same vulnerability state as dom0 because Xen passes the same CPUID and `ARCH_CAPABILITIES` bits to it.

Not observable here: no hybrid CPU (area 2), no AMD part (area 1 lazy default), no `lock-harden` run (area 3, and the brief allowed read-only commands only).

## Sources

- Issue QubesOS/qubes-issues#11369 (body and comments 7690500383, 7728989667, 7770789362); tracker proof `proofs/QubesOS__qubes-issues__11369-recheck/README.md`
- Xen: `docs/misc/xen-command-line.pandoc` (stable-4.19: `spec-ctrl`, `sched-gran`, `smt`, `tsx`, `cpufreq`), `xen/arch/x86/spec_ctrl.c` (stable-4.19), `SUPPORT.md` (stable-4.19), `docs/features/intel_psr_cat_cdp.pandoc`
- XSA-254, 263, 267, 273, 297, 305, 320, 351, 398, 404, 407, 422, 433, 434, 435, 439, 452, 453, 456, 466, 469, 471, 479, 488, 490, 515, 525 (xenbits.xen.org/xsa)
- QSB-041, 043, 049, 053, 057, 061, 093, 101, 102, 107, 108, 112, 113, 114, 117, 123 (QubesOS/qubes-secpack)
- Qubes packaging: qubes-anaconda `qubesos.conf`, qubes-vmm-xen `xen.spec.in`, `config` (CONFIG_CMDLINE), patch 1016
- Qubes documentation, "Data leaks" page
- Stecklina and Prescher, LazyFP, arXiv:1806.07480 (2018)
- Zhang, Juels, Reiter, Ristenpart, CCS 2012; Irazoqui et al. 2014 and 2015; Liu et al., IEEE S&P 2015; Paccagnella et al., USENIX Security 2022
- Ragab, Mambretti, Kurmus, Giuffrida, GhostRace, USENIX Security 2024; vusec.net/projects/ghostrace
- Wang et al., Hertzbleed, USENIX Security 2022; hertzbleed.com; INTEL-SA-00698
- Kogler et al., Collide+Power, USENIX Security 2023
- Gross, "[PATCH v6 00/20] xen: add core scheduling support", xen-devel 2019-10-02; Faggioli's reply with mmtests results (xen-devel 2019-07)
- COMSEC, VMScape FAQ ("Xen users are not affected by VMScape"); oss-security 2025-11-17
- qubes-issues#9854, #1381

## Models

- Research, source reading and this document: Claude Fable 5.1 (`anthropic/claude-fable-5-1`), the session model of this lane (Fable 5.2 access constrained, per the 15 Dec rule).
