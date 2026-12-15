# EXP-U65: KDE Plasma in dom0 with qube windows: the prompt, frames, titles and the lock screen

| Field | Value |
|---|---|
| Rank | 11 |
| Coverage table rows | 38, with 17 and 37 |
| Finder model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Verifier model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Hosts | a private nested lab `u65` on aws4 or aws3 from the R4.3.2 base image (16 GiB; capacity check first); KDE adds about 318 dom0 packages (about 1 GiB), so not on the shared bare-metal dom0s |
| Effort | 5 to 7 hours |
| Depends on | nothing |
| Can run in parallel with | everything except other lanes that need the same aws host's last lab slot |

## Why it matters

KDE Plasma is a documented and supported dom0 desktop (`kde.rst`, `qubes-desktop-linux-kde`). EXP-U50 (14 Dec) ran its prompt, frame and title checks on Xfce, i3 and AwesomeWM on bare metal and in a GUI domain, and skipped KDE because of the package count on a shared host. The results differed between window managers: the qubes-gui-daemon#193 sequence kept a qube window inside its frame on Xfce but not on i3 or AwesomeWM. So KDE's behaviour can't be inferred.

The attacker is any qube that shows a window. The boundary is what the user sees and decides in dom0: the qrexec confirmation prompt, the window's colour frame and `[qube]` title, and the lock screen.

## Already covered (read first, don't repeat)

- `R/EXP-U50/` (`covered-clean.md` with the per-desktop tables, `finding-01` method and scripts, `evidence/` including the event-log overlay tooling) and `R/EXP-U50-ver/`.
- EXP-U22 (GUI daemon fuzzing), EXP-U34's #193 re-run on R4.4, ledger s4, advisory 43, EXP-U51 (`kde.rst` read only).

## Scope

`QubesOS/qubes-desktop-linux-kde` `main` (`1d5bd00a`): the KWin decoration and window rules Qubes ships, and the KDE Plasma X11 session installed as `kde.rst` says. kscreenlocker, Plasma's notifications and its panel.

## Method

EXP-U50's check set on KDE: an override-redirect popup over the qrexec prompt with an `ask default_target=` rule; the #193 framing sequence; titles that are long, fake, right-to-left or use bidi isolates, including in KWin's tab groups; fullscreen and keep-above requests; the lock screen with qube popups re-mapped; the clipboard flow. Capture the whole screen from the nested lab's framebuffer. A video only where a sequence needs it, with the cursor, clicks and keys visible.

## Expected proof

One table (check, Xfce result from EXP-U50, KDE result), the captures, and three arms for any fix. EXP-U50-01 already belongs on qubes-issues#6768, so a KDE result for it is added to that finding's record, not filed again.

## Recommended models

Finder Claude Opus 5.5, verifier Gemini 4 Neon. Opus wrote all of EXP-U50, including the scripts and the overlay tooling this lane reuses; Gemini verified EXP-U50 and does the same here.

## Standard lane rules

- Read the standing rules before starting: `/srv/lanes/AGENTS.md` and `/root/.omo/agent/AGENTS.md` (both in every lane's context on aws2), and the lane rules `/srv/lanes/rules/{BRIEF,EXP-RULES,PROOF-RULES,CLARITY-RULES,REVIEW-RULES}.md` on aws2 (copies under `R/` on aws, where R = `/srv/qubes-lab/runs/completion-20261212`).
- Defensive audit under the Qubes OS threat model only; no weaponized PoC. A security finding names a realistic attacker and what they control, the boundary crossed, the affected setup (default or opt-in) and a demonstrated confidentiality, integrity or isolation break. DoS-only results are non-security under our rules. Frame reliability, functional and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness with ASan or UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, the KSM state (`KSM on at L0` for nested labs, `KSM off` on perf2bm and perf3bm) and exact package versions or commit SHAs in every log. Anything a fix changes is shown in three arms: stock, fixed, reverted.
- Check for duplicates before writing anything up: `/srv/qubes-lab/tracker/docs/submissions.md`, the tracker's `advisories/`, `proofs/` and `docs/`, the JUDGE-QUEUE `items`, `claimed`, `done` and `held` dirs, `R/GITHUB-SNAPSHOT/INDEX.json`, and the upstream tracker (anonymous API, a few calls only). If ours or anyone's open item covers it, write `duplicate of <link>` in SUMMARY.md and stop that item.
- Non-security findings get tracker notes only (user decision, 14 Dec). Queue judge items only for verified security fixes and for replies we owe a maintainer. Every security item starts with its four grounds: who the attacker is and what they control, which boundary they cross, the precondition, and what was shown.
- Writing: load the skills qubes-code-quality, qubes-description-quality and clear-human-communication before the first read of a repository and before writing any note or proof README, and write `skills loaded: <names> <UTC time>` in the lane notes (again after any context compaction). Run `~/.omo/agent/skills/qubes-description-quality/tools/style-check` (`--kind issue` on proof READMEs and tracker notes, `--kind shape --git <checkout>` on any branch) and answer every WARN in SUMMARY.md.
- Models: a Gemini session may analyse, verify and write harnesses and internal notes, never submitted code or prose and never user-facing docs such as proof READMEs. Submitted patches are Claude Fable 5.2's (unavailable at the moment): leave a `PATCH-SPEC.md` for the writer and keep going; only write STATUS `blocked: needs a Fable/Opus writer: <what>` if the lane cannot finish without it. In SUMMARY.md, list each step with the model that did it, measured from your transcript, refusal-fallback turns included. A verifier counts as independent only if its family did none of the work it checks, by the transcripts.
- Never post, push, comment, mail, edit the tracker, start subagents or post on Matrix. Don't touch `amd2`, the instance `<aws-instance-id>` or `~/vultr`.
- Hosts: builds and source work on aws2; fuzzing campaigns and large builds on aws3 or aws4. Before booting a private nested lab or starting a CPU-heavy job there, run `ssh <host> sh /srv/e2e/scripts/lab-capacity.sh <GB>` and go ahead only on `CAPACITY OK` (on `CAPACITY WAIT`, try the other host, a standing lab, or bare metal when no network is needed; re-check every 10 minutes from a monitor). On shared hosts (perf2bm, perf3bm, the standing labs) use throwaway qubes named `e2e-exp-u65-*`, take `flock /root/e2e/LOCK` for any dom0 package or boot change, log it in `/root/e2e/SWAP.log` and leave `rpm -V` clean before releasing the lock; take `/root/e2e/LOCK.display` for tests on a bare-metal display. qrexec policy file names are lowercase. Never restart qubesd while another lane creates a qube. Remove every VM, qube, lab and scratch clone you created before you stop.
- Lane dir on aws: `R/EXP-U65/` with `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}` and, for anything to be published, `proof-for-publish/<owner__repo__topic>/` (its README written by a Claude model). Print `WORKING: EXP-U65 - <phase>` before long passes. Write the one-line `STATUS` (`done` or `blocked: <reason>`) last.
