# Lane XEN-CPU-SIDECHAN-EVAL-20261217 Summary (Stage 1 — Deep Security Analysis)

**Role:** Stage 1 deep security analyst (internal technical evaluation only; no upstream submissions, no tracker edits, no Matrix posts, no dom0 modifications).
**Handoff target:** Stage 2 (`XEN-CPU-SIDECHAN-EVAL-20261217-ver`, Claude Opus 5.5 max) to independently verify all claims against Qubes OS 4.3.2's shipped Xen 4.19.6 config/cmdline and author the user-facing tracker document `docs/xen-cpu-sidechannel-evaluation.md`.

## Artifacts Written

- `/srv/qubes-lab/runs/completion-20261212/XEN-CPU-SIDECHAN-EVAL-20261217/ANALYSIS.md` — Full source- and bare-metal-verified technical evaluation covering:
  1. Complete inventory of Qubes OS 4.3.2 default CPU/side-channel posture (exact GRUB/built-in cmdlines, Xen 4.19.6 Kconfig post-`olddefconfig`, out-of-tree Qubes Xen patches, PVH/HVM+stubdom/TSC/CPUID defaults, dom0/VM Linux `6.18.66-2` kernel mitigations, and live read-only bare-metal telemetry).
  2. Historical and future risk review of all four disabled/weakened areas from `QubesOS/qubes-issues#11369` (reconciling `EXP-11369-SIDECHAN` with the independent `11369-recheck` findings, especially the correction that HWP `EPP=0` does NOT close the clock channel against a sleeping receiver, and that `lock-harden` 1T overhead fell within boot-to-boot noise while 4T under `performance` showed +2.7–2.9%).
  3. Additional off-by-default and hardware-dependent gaps verified in exact `RELEASE-4.19.6` Xen source (`bhi_calculations()` never auto-selecting `BHB_LONG`, AMD Zen 1–4 dom0->domU IBPB gap, narrow `ITS_NO`/`RFDS_NO` false synthesis on `0x7D`/`0x9D`/`0x8A`, pre-SMP hybrid mitigation ordering, `ept=exec-sp` DoS trade-off, `CONFIG_SHADOW_PAGING=n` fail-closed PV-L1TF crash behavior, SLAM/LAM/UAI/LASS absence in 4.19.6, CAT/CDP absence on consumer/Xeon-E hardware, x86 lack of LLC coloring, `tsc_mode` limits, Rowhammer/ZenHammer/DRAMA, iGPU/GPU.zip architectural neutralization, NPU/firmware/TXT/SKINIT/IOMMU ATS).
  4. Actionable 9-tier defensive roadmap ranked by attack class blocked, deployability today vs upstream work vs hardware requirement, real cost, and unmitigable shared-silicon limits.
- `/srv/qubes-lab/runs/completion-20261212/XEN-CPU-SIDECHAN-EVAL-20261217/SUMMARY.md` — This file.
- `/srv/qubes-lab/runs/completion-20261212/XEN-CPU-SIDECHAN-EVAL-20261217/STATUS` — One-line completion status.

## Key Conclusions for Stage 2 Verification

1. **Stock Qubes 4.3.2 coverage is strong against known XSAs:** With `smt=off`, `ucode=scan`, `spec-ctrl=unpriv-mmio`, Xen 4.19.6 defaults (including XSA-479 in RELEASE-4.19.6 and Qubes backports XSA-515/XSA-525), no cross-qube page sharing, no guest vPMU/RAPL, and PVH/HVM+stubdom isolation, every publicly demonstrated cross-VM CPU data leak with a vendor/hypervisor fix is blocked on CPUs that still receive microcode.
2. **Only one of the four `#11369` defaults warrants a R4.3 default change:** `spec-ctrl=eager-fpu=1` on `release4.3` (not `main`/Xen 4.22, which removed lazy FPU in commit `70a6abd2cd` and rejects the option). Bare-metal Xeon E-2386G overhead is ~0% (<1%); AMD Zen overhead remains unmeasured in our lab.
3. **Corrections caught against earlier `XEN-11369-REVIEW` notes:**
   - Linux removed lazy FPU in **v4.10** (Dec 2016 pull request, commits `ca6938a1cd8a` and `c592b5734706`), not 4.9.
   - AMD's Hertzbleed bulletin is verified as **AMD-SB-1038** (`CVE-2022-23823`).
   - The IEEE S&P 2025 Hertzbleed follow-up is *Scheduled Disclosure* (Chun, Siu, Paccagnella, `doi:10.1109/sp61157.2025.00208`), exploiting Intel Thread Director hints (5x faster, no frequency scaling needed, SMT off) — not active in Xen today, but directly relevant if Xen adds HFI/Thread Director scheduling.
   - Hybrid-CPU cache literature now includes *Island+Reload* (Czerny et al., uASC '27), *CRADLE* (Bi et al., RAID '26), and Rauscher et al. (NDSS 2025 on Alder Lake), though still no published cross-VM key extraction specifically via E-core shared L2 under Xen.
   - Reconciled `EXP-11369-SIDECHAN` vs `11369-recheck`: HWP `performance` (`EPP=0`) did **not** close the 5 bps clock channel when the receiver sleeps between reads (59–64/64 in 9 runs); only fixed `desired:35` closed both receivers.
4. **Biggest real-world residual risks:** (a) EOL CPUs past vendor microcode ESU (2–4 hardware bugs/year, many microcode-only), (b) DRAM Rowhammer/ZenHammer on non-ECC/non-RFM RAM (cross-qube integrity risk), (c) E-core shared-L2 clustering on SMT-less Intel laptops (Arrow/Lunar/Panther Lake) lacking Xen leaf `0x1F` topology support, and (d) shared-silicon channels below Xen (L3 Prime+Probe, interconnect, DRAMA, frequency/power, cooperative covert channels).
5. **Public-prose reminder for Stage 2:** Strip internal host aliases (`perf3bm`, `perf2bm`, `aws3`) when authoring `docs/xen-cpu-sidechannel-evaluation.md`.

## Model Record (Per-Step Disclosure)

- **Source inspection (Qubes repos, Xen `RELEASE-4.19.6` & `4.22` trees, QSBs, prior lanes), read-only bare-metal telemetry collection, literature verification, and writing internal `ANALYSIS.md` / `SUMMARY.md` / `STATUS`:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`).
- **Refusal fallbacks:** None (0 refusals).
- **Subagents spawned:** None.
- **Public prose / submitted code written:** None (Stage 1 internal analysis only; user-facing tracker doc deferred to Stage 2 Claude Opus 5.5).
