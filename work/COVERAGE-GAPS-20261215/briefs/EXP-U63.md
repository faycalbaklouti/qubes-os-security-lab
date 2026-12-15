# EXP-U63: R4.4 features on main: an independent live re-run of EXP-U36's findings

| Field | Value |
|---|---|
| Rank | 9 |
| Coverage table rows | 33, with 30 |
| Lane model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) as the verifier |
| Third family | GPT 6.3 Astra (`openai/gpt-6.3-astra`) as a third-family reader of finding 01 |
| Hosts | aws4 (an overlay of the EXP-U34 R4.4 base image `/srv/e2e/base/base-r44dev-20261214.qcow2`, 16 GiB; capacity check first) |
| Effort | 5 to 7 hours |
| Depends on | nothing |
| Can run in parallel with | EXP-U55, EXP-U57, EXP-U59, EXP-U62; one aws4 lab slot at a time with EXP-U58 and EXP-U65 |

## Why it matters

EXP-U36 (14 Dec) ran the R4.4 features on main live: deferred template changes, the `qubes.Log` service, QubesDB `vm-config`, preloaded disposables and other main-only qubesd changes. It found one security issue and five bugs. 01 (`sec:low`): the first `template` change on a running qube flips the Whonix and Kicksecure tags (`anon-vm`, `sdwdate-gui-client`) at once, although the qube keeps running its old system until shutdown, so tag-based policy changes under it (`qubes.GetDate` went from refused to answered; `qubes.OpenURL` from `deny` to `ask`). 02 (`bug:mid`): starting a disposable from a disposable template that has a deferred template change writes an invalid `active_template` into `qubes.xml`, and qubesd then fails to start.

EXP-U36-ver is blocked: "Gemini ran the new lab tests and also contributed to the original audit. The separate GPT review covers the saved evidence, not a third-family live run." Claude Fable found 01 and 02 in its live runs; Gemini models found 03 to 06 and analysed 01. So no live run of these findings comes from a family that did none of the finding work.

The attacker for 01 is an untrusted process in a running qube that makes its own qrexec calls, after an administrator changes the qube's template across trust roles while it runs. The boundary is the dom0 policy that decides which cross-qube calls that qube may make.

## Already covered (read first, don't repeat)

- `R/EXP-U36/` (`SUMMARY.md`, `finding-01..06/` with `patch/PATCH-SPEC.md`, `logs/`, the ASan harness) and `R/EXP-U36-ver/` (`logs/f01_extracted.log`, `f01b_policy.log`, `f02.log` to `f06.log`, `followup.log`, the installed-file comparison).
- `R/EXP-U34/LAB.md` (how to boot an overlay of the base image), UPSTREAM-DELTA-REVIEW-20261214 and its verifier (the reboot-request feature of qubes-core-admin#810), N2-core-fresh.

## Scope

`qubes-core-admin` `main` (fetch; `a9419362` on 14 Dec) as installed on the R4.4 lab (`qubes-core-dom0-4.4.1-1.96`; check for newer packages in `rdevel` and record any change against main), `qubes-core-admin-addon-whonix` `cc2b3689` and `qubes-core-admin-addon-kicksecure` `a889f199`, `qubes-core-agent-linux` `main` (`vm-log.c`), QubesDB `vm-config`.

## Method

1. Write your own scripts from the finding reports, not from EXP-U36's or EXP-U36-ver's, and boot a fresh overlay.
2. 01 first: a running AppVM on whonix-workstation-18, the template changed to a Fedora template while it runs, then its `qubes.GetDate`, `qubes.OpenURL` and `qubes.OpenInVM` calls and the policy decisions, before and after shutdown; the reverse direction for a Fedora qube; the Kicksecure case on a Kicksecure or feature-flagged qube. Then the fix from `finding-01/patch/PATCH-SPEC.md` as a test-only change, and reverted.
3. 02 to 06 in the same way, one finding at a time.
4. For each verdict, say which tier it rests on and whether it matches, narrows or refutes the earlier lanes.

## Expected proof

A verdict table with tiers, logs with boot_id (KSM on at L0, nested). For 01, if it holds: a planned issue text for the writer (four grounds first; R4.4 is unreleased, and the priority judge decides whether it is worth filing before release). 02 to 06 stay tracker notes (non-security).

## Recommended models

Claude Opus 5.5 runs the live re-runs. No Anthropic model ran a live arm in EXP-U36-ver, and 03 to 06 came from Gemini, so for those four the re-run is independent. For 01 and 02, Claude Fable (also Anthropic) did the first live runs, so an Opus re-run is same-family there: record that, and let GPT 6.3 Astra, which took no part in finding them, read the code and the logs of 01 and 02 as the third family.

## Standard lane rules

- Read the standing rules before starting: `/srv/lanes/AGENTS.md` and `/root/.omo/agent/AGENTS.md` (both in every lane's context on aws2), and the lane rules `/srv/lanes/rules/{BRIEF,EXP-RULES,PROOF-RULES,CLARITY-RULES,REVIEW-RULES}.md` on aws2 (copies under `R/` on aws, where R = `/srv/qubes-lab/runs/completion-20261212`).
- Defensive audit under the Qubes OS threat model only; no weaponized PoC. A security finding names a realistic attacker and what they control, the boundary crossed, the affected setup (default or opt-in) and a demonstrated confidentiality, integrity or isolation break. DoS-only results are non-security under our rules. Frame reliability, functional and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness with ASan or UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, the KSM state (`KSM on at L0` for nested labs, `KSM off` on perf2bm and perf3bm) and exact package versions or commit SHAs in every log. Anything a fix changes is shown in three arms: stock, fixed, reverted.
- Check for duplicates before writing anything up: `/srv/qubes-lab/tracker/docs/submissions.md`, the tracker's `advisories/`, `proofs/` and `docs/`, the JUDGE-QUEUE `items`, `claimed`, `done` and `held` dirs, `R/GITHUB-SNAPSHOT/INDEX.json`, and the upstream tracker (anonymous API, a few calls only). If ours or anyone's open item covers it, write `duplicate of <link>` in SUMMARY.md and stop that item.
- Non-security findings get tracker notes only (user decision, 14 Dec). Queue judge items only for verified security fixes and for replies we owe a maintainer. Every security item starts with its four grounds: who the attacker is and what they control, which boundary they cross, the precondition, and what was shown.
- Writing: load the skills qubes-code-quality, qubes-description-quality and clear-human-communication before the first read of a repository and before writing any note or proof README, and write `skills loaded: <names> <UTC time>` in the lane notes (again after any context compaction). Run `~/.omo/agent/skills/qubes-description-quality/tools/style-check` (`--kind issue` on proof READMEs and tracker notes, `--kind shape --git <checkout>` on any branch) and answer every WARN in SUMMARY.md.
- Models: a Gemini session may analyse, verify and write harnesses and internal notes, never submitted code or prose and never user-facing docs such as proof READMEs. Submitted patches are Claude Fable 5.2's (unavailable at the moment): leave a `PATCH-SPEC.md` for the writer and keep going; only write STATUS `blocked: needs a Fable/Opus writer: <what>` if the lane cannot finish without it. In SUMMARY.md, list each step with the model that did it, measured from your transcript, refusal-fallback turns included. A verifier counts as independent only if its family did none of the work it checks, by the transcripts.
- Never post, push, comment, mail, edit the tracker, start subagents or post on Matrix. Don't touch `amd2`, the instance `<aws-instance-id>` or `~/vultr`.
- Hosts: builds and source work on aws2; fuzzing campaigns and large builds on aws3 or aws4. Before booting a private nested lab or starting a CPU-heavy job there, run `ssh <host> sh /srv/e2e/scripts/lab-capacity.sh <GB>` and go ahead only on `CAPACITY OK` (on `CAPACITY WAIT`, try the other host, a standing lab, or bare metal when no network is needed; re-check every 10 minutes from a monitor). On shared hosts (perf2bm, perf3bm, the standing labs) use throwaway qubes named `e2e-exp-u63-*`, take `flock /root/e2e/LOCK` for any dom0 package or boot change, log it in `/root/e2e/SWAP.log` and leave `rpm -V` clean before releasing the lock; take `/root/e2e/LOCK.display` for tests on a bare-metal display. qrexec policy file names are lowercase. Never restart qubesd while another lane creates a qube. Remove every VM, qube, lab and scratch clone you created before you stop.
- Lane dir on aws: `R/EXP-U63/` with `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}` and, for anything to be published, `proof-for-publish/<owner__repo__topic>/` (its README written by a Claude model). Print `WORKING: EXP-U63 - <phase>` before long passes. Write the one-line `STATUS` (`done` or `blocked: <reason>`) last.
