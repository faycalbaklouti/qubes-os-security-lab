# EXP-U73: Whonix 18 leftovers: the two never-cloned packages in both Qubes-Whonix templates, and sdwdate against a clock steered from the clock qube

| Field | Value |
|---|---|
| Rank | 7 |
| Coverage table rows | 51, 48 |
| Finder model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Verifier model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Hosts | aws2 (source, clones of the two repositories); perf2bm (bare metal, throwaway clones of the Whonix templates and qubes, `/root/e2e/LOCK` for any dom0 change) or a private nested lab with Whonix installed |
| Effort | 4 to 5 hours |
| Depends on | nothing |
| Can run in parallel with | every other brief (it doesn't need a KVM host if perf2bm is free) |

## Why it matters

Qubes installs Whonix 18 templates and creates sys-whonix and anon-whonix when the user keeps the installer's Whonix option. `qubes-template-whonix` installs the meta packages `whonix-gateway-qubes-gui-lxqt` and `whonix-workstation-qubes-gui-lxqt` (`04_install_qubes_post.sh:118-120`). Their dependency closure over `anon-meta-packages` and `kicksecure-meta-packages` reaches two packages whose repositories were never cloned or recorded in the coverage ledger: `desktop-config-dist` (Python; last push 3 Dec) and `icon-pack-dist`, both through `dist-general-gui-all` (PLAN.md section 2.2). The other 67 cloned Whonix and Kicksecure repositories are at their audited commits (17 Dec).

Row 48 has carried one open item since EXP-U27: Whonix time sync across a clock jump was never run. In a default install sys-net is the clock qube: dom0 takes its time from sys-net, and a new qube's clock starts from what Xen and dom0 give it. Whonix qubes don't use `qubes.GetDate` (EXP-U36-01 showed the policy refusing it) and correct their clock with sdwdate over Tor, with `timesanitycheck` and `bootclockrandomization` around it. A compromised sys-net is expected under the Qubes threat model; if it can steer the clock that sys-whonix or anon-whonix starts with past those checks, Tor's view of consensus freshness and the workstation's clock fingerprint are in the attacker's hands.

Attackers: for the packages, whatever input their scripts read (files from other qubes, URLs, desktop entries, the network); for the clock, a compromised sys-net (the clock qube). Boundaries: input into sys-whonix and anon-whonix, and net qube to the anonymity of the Whonix qubes behind it. Likely low for the packages (desktop settings and icons); the clock part is a known-open scenario with a plausible anonymity effect.

## Already covered (read first, don't repeat)

- Ledgers s8, e1 and e2 (tracker `verification/verified-patches/saturation/coverage-ledgers/s8-whonix-kicksecure-coverage.md`, `expansion/coverage-ledgers/e1-*`, `e2-*`); `R/EXP-U15/`, `R/EXP-U15-ver/`; `R/EXP-U59/`, `R/EXP-U59-ver/` (sys-whonix fail-closed gap, tinyproxy, Whonix 18 inventories); `R/EXP-U27/`, `R/EXP-U27-ver/` (network state changes); `R/EXP-U36/` and `R/EXP-U63/` finding 01 (`qubes.GetDate` and the Whonix policy tags).
- Tracker advisory `02-outside-threat-model-worth-fixing/34-MEDIUM-whonix-onion-grater-bisq-sdwdate-and-qubes-whonix.md` (earlier sdwdate items: read it before testing).

## Scope

1. `Kicksecure/desktop-config-dist` and `Kicksecure/icon-pack-dist` at their current heads: maintainer scripts, systemd units, sudoers or privleap rules, session autostart entries, and any script that reads files from other qubes (`~/QubesIncoming`), URLs or the network. Record the commits.
2. Time on a default sys-whonix and anon-whonix (Whonix 18 on R4.3.2): how a new Whonix qube's clock is set at start (Xen wallclock, dom0, `qvm-sync-clock`), what `bootclockrandomization`, `timesanitycheck` and sdwdate do with a clock that is hours or days off, forward and backward, and what happens across a sys-net restart and a suspend and resume.
3. A delta check at lane start that the 67 cloned Whonix and Kicksecure repositories are still at their audited commits.

## Method

1. Clone the two repositories on aws2 (shallow, deleted afterwards) and read them; one verdict per file.
2. On perf2bm, under the lock, with throwaway clones of the Whonix templates and throwaway sys-net, sys-whonix and workstation qubes: set the clock qube's time far off (simulating a compromised sys-net), let dom0 sync from it, start the Whonix qubes, and record each component's decision and Tor's state (consensus accepted or refused, the clock the workstation shows). Restore dom0's clock and remove everything afterwards; dom0 time changes go in `/root/e2e/SWAP.log`.
3. Three arms for any fix; must-keep-working: a normal boot of sys-whonix and a Tor connection.

## Expected proof

Per-file verdicts for the two packages; a time matrix (start condition, component, what it did, Tor's state) with boot_ids and versions. A security finding needs a demonstrated anonymity or integrity effect in a default Whonix set-up (for example, a workstation that runs with an attacker-chosen clock after sdwdate should have caught it). Route: Whonix (GitHub issues and PRs on the component; the four grounds first). Non-security results are tracker notes.

## Recommended models

Finder Gemini 4 Neon (EXP-U59 ran its Whonix bare-metal arms), verifier Claude Opus 5.5 (EXP-U59-ver), each with its own scripts.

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
- Hosts: aws2 is shared by every lane's agent, so run builds and fuzzing on aws3 or aws4 when they answer. At 00:5x UTC on 17 Dec aws3, aws4 and e2e1 didn't answer ssh, the standing lab behind `ssh dom0` was gone (aws was rebuilt on 16 Dec) and perf2bm and perf3bm ran `xen-hypervisor-4.19.6-7`: check again at lane start. Before booting a private nested lab or starting a CPU-heavy job, run `ssh <host> sh /srv/e2e/scripts/lab-capacity.sh <GB>` and go ahead only on `CAPACITY OK` (on `CAPACITY WAIT`, try the other host or bare metal when no network is needed, and re-check every 10 minutes from a monitor). If no KVM host is available, finish the source work, leave the tests ready to run, and write STATUS `blocked: no KVM host for <what>`. On shared hosts use throwaway qubes named `e2e-exp-u73-*`, take `flock /root/e2e/LOCK` for any dom0 package or boot change, log it in `/root/e2e/SWAP.log` and leave `rpm -V` clean before releasing the lock; take `/root/e2e/LOCK.display` for tests on a bare-metal display. qrexec policy file names are lowercase. Never restart qubesd while another lane creates a qube. Remove every VM, qube, lab and scratch clone you created before you stop.
- Lane dir on aws: `R/EXP-U73/` with `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}` and, for anything to be published, `proof-for-publish/<owner__repo__topic>/` with a README written by a Claude model; check every file name with `git -C /srv/qubes-lab/tracker check-ignore -v proofs/<folder>/<path>` and rename what it prints. Keep only scratch under `/srv/lanes/EXP-U73/` on aws2. Print `WORKING: EXP-U73 - <phase>` before long passes. Write the one-line `STATUS` (`done` or `blocked: <reason>`) last.
