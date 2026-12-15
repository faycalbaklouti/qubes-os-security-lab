# EXP-U66: qubes-bsd-guests beyond OpenBSD drop 1: the Redox release and the parts drop 1 never ran

| Field | Value |
|---|---|
| Rank | 12 |
| Coverage table rows | 94 (new) |
| Finder model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Verifier model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Hosts | a standing nested lab (e2e1 lab2 or lab3) with throwaway qubes; the project's repository file and key only for the install, under the lab lock, removed after; perf3bm for read-only checks |
| Effort | 4 to 6 hours |
| Depends on | check first what the project has released (GitHub releases of Nio692001/qubes-bsd-guests) |
| Can run in parallel with | everything |

## Why it matters

EXP-U54-BSD-GUESTS and its verifier (14 Dec) checked the OpenBSD 8.0 template, tester drop 1, statically and live. The release and the dom0 side held up; the template ships without OpenBSD's base errata (U54-01, `sec:mid` on OpenBSD's own errata grounds, queued and held), and several smaller items became tracker notes. Clipboard, audio and USB attach were not exercised live, and the `qvhci(4)` USB race is source and disassembly only. EXP-U54's note 03 also says the release key "also signs the project's Redox releases", which nobody opened.

The attackers are the net qube or the network (into the guest), other qubes over qrexec, and the publisher's key or site (into dom0's template install, where the repository file's `enabled=1` gives its key scope over every template name). The boundaries are network to guest, qube to qube, and template publisher to dom0.

## Already covered (read first, don't repeat)

- `R/EXP-U54-BSD-GUESTS/` (`SUMMARY.md`, `covered-clean.md` rows 9 to 14, `notes/01..08`, the proof folder) and `R/EXP-U54-BSD-GUESTS-ver/` (binary disassembly of the errata, bare-metal runs).
- COMMUNITY-SEC-DRAFT (running on aws2; it works on the EXP-U54 security item): don't touch that item.

## Scope

Releases of `Nio692001/qubes-bsd-guests` other than `openbsd-drop1` (`2394eb61`), starting with the Redox release; for drop 1, the clipboard, audio and USB attach paths (`qvhci(4)`).

## Method

1. For each new release: signatures against the project key (`68A2907F...3423`), package scriptlets and contents, what dom0 does at install, listening sockets and the packet filter towards the net qube, the ported qrexec services, and whether dom0 learns about pending updates (U54-02's question).
2. For drop 1: clipboard copy and paste both ways, audio, and a USB device attached from sys-usb, with the `qvhci` race attempted only as a crash test from the USB qube's side.

## Expected proof

The EXP-U54 table format per release, logs with boot_id, tracker notes for non-security items. A security finding gets its four grounds; the project's `SECURITY.md` asks for GitHub's private report form, so the orchestrator decides the route.

## Recommended models

Finder Gemini 4 Neon, verifier Claude Opus 5.5. EXP-U54's finder was Claude Fable 5.2, which is unavailable, and its verifier Gemini; for new releases a Gemini finder with Opus as the Anthropic check keeps the two families on opposite sides.

## Standard lane rules

- Read the standing rules before starting: `/srv/lanes/AGENTS.md` and `/root/.omo/agent/AGENTS.md` (both in every lane's context on aws2), and the lane rules `/srv/lanes/rules/{BRIEF,EXP-RULES,PROOF-RULES,CLARITY-RULES,REVIEW-RULES}.md` on aws2 (copies under `R/` on aws, where R = `/srv/qubes-lab/runs/completion-20261212`).
- Defensive audit under the Qubes OS threat model only; no weaponized PoC. A security finding names a realistic attacker and what they control, the boundary crossed, the affected setup (default or opt-in) and a demonstrated confidentiality, integrity or isolation break. DoS-only results are non-security under our rules. Frame reliability, functional and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness with ASan or UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, the KSM state (`KSM on at L0` for nested labs, `KSM off` on perf2bm and perf3bm) and exact package versions or commit SHAs in every log. Anything a fix changes is shown in three arms: stock, fixed, reverted.
- Check for duplicates before writing anything up: `/srv/qubes-lab/tracker/docs/submissions.md`, the tracker's `advisories/`, `proofs/` and `docs/`, the JUDGE-QUEUE `items`, `claimed`, `done` and `held` dirs, `R/GITHUB-SNAPSHOT/INDEX.json`, and the upstream tracker (anonymous API, a few calls only). If ours or anyone's open item covers it, write `duplicate of <link>` in SUMMARY.md and stop that item.
- Non-security findings get tracker notes only (user decision, 14 Dec). Queue judge items only for verified security fixes and for replies we owe a maintainer. Every security item starts with its four grounds: who the attacker is and what they control, which boundary they cross, the precondition, and what was shown.
- Writing: load the skills qubes-code-quality, qubes-description-quality and clear-human-communication before the first read of a repository and before writing any note or proof README, and write `skills loaded: <names> <UTC time>` in the lane notes (again after any context compaction). Run `~/.omo/agent/skills/qubes-description-quality/tools/style-check` (`--kind issue` on proof READMEs and tracker notes, `--kind shape --git <checkout>` on any branch) and answer every WARN in SUMMARY.md.
- Models: a Gemini session may analyse, verify and write harnesses and internal notes, never submitted code or prose and never user-facing docs such as proof READMEs. Submitted patches are Claude Fable 5.2's (unavailable at the moment): leave a `PATCH-SPEC.md` for the writer and keep going; only write STATUS `blocked: needs a Fable/Opus writer: <what>` if the lane cannot finish without it. In SUMMARY.md, list each step with the model that did it, measured from your transcript, refusal-fallback turns included. A verifier counts as independent only if its family did none of the work it checks, by the transcripts.
- Never post, push, comment, mail, edit the tracker, start subagents or post on Matrix. Don't touch `amd2`, the instance `<aws-instance-id>` or `~/vultr`.
- Hosts: builds and source work on aws2; fuzzing campaigns and large builds on aws3 or aws4. Before booting a private nested lab or starting a CPU-heavy job there, run `ssh <host> sh /srv/e2e/scripts/lab-capacity.sh <GB>` and go ahead only on `CAPACITY OK` (on `CAPACITY WAIT`, try the other host, a standing lab, or bare metal when no network is needed; re-check every 10 minutes from a monitor). On shared hosts (perf2bm, perf3bm, the standing labs) use throwaway qubes named `e2e-exp-u66-*`, take `flock /root/e2e/LOCK` for any dom0 package or boot change, log it in `/root/e2e/SWAP.log` and leave `rpm -V` clean before releasing the lock; take `/root/e2e/LOCK.display` for tests on a bare-metal display. qrexec policy file names are lowercase. Never restart qubesd while another lane creates a qube. Remove every VM, qube, lab and scratch clone you created before you stop.
- Lane dir on aws: `R/EXP-U66/` with `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}` and, for anything to be published, `proof-for-publish/<owner__repo__topic>/` (its README written by a Claude model). Print `WORKING: EXP-U66 - <phase>` before long passes. Write the one-line `STATUS` (`done` or `blocked: <reason>`) last.
