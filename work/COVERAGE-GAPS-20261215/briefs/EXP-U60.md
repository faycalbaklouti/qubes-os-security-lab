# EXP-U60: The eight Xen advisories published on 15 December: are R4.3.2 and R4.4 affected and patched

| Field | Value |
|---|---|
| Rank | 6 |
| Coverage table rows | 4 |
| Finder model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Verifier model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Hosts | aws2 (advisories from xenbits, the `qubes-vmm-xen` clones), perf3bm read only (installed and `security-testing` versions), the R4.4 base image on aws4 read only |
| Effort | 2 to 4 hours |
| Depends on | the advisories going public on 15 Dec at 12:00 UTC; drop this brief if the orchestrator's own re-check has already run |
| Can run in parallel with | everything else (read-only) |

## Why it matters

XSA-533, 534 and 536 to 541 were under embargo until 15 Dec at 12:00 UTC. EXP-U24 mapped XSA-1 to 551 against the R4.3.2 build tree and left scripts for the re-check (`scripts/x3.py`, `scripts/lx2.py`). The 14 Dec plan said the orchestrator had scheduled that run, but on 15 Dec at 02:00 UTC no record of the job was found in the tracker's `ops/` files.

The attacker and boundary depend on each advisory; most Xen advisories are guest to hypervisor or guest to dom0 toolstack. Users are exposed until Qubes ships fixed packages, so the question is simply which advisories affect Qubes configurations and whether the shipped and testing packages carry the fixes.

## Already covered (read first, don't repeat)

- `R/EXP-U24/` (XSA ledger, scripts), `R/EXP-U16/finding-01` (R4.4 `rdevel` lacks XSA-524, 525, 535 and 543), `R/EXP-U34/xsa/`, `R/N1-xen-fresh/` (XSA-542 and 548 to 551), `R/XEN-11325-CHECK/ANSWER.md` (14 Dec: `staging` `8deb1ca947a0`).

## Scope

The eight advisories (https://xenbits.xen.org/xsa/); `QubesOS/qubes-vmm-xen` `release4.3` and `main` (fetch); the QSBs in `qubes-secpack` and the Qubes security pages; `xen-hypervisor` and `xen-libs` versions in `current` and `security-testing` for R4.3 and in `rdevel`; the Linux side for any advisory that names Linux drivers.

## Method

1. Fetch the advisories and patches as soon as they are public. Run EXP-U24's scripts against both Qubes branches.
2. For each advisory: the affected Xen versions and configurations against what Qubes uses (PV, PVH, HVM, stub domains, the features enabled), whether the Qubes packages carry the fix, and whether a QSB covers it.
3. Re-check EXP-U16-01 on `rdevel`.
4. No exploit work. If an advisory affects R4.3 and no fixed package exists yet, write a tracker note; Qubes takes XSA fixes through its own process (no XSA-pull PRs on `main`: #229, #230).

## Expected proof

One table: advisory, affected Qubes configurations, fixed in which package (or not yet), QSB. Tracker notes for gaps.

## Recommended models

Finder Claude Opus 5.5, verifier Gemini 4 Neon. The work is reading advisories and patch trees, with little refusal risk. Gemini re-runs the applicability checks on its own.

## Standard lane rules

- Read the standing rules before starting: `/srv/lanes/AGENTS.md` and `/root/.omo/agent/AGENTS.md` (both in every lane's context on aws2), and the lane rules `/srv/lanes/rules/{BRIEF,EXP-RULES,PROOF-RULES,CLARITY-RULES,REVIEW-RULES}.md` on aws2 (copies under `R/` on aws, where R = `/srv/qubes-lab/runs/completion-20261212`).
- Defensive audit under the Qubes OS threat model only; no weaponized PoC. A security finding names a realistic attacker and what they control, the boundary crossed, the affected setup (default or opt-in) and a demonstrated confidentiality, integrity or isolation break. DoS-only results are non-security under our rules. Frame reliability, functional and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness with ASan or UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, the KSM state (`KSM on at L0` for nested labs, `KSM off` on perf2bm and perf3bm) and exact package versions or commit SHAs in every log. Anything a fix changes is shown in three arms: stock, fixed, reverted.
- Check for duplicates before writing anything up: `/srv/qubes-lab/tracker/docs/submissions.md`, the tracker's `advisories/`, `proofs/` and `docs/`, the JUDGE-QUEUE `items`, `claimed`, `done` and `held` dirs, `R/GITHUB-SNAPSHOT/INDEX.json`, and the upstream tracker (anonymous API, a few calls only). If ours or anyone's open item covers it, write `duplicate of <link>` in SUMMARY.md and stop that item.
- Non-security findings get tracker notes only (user decision, 14 Dec). Queue judge items only for verified security fixes and for replies we owe a maintainer. Every security item starts with its four grounds: who the attacker is and what they control, which boundary they cross, the precondition, and what was shown.
- Writing: load the skills qubes-code-quality, qubes-description-quality and clear-human-communication before the first read of a repository and before writing any note or proof README, and write `skills loaded: <names> <UTC time>` in the lane notes (again after any context compaction). Run `~/.omo/agent/skills/qubes-description-quality/tools/style-check` (`--kind issue` on proof READMEs and tracker notes, `--kind shape --git <checkout>` on any branch) and answer every WARN in SUMMARY.md.
- Models: a Gemini session may analyse, verify and write harnesses and internal notes, never submitted code or prose and never user-facing docs such as proof READMEs. Submitted patches are Claude Fable 5.2's (unavailable at the moment): leave a `PATCH-SPEC.md` for the writer and keep going; only write STATUS `blocked: needs a Fable/Opus writer: <what>` if the lane cannot finish without it. In SUMMARY.md, list each step with the model that did it, measured from your transcript, refusal-fallback turns included. A verifier counts as independent only if its family did none of the work it checks, by the transcripts.
- Never post, push, comment, mail, edit the tracker, start subagents or post on Matrix. Don't touch `amd2`, the instance `<aws-instance-id>` or `~/vultr`.
- Hosts: builds and source work on aws2; fuzzing campaigns and large builds on aws3 or aws4. Before booting a private nested lab or starting a CPU-heavy job there, run `ssh <host> sh /srv/e2e/scripts/lab-capacity.sh <GB>` and go ahead only on `CAPACITY OK` (on `CAPACITY WAIT`, try the other host, a standing lab, or bare metal when no network is needed; re-check every 10 minutes from a monitor). On shared hosts (perf2bm, perf3bm, the standing labs) use throwaway qubes named `e2e-exp-u60-*`, take `flock /root/e2e/LOCK` for any dom0 package or boot change, log it in `/root/e2e/SWAP.log` and leave `rpm -V` clean before releasing the lock; take `/root/e2e/LOCK.display` for tests on a bare-metal display. qrexec policy file names are lowercase. Never restart qubesd while another lane creates a qube. Remove every VM, qube, lab and scratch clone you created before you stop.
- Lane dir on aws: `R/EXP-U60/` with `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}` and, for anything to be published, `proof-for-publish/<owner__repo__topic>/` (its README written by a Claude model). Print `WORKING: EXP-U60 - <phase>` before long passes. Write the one-line `STATUS` (`done` or `blocked: <reason>`) last.
