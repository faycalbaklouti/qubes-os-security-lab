# EXP-U58: SecureDrop Workstation: the data paths a hostile server or submission uses

| Field | Value |
|---|---|
| Rank | 4 |
| Coverage table rows | 85 |
| Finder model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Verifier model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Hosts | a private nested lab `u58` on aws4 or aws3 (24 GiB, 8 vCPUs; capacity check first), aws2 for the stand-in server and harnesses |
| Effort | 9 to 12 hours |
| Depends on | read EXP-U37-ver's SUMMARY.md first if it has finished (running since 15 Dec 00:42 UTC) |
| Can run in parallel with | EXP-U55, EXP-U56, EXP-U57, EXP-U60; one aws4 lab slot at a time with EXP-U63 and EXP-U65 |

## Why it matters

SecureDrop Workstation is used by journalists who receive files from sources. Its design assumes the SecureDrop server and the network can be hostile: sd-proxy talks to the server, sd-app stores and decrypts submissions, sd-viewer disposables open them, and sd-devices exports them to USB. EXP-U37 (14 Dec) installed it in a nested lab and checked the whole installed policy and five attacker positions, but the lab was too slow for the paths a hostile server, submission or USB device actually uses. Those runs were not completed, so nothing is claimed for them.

The attackers are a compromised SecureDrop server or a network position (API responses, submission files), a malicious submission, and a malicious USB device at export. The boundaries are server to sd-proxy to sd-app (database, the pinned source key), submission file to sd-viewer, and sd-app to sd-devices to USB.

## Already covered (read first, don't repeat)

- `R/EXP-U37/` (`SUMMARY.md`, findings 01 to 06, `covered-clean.md`, `policy-matrix/`, `live-logs/`, `scripts/`): the policy matrix, the five attacker positions, vm-config, preloaded viewers, the USB attach daemon, logging, Salt staging, the dom0 updater and the Inbox database.
- EXP-U37-ver (running): it verifies findings 01 to 06. Don't repeat that work.
- Ledger c1 (9 Dec), sub-v3 (11 Dec), advisory 55, proof `freedomofpress__securedrop-workstation__2071`.

## Scope

The seven items EXP-U37 could not finish, on fresh `main` heads (EXP-U37 used securedrop-workstation `b7f8edbd55` and securedrop-client `72630be6f5`):

1. Client sync against a stand-in server: sd-app to sd-proxy to a mock Journalist API (the project's own test fixtures where possible).
2. Export of a real file to a USB drive through sd-devices (securedrop-export).
3. Probes from sd-admin.
4. The revert arm of finding 01.
5. The patched arm of finding 04 (composite USB device).
6. The two-submission preload comparison (does a preloaded viewer ever hold one submission when it opens another?).
7. sdw-updater as a GUI run.

## Method

1. Provision as EXP-U37 did (`make dev-all` as the dom0 user), on a lab with more headroom: 24 GiB and 8 vCPUs, and a host load under 10 when the run starts.
2. Sync with hostile responses from the stand-in server: oversized JSON, path-like file names, many sources, malformed encrypted blobs, a source deleted and re-added with a new key (the finding 06 path). Check where sd-app writes each file and that sd-viewer receives only the file it should.
3. Export to an emulated USB drive (QEMU `usb-storage` through sys-usb to sd-devices) with the encryption formats the project supports; then a composite device for finding 04's patched arm.
4. Run the sd-admin probes, the preload comparison and the sdw-updater GUI run, and finding 01's revert arm.

## Expected proof

For each item: what ran, the result, logs with boot_id. Three arms for any fix. Non-security results become tracker notes. A security finding gets its four grounds; the project's `SECURITY.md` asks for private reports to security@freedom.press, which conflicts with our public-research rule, so the orchestrator decides the route. The lane only prepares the proof folder.

## Recommended models

Finder Gemini 4 Neon, verifier Claude Opus 5.5. EXP-U37 itself ran on both families (Opus 5.5 and Gemini 4 Neon and Carbon) and EXP-U37-ver runs on Opus, so independence here comes from fresh scripts and a fresh lab. A Gemini finder writes the new runs, and Opus, which knows the EXP-U37 code paths, checks them.

## Standard lane rules

- Read the standing rules before starting: `/srv/lanes/AGENTS.md` and `/root/.omo/agent/AGENTS.md` (both in every lane's context on aws2), and the lane rules `/srv/lanes/rules/{BRIEF,EXP-RULES,PROOF-RULES,CLARITY-RULES,REVIEW-RULES}.md` on aws2 (copies under `R/` on aws, where R = `/srv/qubes-lab/runs/completion-20261212`).
- Defensive audit under the Qubes OS threat model only; no weaponized PoC. A security finding names a realistic attacker and what they control, the boundary crossed, the affected setup (default or opt-in) and a demonstrated confidentiality, integrity or isolation break. DoS-only results are non-security under our rules. Frame reliability, functional and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness with ASan or UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, the KSM state (`KSM on at L0` for nested labs, `KSM off` on perf2bm and perf3bm) and exact package versions or commit SHAs in every log. Anything a fix changes is shown in three arms: stock, fixed, reverted.
- Check for duplicates before writing anything up: `/srv/qubes-lab/tracker/docs/submissions.md`, the tracker's `advisories/`, `proofs/` and `docs/`, the JUDGE-QUEUE `items`, `claimed`, `done` and `held` dirs, `R/GITHUB-SNAPSHOT/INDEX.json`, and the upstream tracker (anonymous API, a few calls only). If ours or anyone's open item covers it, write `duplicate of <link>` in SUMMARY.md and stop that item.
- Non-security findings get tracker notes only (user decision, 14 Dec). Queue judge items only for verified security fixes and for replies we owe a maintainer. Every security item starts with its four grounds: who the attacker is and what they control, which boundary they cross, the precondition, and what was shown.
- Writing: load the skills qubes-code-quality, qubes-description-quality and clear-human-communication before the first read of a repository and before writing any note or proof README, and write `skills loaded: <names> <UTC time>` in the lane notes (again after any context compaction). Run `~/.omo/agent/skills/qubes-description-quality/tools/style-check` (`--kind issue` on proof READMEs and tracker notes, `--kind shape --git <checkout>` on any branch) and answer every WARN in SUMMARY.md.
- Models: a Gemini session may analyse, verify and write harnesses and internal notes, never submitted code or prose and never user-facing docs such as proof READMEs. Submitted patches are Claude Fable 5.2's (unavailable at the moment): leave a `PATCH-SPEC.md` for the writer and keep going; only write STATUS `blocked: needs a Fable/Opus writer: <what>` if the lane cannot finish without it. In SUMMARY.md, list each step with the model that did it, measured from your transcript, refusal-fallback turns included. A verifier counts as independent only if its family did none of the work it checks, by the transcripts.
- Never post, push, comment, mail, edit the tracker, start subagents or post on Matrix. Don't touch `amd2`, the instance `<aws-instance-id>` or `~/vultr`.
- Hosts: builds and source work on aws2; fuzzing campaigns and large builds on aws3 or aws4. Before booting a private nested lab or starting a CPU-heavy job there, run `ssh <host> sh /srv/e2e/scripts/lab-capacity.sh <GB>` and go ahead only on `CAPACITY OK` (on `CAPACITY WAIT`, try the other host, a standing lab, or bare metal when no network is needed; re-check every 10 minutes from a monitor). On shared hosts (perf2bm, perf3bm, the standing labs) use throwaway qubes named `e2e-exp-u58-*`, take `flock /root/e2e/LOCK` for any dom0 package or boot change, log it in `/root/e2e/SWAP.log` and leave `rpm -V` clean before releasing the lock; take `/root/e2e/LOCK.display` for tests on a bare-metal display. qrexec policy file names are lowercase. Never restart qubesd while another lane creates a qube. Remove every VM, qube, lab and scratch clone you created before you stop.
- Lane dir on aws: `R/EXP-U58/` with `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}` and, for anything to be published, `proof-for-publish/<owner__repo__topic>/` (its README written by a Claude model). Print `WORKING: EXP-U58 - <phase>` before long passes. Write the one-line `STATUS` (`done` or `blocked: <reason>`) last.
