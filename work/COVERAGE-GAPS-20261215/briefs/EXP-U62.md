# EXP-U62: dom0's qubes-vm-update and the Qubes Update tool: what an updated qube can send into dom0

| Field | Value |
|---|---|
| Rank | 8 |
| Coverage table rows | 96 (new), with 27 and 35 |
| Finder model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Verifier model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Hosts | aws2 (source), perf2bm (throwaway StandaloneVM and template clone; `/root/e2e/LOCK.display` for the GUI part) |
| Effort | 5 to 7 hours |
| Depends on | nothing |
| Can run in parallel with | EXP-U55, EXP-U56, EXP-U58, EXP-U59 (shares perf2bm, different lock), EXP-U60 |

## Why it matters

Every Qubes system runs the Qubes Update tool, and `qubes-vm-update` updates templates and StandaloneVMs by running an agent inside each qube and reading its output in dom0. That output reaches dom0's terminal, dom0's logs under `/var/log/qubes/`, and the Update tool's GTK windows. StandaloneVMs are often less trusted than templates, and the tool lists them for update when they report pending updates.

Only part of this path was read. EXP-U1's coverage note says: "`qubes-vm-update` (`vmupdate/`): only `qube_connection.py` was read. `update_manager.py`, `vmupdate.py` and the agent were not." EXP-U14 read the GUI pages; the tracker's Finding 06 (`audit/tcb/historical-qsb-gap-components.md`) records `UnicodeDecodeError` crashes in the update GUI. EXP-U37 found that SecureDrop's updater crashes on `inf` and `nan` progress values that come from qubes through `qubes-vm-update`: `qube_connection.py` turns progress lines into numbers with `float()` (line 344 on `main` `f2120f69`), which accepts both. Whether qube output is filtered before dom0 prints it to a terminal or writes it to a log was never checked.

The attacker is a compromised StandaloneVM or template that controls its own agent's output. The boundary is qube to dom0: a terminal, a process, a log and a GUI in dom0.

## Already covered (read first, don't repeat)

- `R/EXP-U1/covered-clean.md` (what was and wasn't read); `R/EXP-U14/covered-clean.md` (`qui/updater/*`); tracker `audit/tcb/historical-qsb-gap-components.md` Finding 06; `R/EXP-U37/finding-05`; `R/EXP-U51/finding-06` (restart behaviour, qubes-issues#9449); `R/EXP-U36` finding 05 (`qubes.NotifyUpdates` with very long numbers, on main); tracker proof `QubesOS__qubes-core-admin-linux__vmupdate-agent-archive-cleanup`.

## Scope

`QubesOS/qubes-core-admin-linux` `vmupdate/` on `main` `f2120f69` and `release4.3` `261db2ec`: `qube_connection.py` (455 lines), `update_manager.py` (594), `vmupdate.py` (547), `utils.py` (97), `agent/entrypoint.py` (239). The consumers: the `qubes-vm-update` terminal output in its modes (default, `--no-progress`, `--just-print-progress`, `--quiet`), the per-qube logs in dom0, `qui/updater/` in `qubes-desktop-linux-manager`, and the `updates-available` feature path that `qubes-update-check` feeds.

## Method

1. Read the three unread files and trace each line from the qube's stream to every sink.
2. A throwaway StandaloneVM (and a template clone) whose agent entry point is replaced by a stand-in that prints crafted lines: terminal control sequences (CSI, OSC, DCS, C1 controls), lines at and past the length limit, invalid UTF-8, `inf`, `nan`, negative and huge progress values, lines that look like another qube's output, many lines.
3. Run `qubes-vm-update --targets <qube>` from a dom0 terminal under `script` so the bytes the terminal receives are recorded, in every output mode; run the Update tool on perf2bm's real display; read the dom0 logs.
4. For each sink, write down what was filtered and what arrived as sent.

## Expected proof

A sink table (sink, filtering, what arrived), the `script` captures and whole-screen screenshots of the GUI runs. Three arms for any fix. A security finding needs dom0 to act on the qube's bytes beyond showing them, for example terminal control sequences that change dom0 state or answer back into dom0's input; crashes and garbled output are `bug:low` tracker notes.

## Recommended models

Finder Gemini 4 Neon, verifier Claude Opus 5.5. Nobody from either family has worked this path end to end; Gemini writes the stand-in agent and the captures, and Opus re-runs each sink check from its own scripts.

## Standard lane rules

- Read the standing rules before starting: `/srv/lanes/AGENTS.md` and `/root/.omo/agent/AGENTS.md` (both in every lane's context on aws2), and the lane rules `/srv/lanes/rules/{BRIEF,EXP-RULES,PROOF-RULES,CLARITY-RULES,REVIEW-RULES}.md` on aws2 (copies under `R/` on aws, where R = `/srv/qubes-lab/runs/completion-20261212`).
- Defensive audit under the Qubes OS threat model only; no weaponized PoC. A security finding names a realistic attacker and what they control, the boundary crossed, the affected setup (default or opt-in) and a demonstrated confidentiality, integrity or isolation break. DoS-only results are non-security under our rules. Frame reliability, functional and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness with ASan or UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, the KSM state (`KSM on at L0` for nested labs, `KSM off` on perf2bm and perf3bm) and exact package versions or commit SHAs in every log. Anything a fix changes is shown in three arms: stock, fixed, reverted.
- Check for duplicates before writing anything up: `/srv/qubes-lab/tracker/docs/submissions.md`, the tracker's `advisories/`, `proofs/` and `docs/`, the JUDGE-QUEUE `items`, `claimed`, `done` and `held` dirs, `R/GITHUB-SNAPSHOT/INDEX.json`, and the upstream tracker (anonymous API, a few calls only). If ours or anyone's open item covers it, write `duplicate of <link>` in SUMMARY.md and stop that item.
- Non-security findings get tracker notes only (user decision, 14 Dec). Queue judge items only for verified security fixes and for replies we owe a maintainer. Every security item starts with its four grounds: who the attacker is and what they control, which boundary they cross, the precondition, and what was shown.
- Writing: load the skills qubes-code-quality, qubes-description-quality and clear-human-communication before the first read of a repository and before writing any note or proof README, and write `skills loaded: <names> <UTC time>` in the lane notes (again after any context compaction). Run `~/.omo/agent/skills/qubes-description-quality/tools/style-check` (`--kind issue` on proof READMEs and tracker notes, `--kind shape --git <checkout>` on any branch) and answer every WARN in SUMMARY.md.
- Models: a Gemini session may analyse, verify and write harnesses and internal notes, never submitted code or prose and never user-facing docs such as proof READMEs. Submitted patches are Claude Fable 5.2's (unavailable at the moment): leave a `PATCH-SPEC.md` for the writer and keep going; only write STATUS `blocked: needs a Fable/Opus writer: <what>` if the lane cannot finish without it. In SUMMARY.md, list each step with the model that did it, measured from your transcript, refusal-fallback turns included. A verifier counts as independent only if its family did none of the work it checks, by the transcripts.
- Never post, push, comment, mail, edit the tracker, start subagents or post on Matrix. Don't touch `amd2`, the instance `<aws-instance-id>` or `~/vultr`.
- Hosts: builds and source work on aws2; fuzzing campaigns and large builds on aws3 or aws4. Before booting a private nested lab or starting a CPU-heavy job there, run `ssh <host> sh /srv/e2e/scripts/lab-capacity.sh <GB>` and go ahead only on `CAPACITY OK` (on `CAPACITY WAIT`, try the other host, a standing lab, or bare metal when no network is needed; re-check every 10 minutes from a monitor). On shared hosts (perf2bm, perf3bm, the standing labs) use throwaway qubes named `e2e-exp-u62-*`, take `flock /root/e2e/LOCK` for any dom0 package or boot change, log it in `/root/e2e/SWAP.log` and leave `rpm -V` clean before releasing the lock; take `/root/e2e/LOCK.display` for tests on a bare-metal display. qrexec policy file names are lowercase. Never restart qubesd while another lane creates a qube. Remove every VM, qube, lab and scratch clone you created before you stop.
- Lane dir on aws: `R/EXP-U62/` with `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}` and, for anything to be published, `proof-for-publish/<owner__repo__topic>/` (its README written by a Claude model). Print `WORKING: EXP-U62 - <phase>` before long passes. Write the one-line `STATUS` (`done` or `blocked: <reason>`) last.
