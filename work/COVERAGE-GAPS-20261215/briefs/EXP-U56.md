# EXP-U56: Xen 4.20 to 4.22: the guest-reachable code that R4.4 will ship

| Field | Value |
|---|---|
| Rank | 2 |
| Coverage table rows | 95 (new), 1, 32 |
| Finder model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Verifier model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Hosts | aws2 (clones, diffs, builds), aws3 or aws4 for the fuzzing campaigns (capacity check first), aws3 nested Xen 4.22.0 for XTF, aws4 overlay of the R4.4 base image `/srv/e2e/base/base-r44dev-20261214.qcow2` (16 GiB) for live checks |
| Effort | 14 to 18 hours; can be split into EXP-U56a and EXP-U56b (see Scope) that run in parallel |
| Depends on | nothing (the R4.4 base image from EXP-U34 exists) |
| Can run in parallel with | EXP-U55, EXP-U57, EXP-U58; its live part shares aws4 with EXP-U58, EXP-U63 and EXP-U65 |

## Why it matters

R4.4 will ship Xen 4.22 or later; the development repository already has `xen-hypervisor-4.22.0-1.18`. From then on every qube's boundary to the hypervisor runs on code that changed in 3,039 upstream commits since 4.19.6, the version R4.3.2 ships. The audit read 4.19 line by line (ledgers s1 and s1b, then EXP-U39 for MSI and IOMMU). For R4.4 it checked only the Qubes patch queue (EXP-U16), the XSA mapping (N1-xen-fresh, EXP-U24, EXP-U34) and the 15 MSI and IOMMU files EXP-U39 compared against staging. Nobody read the rest of the new upstream code against the Qubes threat model.

The attacker is any qube, HVM or PVH, and a stub domain that a compromised HVM qube controls. The boundary is guest to Xen. Bugs found now can be fixed upstream before R4.4 reaches users.

## Already covered (read first, don't repeat)

- Ledgers s1 and s1b and `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md` (4.19 line by line); EXP-U4, EXP-U4-xen-e2e, EXP-U19, EXP-U19-ver, EXP-U26 (guest and stub-domain gates on shipped 4.19).
- EXP-U39 and EXP-U39-ver: the 15 MSI, MSI-X and IOMMU files at 4.19.6 and staging `fd1959f8f6f5`. Don't re-read those files.
- EXP-U16: the Qubes patch queue on `main` (`qubes-vmm-xen` `9b0525df`, 64 spec patches). N1-xen-fresh: XSA mapping and the `dev-qubes` branch. EXP-U34: the R4.4 lab, and XSA-524, 525, 535 and 543 missing from `rdevel`'s 4.22.0-1.18.

## Scope

`RELEASE-4.19.6..RELEASE-4.22.0` of upstream Xen, limited to code built with the Qubes `main` configuration (`qubes-vmm-xen` `main`, the `config` used by the spec) and reachable from a guest or a stub domain, plus `stable-4.22` after 4.22.0 (what `rdevel` lacks). Measured on 15 Dec in an existing clone:

| Path | Lines added / removed |
|---|---|
| `xen/arch/x86/hvm` (with `vmx`, `svm`, `viridian`) | +2,378 / -1,555 (`svm` alone +1,064 / -494) |
| `xen/arch/x86/traps.c` | +907 / -529 |
| `xen/arch/x86/cpu` | +1,442 / -1,405 |
| `xen/arch/x86/mm` | +1,199 / -1,020 |
| `xen/arch/x86/x86_emulate` | +265 / -337 |
| `xen/arch/x86/domain.c`, `msr.c`, `cpuid.c`, `spec_ctrl.c`, `pv/`, `physdev.c`, `domctl.c` | +1,292 / -698 |
| `xen/common/domain.c`, `memory.c`, `event_channel.c`, `grant_table.c`, `sched/`, `domctl.c`, `vm_event.c` | +1,118 / -406 |
| `xen/drivers/passthrough` (EXP-U39's files included in the count), `xen/drivers/vpci` | +2,160 / -1,159 in total; vPCI is used by PVH dom0, which Qubes doesn't run: check whether any domU path reaches it |

Split for two lanes: EXP-U56a takes `arch/x86/hvm` (VMX, SVM, viridian, vLAPIC, emulation glue), `x86_emulate`, `msr.c`, `cpuid.c`, `traps.c` and `cpu/`. EXP-U56b takes `pv/`, `mm/` (p2m, shadow, HAP), the common code, and passthrough outside EXP-U39's files.

## Method

1. Build the file and function list from the configuration Qubes uses and map each changed function to its entry points: hypercalls, VM exits, emulated instructions, MSR and CPUID intercepts, I/O ports and MMIO handlers. Note for each new feature whether it is on by default with Qubes' settings.
2. Read the changed guest-reachable functions line by line, newest features first. For each candidate, check `staging` (fixed upstream since?) and the XSA list.
3. Fuzz with Xen's own harnesses under `tools/fuzz/` (the x86 instruction emulator and, if present in both versions, the CPU policy fuzzer) built with libFuzzer and ASan for 4.19.6 and 4.22.0: 6 hours each on 8 cores; triage every crash against both versions.
4. Run the XTF suite on nested Xen 4.22.0 (built as `rdevel` builds it) and on 4.19.6-7, compare, and add a small XTF test (benign probe) for each candidate.
5. Re-run each candidate from a throwaway qube on the R4.4 overlay: stock, patched, reverted.

## Expected proof

A per-file verdict table in `covered-clean.md` (read, guard that holds, line), fuzz statistics, the XTF comparison, and for each finding three arms with boot_id. A finding that meets the claim bar gets a proof folder and a bug-report text for xen-devel or security@xenproject.org as the Xen security policy directs, without a patch (Stefano Stabellini, 15 Dec), four grounds first. A bug already fixed in `staging` or `stable-4.22` becomes a note that `rdevel` needs that fix (no XSA-pull PRs on `qubes-vmm-xen` `main`: maintainers' request in #229 and #230).

## Recommended models

Finder Claude Opus 5.5, verifier Gemini 4 Neon. The work is a long source review where precision per line matters, and Opus did the most careful Xen source re-checks in round 3 (EXP-U39-ver, EXP-U49-ver). Gemini re-runs every live, XTF and fuzz result independently. If Opus declines turns and the Gemini fallback answers part of the finder work, those parts need an Anthropic verifier: check the finder's transcript before the verification starts.

## Standard lane rules

- Read the standing rules before starting: `/srv/lanes/AGENTS.md` and `/root/.omo/agent/AGENTS.md` (both in every lane's context on aws2), and the lane rules `/srv/lanes/rules/{BRIEF,EXP-RULES,PROOF-RULES,CLARITY-RULES,REVIEW-RULES}.md` on aws2 (copies under `R/` on aws, where R = `/srv/qubes-lab/runs/completion-20261212`).
- Defensive audit under the Qubes OS threat model only; no weaponized PoC. A security finding names a realistic attacker and what they control, the boundary crossed, the affected setup (default or opt-in) and a demonstrated confidentiality, integrity or isolation break. DoS-only results are non-security under our rules. Frame reliability, functional and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness with ASan or UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, the KSM state (`KSM on at L0` for nested labs, `KSM off` on perf2bm and perf3bm) and exact package versions or commit SHAs in every log. Anything a fix changes is shown in three arms: stock, fixed, reverted.
- Check for duplicates before writing anything up: `/srv/qubes-lab/tracker/docs/submissions.md`, the tracker's `advisories/`, `proofs/` and `docs/`, the JUDGE-QUEUE `items`, `claimed`, `done` and `held` dirs, `R/GITHUB-SNAPSHOT/INDEX.json`, and the upstream tracker (anonymous API, a few calls only). If ours or anyone's open item covers it, write `duplicate of <link>` in SUMMARY.md and stop that item.
- Non-security findings get tracker notes only (user decision, 14 Dec). Queue judge items only for verified security fixes and for replies we owe a maintainer. Every security item starts with its four grounds: who the attacker is and what they control, which boundary they cross, the precondition, and what was shown.
- Writing: load the skills qubes-code-quality, qubes-description-quality and clear-human-communication before the first read of a repository and before writing any note or proof README, and write `skills loaded: <names> <UTC time>` in the lane notes (again after any context compaction). Run `~/.omo/agent/skills/qubes-description-quality/tools/style-check` (`--kind issue` on proof READMEs and tracker notes, `--kind shape --git <checkout>` on any branch) and answer every WARN in SUMMARY.md.
- Models: a Gemini session may analyse, verify and write harnesses and internal notes, never submitted code or prose and never user-facing docs such as proof READMEs. Submitted patches are Claude Fable 5.2's (unavailable at the moment): leave a `PATCH-SPEC.md` for the writer and keep going; only write STATUS `blocked: needs a Fable/Opus writer: <what>` if the lane cannot finish without it. In SUMMARY.md, list each step with the model that did it, measured from your transcript, refusal-fallback turns included. A verifier counts as independent only if its family did none of the work it checks, by the transcripts.
- Never post, push, comment, mail, edit the tracker, start subagents or post on Matrix. Don't touch `amd2`, the instance `<aws-instance-id>` or `~/vultr`.
- Hosts: builds and source work on aws2; fuzzing campaigns and large builds on aws3 or aws4. Before booting a private nested lab or starting a CPU-heavy job there, run `ssh <host> sh /srv/e2e/scripts/lab-capacity.sh <GB>` and go ahead only on `CAPACITY OK` (on `CAPACITY WAIT`, try the other host, a standing lab, or bare metal when no network is needed; re-check every 10 minutes from a monitor). On shared hosts (perf2bm, perf3bm, the standing labs) use throwaway qubes named `e2e-exp-u56-*`, take `flock /root/e2e/LOCK` for any dom0 package or boot change, log it in `/root/e2e/SWAP.log` and leave `rpm -V` clean before releasing the lock; take `/root/e2e/LOCK.display` for tests on a bare-metal display. qrexec policy file names are lowercase. Never restart qubesd while another lane creates a qube. Remove every VM, qube, lab and scratch clone you created before you stop.
- Lane dir on aws: `R/EXP-U56/` with `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}` and, for anything to be published, `proof-for-publish/<owner__repo__topic>/` (its README written by a Claude model). Print `WORKING: EXP-U56 - <phase>` before long passes. Write the one-line `STATUS` (`done` or `blocked: <reason>`) last.
