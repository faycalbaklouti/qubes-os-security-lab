# EXP-U61: The qubesos Ansible collection: finish the verification of EXP-U45's two security findings

| Field | Value |
|---|---|
| Rank | 7 |
| Coverage table rows | 63, with 62 and 81 |
| Lane model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) as the verifier |
| Refusal fallback | GPT 6.3 Astra (`openai/gpt-6.3-astra`) for source-tier steps after a refusal, never a Google model |
| Hosts | a private nested lab on aws3 or aws4 for the restore run (a restore creates qubes), or perf3bm under `/root/e2e/LOCK` as EXP-U45 used it |
| Effort | 5 to 7 hours |
| Depends on | dispatch only if EXP-U45-ver (running again since 14 Dec 23:24 UTC) ends blocked or leaves finding 01 or 02 open; then start from its files |
| Can run in parallel with | EXP-U55, EXP-U56, EXP-U58, EXP-U59 |

## Why it matters

EXP-U45 (14 Dec) found two security issues in Qubes' Ansible tooling. 01 (`sec:mid`, QubesOS/qubes-ansible): `QubesPlayExecutor._start_mgmt_disp_vm()` reuses any qube named `disp-mgmt-<target>` without checking that it is an internal, offline disposable, and the policy helper grants it `qubes.VMRootShell`. The proposed attacker is an untrusted backup restored in paranoid mode that carries a qube with that name; the next playbook run would then hand it root in the target. 02 (`sec:low`, QubesOS/qubes-ansible-collections): the split-gpg role writes `qubes.GpgImportKey` as `allow`, so any client of a shared vault can import keys into the vault's keyring with no prompt.

Both PR items are held. The verifier, EXP-U45-ver, stopped on provider refusals and transport errors in every turn from 15:39 to 20:27 UTC, and its partial file says: 01's planted qube was made with `qvm-create` in dom0, so the attacker step is not shown, and the files meant to show stolen vars and vault secrets print "No such file or directory". 02 was checked by source only.

## Already covered (read first, don't repeat)

- `R/EXP-U45/` (findings 01 to 04, `execution-and-copy-map.md`, `triage.md`, both proof folders) and `R/EXP-U45-ver/` (partial). The held items `JUDGE-QUEUE/held/EXP-U45-*.md` and their `items/` manifests.
- QubesOS/qubes-issues#11412 and QubesOS/qubes-mgmt-salt#50 (the Salt version of 01); EXP-U23-ver (paranoid restore and the `backup-restore-*` tags); EXP-U41-01 (another paranoid-restore path).

## Scope

`QubesOS/qubes-ansible` `main` (`81a852b5` on 14 Dec, shipped as `qubes-ansible-1.4.3`) and `QubesOS/qubes-ansible-collections` `main` (`71aa2456`, `qubes-ansible-setup-0.2.0`); `qubes-core-admin-client` restore code (`qubesadmin/backup/restore.py`) for how restored qube names are handled in paranoid mode.

## Method

1. 01: make a real backup that contains a qube named `disp-mgmt-<target>` (an AppVM with the agent script in `/rw/usrlocal`), restore it with `qvm-backup-restore --paranoid-mode` on a fresh lab, and record what name and properties it gets. Then run a playbook against the target: stock, with the finder's fix, reverted. Check exactly which files and variables reach the reused qube.
2. Duplicate check for 01: does a general fix for restored names (in qubes-core-admin-client or core-admin) exist or is one proposed? If so, 01 is a duplicate of it.
3. 02: two clients of one vault, the stock role, the `ask` variant, reverted; record whether an import needs a prompt, and run `verify-split-gpg.yml` as the regression.
4. Work as the resume note of EXP-U45-ver asks: one finding at a time, as a correctness review of what each function receives and produces, short tool output, no attack narratives.

## Expected proof

A verdict table with the tier of each verdict, three-arm logs, and for each confirmed security finding a corrected queue item with its four grounds (the held finder versions must not be used). The proof READMEs are written by a Claude model.

## Recommended models

Claude Opus 5.5 runs this verification. EXP-U45's finder work was mostly Gemini 4 Neon and Carbon (about three quarters of its assistant messages), with Opus for the start, so a Google model can't verify it. Set the lane's refusal fallback to GPT 6.3 Astra and keep Google out of it, as EXP-U45-ver did.

## Standard lane rules

- Read the standing rules before starting: `/srv/lanes/AGENTS.md` and `/root/.omo/agent/AGENTS.md` (both in every lane's context on aws2), and the lane rules `/srv/lanes/rules/{BRIEF,EXP-RULES,PROOF-RULES,CLARITY-RULES,REVIEW-RULES}.md` on aws2 (copies under `R/` on aws, where R = `/srv/qubes-lab/runs/completion-20261212`).
- Defensive audit under the Qubes OS threat model only; no weaponized PoC. A security finding names a realistic attacker and what they control, the boundary crossed, the affected setup (default or opt-in) and a demonstrated confidentiality, integrity or isolation break. DoS-only results are non-security under our rules. Frame reliability, functional and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness with ASan or UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, the KSM state (`KSM on at L0` for nested labs, `KSM off` on perf2bm and perf3bm) and exact package versions or commit SHAs in every log. Anything a fix changes is shown in three arms: stock, fixed, reverted.
- Check for duplicates before writing anything up: `/srv/qubes-lab/tracker/docs/submissions.md`, the tracker's `advisories/`, `proofs/` and `docs/`, the JUDGE-QUEUE `items`, `claimed`, `done` and `held` dirs, `R/GITHUB-SNAPSHOT/INDEX.json`, and the upstream tracker (anonymous API, a few calls only). If ours or anyone's open item covers it, write `duplicate of <link>` in SUMMARY.md and stop that item.
- Non-security findings get tracker notes only (user decision, 14 Dec). Queue judge items only for verified security fixes and for replies we owe a maintainer. Every security item starts with its four grounds: who the attacker is and what they control, which boundary they cross, the precondition, and what was shown.
- Writing: load the skills qubes-code-quality, qubes-description-quality and clear-human-communication before the first read of a repository and before writing any note or proof README, and write `skills loaded: <names> <UTC time>` in the lane notes (again after any context compaction). Run `~/.omo/agent/skills/qubes-description-quality/tools/style-check` (`--kind issue` on proof READMEs and tracker notes, `--kind shape --git <checkout>` on any branch) and answer every WARN in SUMMARY.md.
- Models: a Gemini session may analyse, verify and write harnesses and internal notes, never submitted code or prose and never user-facing docs such as proof READMEs. Submitted patches are Claude Fable 5.2's (unavailable at the moment): leave a `PATCH-SPEC.md` for the writer and keep going; only write STATUS `blocked: needs a Fable/Opus writer: <what>` if the lane cannot finish without it. In SUMMARY.md, list each step with the model that did it, measured from your transcript, refusal-fallback turns included. A verifier counts as independent only if its family did none of the work it checks, by the transcripts.
- Never post, push, comment, mail, edit the tracker, start subagents or post on Matrix. Don't touch `amd2`, the instance `<aws-instance-id>` or `~/vultr`.
- Hosts: builds and source work on aws2; fuzzing campaigns and large builds on aws3 or aws4. Before booting a private nested lab or starting a CPU-heavy job there, run `ssh <host> sh /srv/e2e/scripts/lab-capacity.sh <GB>` and go ahead only on `CAPACITY OK` (on `CAPACITY WAIT`, try the other host, a standing lab, or bare metal when no network is needed; re-check every 10 minutes from a monitor). On shared hosts (perf2bm, perf3bm, the standing labs) use throwaway qubes named `e2e-exp-u61-*`, take `flock /root/e2e/LOCK` for any dom0 package or boot change, log it in `/root/e2e/SWAP.log` and leave `rpm -V` clean before releasing the lock; take `/root/e2e/LOCK.display` for tests on a bare-metal display. qrexec policy file names are lowercase. Never restart qubesd while another lane creates a qube. Remove every VM, qube, lab and scratch clone you created before you stop.
- Lane dir on aws: `R/EXP-U61/` with `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}` and, for anything to be published, `proof-for-publish/<owner__repo__topic>/` (its README written by a Claude model). Print `WORKING: EXP-U61 - <phase>` before long passes. Write the one-line `STATUS` (`done` or `blocked: <reason>`) last.
