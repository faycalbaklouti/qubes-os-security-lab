# EXP-U72: dom0 update chain leftovers: the UpdateVM side, a hostile UpdateVM end to end, `rpmcanon` differential fuzzing, `qvm-template-postprocess`, delta RPMs and `Obsoletes:`

| Field | Value |
|---|---|
| Rank | 6 |
| Coverage table rows | 27, with 96 |
| Finder model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Verifier model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Hosts | aws2 (source); aws3 or aws4 for the fuzzing campaign (about 24 core-hours) and a private nested 4.3.2 lab where this lane may change the global UpdateVM |
| Effort | 7 hours |
| Depends on | nothing; the fuzzing and live parts need a KVM host |
| Can run in parallel with | every other brief |

## Why it matters

dom0 updates are the update chain into the TCB, and a compromised UpdateVM is the attacker dom0's update design plans for: it fetches every dom0 package and template, and dom0 is meant to trust only what it verifies itself. EXP-U1 pushed 31,500 mutated packages through the real dom0 pipeline, EXP-U1b read `qubes-rpm-oxide` (`rpmcanon`) line by line with parser differentials against librpm and rpm-sequoia and ran 40,000 ASan and UBSan executions, and our keyring hardening merged as qubes-core-admin-linux#254 on 15 Dec (`main` only; `release4.3` was still 4.3.26 on 16 Dec). EXP-U1's own "Not checked" list is still open:

- the UpdateVM side (`qubes-download-dom0-updates.sh`, `qvm-template-repo-query`), proxy handling and the `qubes.repos.*` services;
- `qvm-template-postprocess` (the `root.img` import and `template.conf` parsing), read only by grep;
- delta RPMs (`drpm` 0.5.2 is installed in dom0);
- `Obsoletes:` in signed Fedora packages against installed Qubes packages ("This covers same-name upgrades only");
- nothing run end to end through a real UpdateVM (EXP-U62-ver also skipped the live `qubes-dom0-update` flow, because it needs a change of the global UpdateVM);
- `rpmcanon` never had coverage-guided fuzzing; 40,000 runs is shallow for the parser that decides what dom0 installs.

The attacker is a compromised UpdateVM (or a hostile repository answering it) that can choose which signed packages and which bytes reach dom0, and, for templates, a template package that carries a `template.conf`. The boundary is UpdateVM to dom0: a parser bug or a logic gap here means code execution in dom0 or Qubes packages silently replaced. Critical if found; the likelihood is lower than for the Xen briefs because the parsers were reviewed in depth.

## Already covered (read first, don't repeat)

- `R/EXP-U1/covered-clean.md` (pipeline order: `qfile-dom0-unpacker --only-regular-files`, the file-name regex, `rpmcanon` then `rpmkeys -K`, `createrepo_c` only after every file passed), `R/EXP-U1-ver/`, `R/EXP-U1b/` and `R/EXP-U1b-ver/` (rpm-oxide audit, `qvm_template` download path), tracker advisory 25 (H08-01: the UpdateVM chooses the template repository name and with it the key), `R/R1-254-REWORK/` and qubes-core-admin-linux#254.
- `R/EXP-U62/`, `R/EXP-U62-ver/` (qube output into dom0 during updates), `R/EXP-U6/` (updates proxy).

## Scope

1. UpdateVM side, in `qubes-core-agent-linux` on `main` and `release4.3`: `package-managers/qubes-download-dom0-updates.sh` (152 lines on `main`) with its `-init.sh` and `-finish.sh`, `qubes-rpc/qubes.TemplateSearch`, `qubes-rpc/qubes.TemplateDownload` and `qubes-rpc/qvm-template-repo-query` (132 lines), the `qubes.repos.*` services and the proxy configuration they use; what they send to dom0 and how.
2. dom0 side, as R4.3 ships it (`qubes-core-dom0-linux` 4.3.26) and on `main` (with #254): what `qubes-receive-updates` and dom0's `dnf` do with signed packages that `Obsoletes:` or `Provides:` installed Qubes packages, signed but older packages, and signed packages from the other trusted key (Fedora for Qubes names and the reverse); whether dom0's `dnf` ever applies delta RPMs from the UpdateVM (if not, write that down and stop there); `qvm-template-postprocess` and `template.conf` in `qubes-core-admin-client` (which properties and features a template package can set in dom0, and whether a community-signed template can set more than its own qube's settings).
3. `rpmcanon` (`qubes-rpm-oxide` 0.2.9-1.fc41): a coverage-guided differential campaign. Oracle: whenever `rpmcanon` accepts a package, `rpmkeys -K` with `_pkgverify_level all` and the same keyring accepts the rewritten package, and the header and payload digest rpm installs from equal the ones that were verified; any accept/reject disagreement is triaged by hand.
4. One end-to-end run: a private nested 4.3.2 lab with a throwaway UpdateVM whose download script is replaced by a stand-in that serves crafted sets (old signed packages, packages that obsolete Qubes packages, malformed repodata, odd file names and counts through `qfile-dom0-unpacker`), then `qubes-dom0-update` and `qvm-template install` in dom0.

## Method

1. Read the scope files and write down, for each input the UpdateVM controls, where dom0 checks it.
2. Build the fuzz targets on aws3 or aws4 (cargo-fuzz for rpm-oxide's parsers plus a driver that runs librpm and rpm-sequoia on accepted outputs), seed with real Qubes and Fedora packages, run about 24 core-hours after the capacity check, and triage every finding against both versions.
3. Run the live scenarios in the private lab; a change to the global UpdateVM happens only there, never on a shared host.
4. Three arms for any fix; must-keep-working: a normal `qubes-dom0-update` and a template install from the real repositories.

## Expected proof

`covered-clean.md`; fuzz statistics and triage; live logs with boot_ids and versions. A security finding needs dom0 to act on something the UpdateVM chose beyond what signatures allow (code execution, an unsigned or downgraded package installed, a Qubes package replaced by an unrelated signed one). Route: Qubes (an issue with its PR, the four grounds first); fix code by a Claude model. Non-security results are tracker notes.

## Recommended models

Finder Claude Opus 5.5 (Rust and Python reading, fuzz drivers, and any fix must come from Claude anyway), verifier Gemini 4 Neon, which re-runs the differential oracle and the live scenarios with its own scripts.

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
- Hosts: aws2 is shared by every lane's agent, so run builds and fuzzing on aws3 or aws4 when they answer. At 00:5x UTC on 17 Dec aws3, aws4 and e2e1 didn't answer ssh, the standing lab behind `ssh dom0` was gone (aws was rebuilt on 16 Dec) and perf2bm and perf3bm ran `xen-hypervisor-4.19.6-7`: check again at lane start. Before booting a private nested lab or starting a CPU-heavy job, run `ssh <host> sh /srv/e2e/scripts/lab-capacity.sh <GB>` and go ahead only on `CAPACITY OK` (on `CAPACITY WAIT`, try the other host or bare metal when no network is needed, and re-check every 10 minutes from a monitor). If no KVM host is available, finish the source work, leave the tests ready to run, and write STATUS `blocked: no KVM host for <what>`. On shared hosts use throwaway qubes named `e2e-exp-u72-*`, take `flock /root/e2e/LOCK` for any dom0 package or boot change, log it in `/root/e2e/SWAP.log` and leave `rpm -V` clean before releasing the lock; take `/root/e2e/LOCK.display` for tests on a bare-metal display. qrexec policy file names are lowercase. Never restart qubesd while another lane creates a qube. Remove every VM, qube, lab and scratch clone you created before you stop.
- Lane dir on aws: `R/EXP-U72/` with `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}` and, for anything to be published, `proof-for-publish/<owner__repo__topic>/` with a README written by a Claude model; check every file name with `git -C /srv/qubes-lab/tracker check-ignore -v proofs/<folder>/<path>` and rename what it prints. Keep only scratch under `/srv/lanes/EXP-U72/` on aws2. Print `WORKING: EXP-U72 - <phase>` before long passes. Write the one-line `STATUS` (`done` or `blocked: <reason>`) last.
