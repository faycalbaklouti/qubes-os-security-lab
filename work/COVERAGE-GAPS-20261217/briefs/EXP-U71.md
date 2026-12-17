# EXP-U71: R4.4 hypervisor second pass: the guest-facing files EXP-U56 read by hunks, FRED beyond F01, and the Qubes commits on `dev-qubes`

| Field | Value |
|---|---|
| Rank | 5 |
| Coverage table rows | 95, 98 (new) |
| Finder model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Verifier model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Hosts | aws2 (source, Xen and XTF builds); aws3 (Bochs FRED emulation, EXP-U56's `scripts/bochs-build.sh`; nested Xen 4.22 for XTF); aws4 (R4.4 overlay of `/srv/e2e/base/base-r44dev-20261214.qcow2`) |
| Effort | 8 hours |
| Depends on | nothing for the reading; KVM hosts for the runs |
| Can run in parallel with | EXP-U67 and EXP-U68 (they own the December XSA classes on 4.22; don't repeat them), EXP-U69, EXP-U73 |

## Why it matters

R4.4 will ship Xen 4.22 or later, and EXP-U56 (15 Dec) was the first pass over the 1,337 changed functions between 4.19.6 and 4.22.0 in the Qubes build. It read 64 diffs in full and 68 only by changed hunks, commit list or gate, and the 68 hold the largest guest-facing changes: `xen/arch/x86/traps.c` (+907/-529, FRED), `x86/domain.c` (+349/-246), `common/domain.c` (+450/-109), `hvm/vmx/vmx.c` (+308/-196), `time.c` (+290/-144), `hvm/hvm.c` (+189/-185), `hvm/svm/svm.c` (+183/-190), `hvm/svm/vmcb.c` (+187/-7), `hvm/vmx/vmcs.c` (+149/-155), `domctl.c` (+177/-34, the `XSM_DM_PRIV` operations a stub domain reaches), `x86_64/entry.S` (+126/-81), `pv/emul-priv-op.c` (+89/-62), `mm/p2m.c` (+106/-11), `sched/core.c` (+72/-33), `hvm/mtrr.c`, `mm/hap/hap.c`, `pv/domain.c`, `physdev.c`, `mm/p2m-ept.c`, `viridian/viridian.c` and the CPU set-up files (`cpu/amd.c`, `cpu/intel.c`, `cpu/common.c`) that shape the guest's CPUID and MSR view. The rows for internal helpers and boot-time code (`percpu.c`, `vmap.c`, `symbols.c`, `version.c`, `numa.c`, decompressors, the console gate) can stay as they are.

FRED produced EXP-U56-F01: on ERETU with a #PF, Xen injects stale per-CPU event data, so a PV guest can see another domain's fault addresses (confirmed and widened by EXP-U56-ver to PV dom0 as the victim; held private for the user's decision under Xen's AI rules). FRED is on by default on AMD Zen 6 from 4.22, and the rest of the FRED entry and exit code was not searched for siblings.

QubesOS/xen `dev-qubes` is upstream `staging` of November 2026 plus 56 Qubes commits for the next release (coverage ledger: PARTIAL). EXP-U16 read the 64 patches of the `qubes-vmm-xen` `main` queue; nobody compared the two lists.

The attacker is any qube (HVM, PVH; a PV stub domain after a device-model compromise; opt-in PV qubes). The boundary is guest to Xen in R4.4.

## Already covered (read first, don't repeat)

- `R/EXP-U56/` (`covered-clean.md` per file, `notes/review-log.md`, the fuzzing pack, XTF results, `finding-01/` which is private: read it, don't copy its details into any file outside the lane), `R/EXP-U56-ver/` (F01 on five Xen binaries under Bochs, PV dom0 as victim), `R/EXP-U56-F01-WRITER-A2/`.
- `R/EXP-U16/` (the `main` patch queue), `R/N1-xen-fresh/` (XSA mapping of `dev-qubes`), `R/EXP-U34/` (R4.4 lab; XSA-524, 525, 535 and 543 missing from `rdevel`), tracker note EXP-U56-N02 (what 4.22.0-1.18 lacks after 4.22.1).
- EXP-U39 and EXP-U55 (MSI and IOMMU files, also at 4.22), and EXP-U67 and EXP-U68 for the December XSA classes.

## Scope

1. The guest-facing files of EXP-U56's hunk-read list named above: read every changed function in full with its callers and the entry points that reach it, on 4.22.0 with the Qubes `main` configuration, and on `stable-4.22` where it differs.
2. FRED: `x86_64/entry-fred.S`, the FRED handlers in `traps.c` (`entry_from_pv`, `handle_eretu_event`, the ERETS side, event data for #DB, NMI, #PF, #MC and #CP, nested events and double faults), the PV guest's view of FRED, and the `fred=` defaults on AMD and Intel. F01 itself is not re-reported.
3. `dev-qubes`: list the 56 Qubes commits (`git log origin/master..origin/dev-qubes` on `/srv/qubes-lab/repos/xen`, filtered to Qubes authors), match each against the `qubes-vmm-xen` `main` queue, and read any commit that the queue doesn't carry. Note the staging base after 4.22.1 only where it changes guest-reachable code that R4.4 might ship.

## Method

1. As EXP-U56: map each changed function to its entry points (hypercalls, VM exits, emulated instructions, MSR and CPUID intercepts, I/O and MMIO handlers) and note whether a new feature is on by default with Qubes' settings.
2. Read line by line, newest features first; check each candidate against `staging` and the XSA list.
3. XTF tests for candidates on nested Xen 4.22 (debug and release); Bochs with the Qubes 4.22 build for FRED candidates (EXP-U56's set-up); the R4.4 overlay for runtime checks that need the Qubes toolstack. Three arms for any finding.
4. Mark each of the 68 files with its new verdict in this lane's `covered-clean.md`, so the next plan can count them as read in full.

## Expected proof

`covered-clean.md` per file and per FRED path; XTF or Bochs logs in three arms; reports with the four grounds. Route: a Xen bug report without a patch, on the channel decided for EXP-U56-F01 (hold if undecided). FRED candidates also go on the hardware-only list (a FRED CPU) until someone with one runs them.

## Recommended models

Finder Gemini 4 Neon, verifier Claude Opus 5.5. EXP-U56's first pass ran on Opus, so a Gemini finder reads these 68 files with fresh eyes, and Gemini already reproduced F01 in EXP-U56-ver. Opus knows EXP-U56's entry-point map and checks the new verdicts against it. GPT 6.3 Astra is the third family if fallbacks blur the pairing.

## Standard lane rules

- Read the standing rules first: `/srv/lanes/AGENTS.md` and `/root/.omo/agent/AGENTS.md` (in every lane's context on aws2), and `/srv/lanes/rules/{BRIEF,EXP-RULES,PROOF-RULES,CLARITY-RULES,REVIEW-RULES}.md` on aws2. R below is `/srv/qubes-lab/runs/completion-20261212` on aws.
- Maintainer reviews first (user, 16 Dec): if a maintainer's review or question on our code in this lane's area is waiting, answer it before anything else, with no quality step skipped, and mark every queue item that answers one `"priority": "maintainer"`.
- Defensive audit under the Qubes OS threat model only, no weaponized PoC. A security finding names a realistic attacker and what they control, the boundary crossed, the affected setup (default or opt-in) and a demonstrated confidentiality, integrity or isolation break. Under our rules a DoS-only result is not a Qubes security issue; for Xen, Xen's own rules decide (EXP-U55-ver counted a guest-triggered host crash as Xen `sec`). Frame reliability and hardening bugs honestly.
- Keep evidence tiers apart (bare metal, nested Qubes lab, KVM VM, XTF or Bochs run, harness with sanitizers, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, the KSM state (`KSM on at L0` for nested labs; perf2bm and perf3bm have KSM off) and exact package versions or commit SHAs in every log. Anything a fix changes is shown in three arms: stock, fixed, reverted. A model or a harness is never called a live result.
- Duplicates before writing anything up: `/srv/qubes-lab/tracker/docs/submissions.md`, the tracker's `advisories/`, `proofs/`, `docs/` and `verification/` (for Xen: `verification/xen-recheck-2026-12-12/`), the JUDGE-QUEUE `items`, `claimed`, `done` and `held` dirs, `R/GITHUB-SNAPSHOT/INDEX.json`, the XSA list (xenbits) and the target's own tracker (a few anonymous API calls at most; on a rate limit, write what is missing into SUMMARY.md and go on). If ours or anyone's open item covers it, write `duplicate of <link>` in SUMMARY.md and stop that item.
- Non-security findings get tracker notes only (user decision, 14 Dec). Queue judge items only for verified security fixes and for replies we owe a maintainer. Every security item starts with its four grounds: who the attacker is and what they control, which boundary they cross, the precondition, and what was shown.
- Xen and Linux routes: Xen takes bug reports from us, not patches (Stefano Stabellini on xen-devel, 15 Dec). Xen's `AGENTS.md` asks AI-prepared security reports to go to security@xenproject.org first, and EXP-U56-F01 is held for the user's decision on that; follow the decision recorded by then, else hold the item the same way and say so in SUMMARY.md. Linux: verified security fixes only, as an anonymous `[RFC PATCH]` without `Signed-off-by:`; Linux Xen-driver security bugs go through the Xen security team, as XSA-544 to 547 did.
- Writing: load the skills qubes-code-quality, qubes-description-quality and clear-human-communication before the first read of a repository and before writing any note or proof README, and write `skills loaded: <names> <UTC time>` in the lane notes (again after any context compaction). Before any edit in a repository, read its guide under `qubes-code-quality/references/repos/`. Run `~/.omo/agent/skills/qubes-description-quality/tools/style-check` (`--kind issue` on proof READMEs and tracker notes, `--kind shape --git <checkout>` on any branch) and answer every WARN in SUMMARY.md.
- Models (user, 16 Dec): only Claude Opus 5.5, Fable 5.2 or Fable 5.1 writes code that could be submitted (patches, prototype fixes, the tests that come with a fix) and user-facing text such as proof READMEs. Gemini and GPT sessions analyse, verify, review and write harnesses, test scripts and internal notes; a Gemini or GPT finder leaves a `PATCH-SPEC.md` or `PROSE-SPEC.md` for a Claude writer and keeps going. In SUMMARY.md list each step with the model that did it, measured from your transcript, refusal-fallback turns included. A verifier counts as independent only if its family did none of the work it checks; if fallbacks moved a large share of the finder's turns to the verifier's family, say so and name GPT 6.3 Astra as the third-family check for the affected findings.
- Never post, push, comment, mail, edit the tracker, start subagents or post on Matrix. Don't touch `amd2`, the excluded AWS instance or `~/vultr`.
- Hosts: aws2 is shared by every lane's agent, so run builds and fuzzing on aws3 or aws4 when they answer. At 00:5x UTC on 17 Dec aws3, aws4 and e2e1 didn't answer ssh, the standing lab behind `ssh dom0` was gone (aws was rebuilt on 16 Dec) and perf2bm and perf3bm ran `xen-hypervisor-4.19.6-7`: check again at lane start. Before booting a private nested lab or starting a CPU-heavy job, run `ssh <host> sh /srv/e2e/scripts/lab-capacity.sh <GB>` and go ahead only on `CAPACITY OK` (on `CAPACITY WAIT`, try the other host or bare metal when no network is needed, and re-check every 10 minutes from a monitor). If no KVM host is available, finish the source work, leave the tests ready to run, and write STATUS `blocked: no KVM host for <what>`. On shared hosts use throwaway qubes named `e2e-exp-u71-*`, take `flock /root/e2e/LOCK` for any dom0 package or boot change, log it in `/root/e2e/SWAP.log` and leave `rpm -V` clean before releasing the lock; take `/root/e2e/LOCK.display` for tests on a bare-metal display. qrexec policy file names are lowercase. Never restart qubesd while another lane creates a qube. Remove every VM, qube, lab and scratch clone you created before you stop.
- Lane dir on aws: `R/EXP-U71/` with `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}` and, for anything to be published, `proof-for-publish/<owner__repo__topic>/` with a README written by a Claude model; check every file name with `git -C /srv/qubes-lab/tracker check-ignore -v proofs/<folder>/<path>` and rename what it prints. Keep only scratch under `/srv/lanes/EXP-U71/` on aws2. Print `WORKING: EXP-U71 - <phase>` before long passes. Write the one-line `STATUS` (`done` or `blocked: <reason>`) last.
