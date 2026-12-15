# EXP-U57: CPU side channels: an independent check of the numbers we posted on qubes-issues#11369

| Field | Value |
|---|---|
| Rank | 3 |
| Coverage table rows | 5 |
| Lane model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Second family | the lane itself is the verifier; a new finding it makes gets a check by the other family |
| Hosts | perf3bm (bare metal, KSM off; one-shot boots with GRUB `next_entry` under `/root/e2e/LOCK`), perf2bm for a second machine if needed, aws2 (Xen 4.19.6 and 4.22.0 sources), aws3 nested only for the 4.22 topology boot |
| Effort | 6 to 8 hours |
| Depends on | nothing |
| Can run in parallel with | EXP-U56, EXP-U58, EXP-U60; not at the same time as another lane's reboot or lock on the same bare-metal host (EXP-U55's bare-metal step, EXP-U59, EXP-U61, EXP-U62) |

## Why it matters

EXP-11369-SIDECHAN (14 Dec) measured four items of qubes-issues#11369 on bare metal, and a judge posted the numbers as our comment on that issue (comment 7690500383; proof `proofs/QubesOS__qubes-issues__11369-xen-mitigations/README.md` at tracker `99b92ef5`). No verifier lane ever ran. The judge checked every number against the raw logs, which shows the logs match the comment, not that the measurements are right.

Two results bear on Qubes defaults. First, with lazy FPU a qube could see another qube's YMM activity through `XGETBV(1)`: 64 of 64 bits of a covert message at 20 bit/s, and 20 of 20 correct calls on whether the other qube ran AVX2 or OpenSSL SHA-512 code. Stock Xen turns eager FPU on for Intel Family 6, but by `should_use_eager_fpu()` not for AMD Family 25 or non-Family-6 Intel, so stock R4.3.2 on such AMD machines would be exposed. Second, on Rocket Lake the HWP frequency channel crossed cores at 5 bit/s even with `cpufreq=hwp:hdc=no`, and closed only with EPP 0 or a fixed P-state.

The attacker is a qube that shares a CPU core (lazy FPU) or a package (HWP) with a victim qube. The boundary is cross-qube confidentiality through microarchitectural state. The XINUSE result is an activity signal, not data, and the HWP result is a covert channel between cooperating qubes, which the Qubes threat model treats differently from a side channel against a victim.

## Already covered (read first, don't repeat)

- `R/EXP-11369-SIDECHAN/` (`SUMMARY.md`, `comment-11369.md`, `logs/`, `nested/`, `proof/`, `src/`) and `R/JQ-11369/` (the judgement).
- `audit/tcb/novel-microarchitectural-flaws-qubes-xen.md` (second pass, no security impact shown); EXP-U24 (13 Dec: `smt=off`, no mitigation switched off except the documented `ept=exec-sp`).

## Scope

1. The four items as posted: lazy FPU (`spec-ctrl=eager-fpu`), Intel HWP and HDC (`cpufreq=hwp`, EPP), `spec-ctrl=lock-harden` overhead, and CPUID leaf 0x1F topology.
2. Xen 4.19.6 and 4.22.0: `xen/arch/x86/spec_ctrl.c` (`should_use_eager_fpu()`), `vcpu_restore_fpu_nonlazy()` and the XSAVE code, `xen/arch/x86/acpi/cpufreq/hwp.c`, and `detect_extended_topology()` in `xen/arch/x86/cpu/common.c`. The Xen command line Qubes installs by default.

## Method

1. Read the decision code in both versions and write down which CPUs get lazy FPU by default on R4.3.2 and on R4.4.
2. Write your own probes from the proof README's description, not from the finder's binaries, and compare with the finder's only afterwards. Use benign data only.
3. Lazy FPU on perf3bm in three arms: stock (eager), one boot with `spec-ctrl=eager-fpu=0`, stock again. Covert and passive cases, two throwaway qubes pinned to one pCPU.
4. HWP with `smt=off` and the two qubes on separate cores: stock EPP 128, `xenpm set-cpufreq-cppc performance`, back to stock.
5. Lock-hardening overhead: repeated runs, report the spread, not only the mean.
6. Leaf 0x1F: read 4.22.0; boot it on a nested multi-die topology only if that is cheap.
7. Compare each of your numbers with the posted comment and list every difference.

## Expected proof

A verdict table (item, confirmed, corrected or refuted, your number next to the posted one), with logs, boot_ids and KSM state. If a posted number doesn't hold, write a corrected text for our own comment and queue it as an in-place edit (the kind EXP-11352-ORDER used): a wrong public claim of ours is a correction we owe. The text is written by a Claude model. Say plainly what needs hardware we don't have: bare-metal AMD Zen (where lazy FPU is the default) and an Intel 12th to 15th generation hybrid CPU.

## Recommended models

This is a verification lane: Claude Opus 5.5 runs it. The finder's model is not recorded: there is no EXP-11369-SIDECHAN transcript on aws2 and its lane dir names no model. The judge that checked and posted the numbers ran on Gemini 4 Neon after Opus declined its intake. Before dispatch, the orchestrator should look up the finder's transcript; if the finder ran on Anthropic, run this lane on Gemini 4 Neon instead.

## Standard lane rules

- Read the standing rules before starting: `/srv/lanes/AGENTS.md` and `/root/.omo/agent/AGENTS.md` (both in every lane's context on aws2), and the lane rules `/srv/lanes/rules/{BRIEF,EXP-RULES,PROOF-RULES,CLARITY-RULES,REVIEW-RULES}.md` on aws2 (copies under `R/` on aws, where R = `/srv/qubes-lab/runs/completion-20261212`).
- Defensive audit under the Qubes OS threat model only; no weaponized PoC. A security finding names a realistic attacker and what they control, the boundary crossed, the affected setup (default or opt-in) and a demonstrated confidentiality, integrity or isolation break. DoS-only results are non-security under our rules. Frame reliability, functional and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness with ASan or UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, the KSM state (`KSM on at L0` for nested labs, `KSM off` on perf2bm and perf3bm) and exact package versions or commit SHAs in every log. Anything a fix changes is shown in three arms: stock, fixed, reverted.
- Check for duplicates before writing anything up: `/srv/qubes-lab/tracker/docs/submissions.md`, the tracker's `advisories/`, `proofs/` and `docs/`, the JUDGE-QUEUE `items`, `claimed`, `done` and `held` dirs, `R/GITHUB-SNAPSHOT/INDEX.json`, and the upstream tracker (anonymous API, a few calls only). If ours or anyone's open item covers it, write `duplicate of <link>` in SUMMARY.md and stop that item.
- Non-security findings get tracker notes only (user decision, 14 Dec). Queue judge items only for verified security fixes and for replies we owe a maintainer. Every security item starts with its four grounds: who the attacker is and what they control, which boundary they cross, the precondition, and what was shown.
- Writing: load the skills qubes-code-quality, qubes-description-quality and clear-human-communication before the first read of a repository and before writing any note or proof README, and write `skills loaded: <names> <UTC time>` in the lane notes (again after any context compaction). Run `~/.omo/agent/skills/qubes-description-quality/tools/style-check` (`--kind issue` on proof READMEs and tracker notes, `--kind shape --git <checkout>` on any branch) and answer every WARN in SUMMARY.md.
- Models: a Gemini session may analyse, verify and write harnesses and internal notes, never submitted code or prose and never user-facing docs such as proof READMEs. Submitted patches are Claude Fable 5.2's (unavailable at the moment): leave a `PATCH-SPEC.md` for the writer and keep going; only write STATUS `blocked: needs a Fable/Opus writer: <what>` if the lane cannot finish without it. In SUMMARY.md, list each step with the model that did it, measured from your transcript, refusal-fallback turns included. A verifier counts as independent only if its family did none of the work it checks, by the transcripts.
- Never post, push, comment, mail, edit the tracker, start subagents or post on Matrix. Don't touch `amd2`, the instance `<aws-instance-id>` or `~/vultr`.
- Hosts: builds and source work on aws2; fuzzing campaigns and large builds on aws3 or aws4. Before booting a private nested lab or starting a CPU-heavy job there, run `ssh <host> sh /srv/e2e/scripts/lab-capacity.sh <GB>` and go ahead only on `CAPACITY OK` (on `CAPACITY WAIT`, try the other host, a standing lab, or bare metal when no network is needed; re-check every 10 minutes from a monitor). On shared hosts (perf2bm, perf3bm, the standing labs) use throwaway qubes named `e2e-exp-u57-*`, take `flock /root/e2e/LOCK` for any dom0 package or boot change, log it in `/root/e2e/SWAP.log` and leave `rpm -V` clean before releasing the lock; take `/root/e2e/LOCK.display` for tests on a bare-metal display. qrexec policy file names are lowercase. Never restart qubesd while another lane creates a qube. Remove every VM, qube, lab and scratch clone you created before you stop.
- Lane dir on aws: `R/EXP-U57/` with `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}` and, for anything to be published, `proof-for-publish/<owner__repo__topic>/` (its README written by a Claude model). Print `WORKING: EXP-U57 - <phase>` before long passes. Write the one-line `STATUS` (`done` or `blocked: <reason>`) last.
