# PLAN: tracker pages for audit EXP-U36 (R4.4 deferred templates, qubes.Log, vm-config, preloads)

Lane FINDINGS-EXP-U36-A2. Writer: Claude Opus 5.5 (Fable 5.2 unavailable at start). Tracker base 9f3c4103.

## Problem

The audit ran Qubes OS 4.4.1 (development, qubes-core-dom0 4.4.1-1.96) in a KVM VM and found six things. A second run in a fresh lab narrowed two of them. One (Whonix/Kicksecure tags) went upstream as qubes-issues#11418 and qubes-core-admin#1041. It was filed `sec:low` and re-judged `bug:low` on 15 Dec after ben-grande's review. Nothing in the tracker covers findings 2-6 yet.

## Facts that decide the layout

- No finding is a security issue now: 1 was re-judged `bug:low` with the maintainers, 2-6 were `bug` from the start. So no advisory page and no judge-queue item.
- Finding 1 already has a full proof folder (`proofs/QubesOS__qubes-core-admin__deferred-template-tags/`, stock/patched/reverted). Reuse it unchanged and link it.
- The verifier's logs are the primary evidence for 2-6, and its verdicts win where it corrected the finder: the Unicode-digit claim of 5 is refuted. For 6, only interleaving and the false "OK" on a full disk are kept. The journald cross-sender loss and the `<0>` terminal broadcast are first-run only.

## Options

A. One proof folder per finding (2-6), each with its README, the verification log and the first-run logs of the same topic, plus one folder for the lab record and the clean checks. The audit page links them.
B. One combined folder for the whole audit with sections per finding.
C. Per-finding folders only, the clean checks living in the folders of the same component.

Trade-offs: B is the fewest files but breaks the tracker's "one folder per finding or tested claim" rule and gives each finding a long README. C has no home for the deferred-template checks (d1, d2, d4), which belong to no finding. A matches the sibling pages already published (exp-u58: per-finding folders plus a live-checks folder), and each README can stay short.

Choice: A, following the published sibling pages. Each raw log is published once. READMEs link across folders where a log serves two topics. Examples: the follow-up log holds controls for 4 and 6, and the qubes.Log edge-case logs hold the first stale-state hit (3).

## Folders and pages

1. `docs/audits/exp-u36-2026-12-14.md`. Lead paragraph, findings table (what breaks, verdict, tag, where it went, record), why none is a security issue, where the verification run corrected the first run, checked and found clean, not covered, what was audited and how, model line.
2. `proofs/QubesOS__qubes-core-admin__disposable-copies-active-template/`: finding 2.
3. `proofs/QubesOS__qubes-core-admin__shutdown-timeout-stale-running-state/`: finding 3.
4. `proofs/QubesOS__qubes-core-admin__vm-config-large-value-failed-start/`: finding 4.
5. `proofs/QubesOS__qubes-core-admin__system-info-cache-and-notify-updates/`: finding 5.
6. `proofs/QubesOS__qubes-core-agent-linux__qubes-log-service/`: finding 6, what held in qubes.Log, and the sanitizer run output.
7. `proofs/QubesOS__qubes-core-admin__r4.4-live-checks-2026-12-14/`: lab versions, KSM state, installed-file hashes, and the deferred-template checks that held.

Each README: what was shown (first lines), setup (versions, KSM), how to reproduce (ordinary dom0 commands from the logs), observation with the decisive lines, cause with one permalink on main fb2b66d8 (core-admin) or 573c5c05 (core-agent-linux), what was not tested, files, model line.

## Raw files

Verbatim except a fixed substitution map, stated in each README: `EXP-U36-0N` to `finding-0N`, the lab VM name `u36v`/`u36` to `lab`, test names `u36-*` to `test-*`, `/root/completion-20261212/EXP-U36/` to `/root/test/`, host-named variables `aws4_*` to `host_*`, other audit IDs to neutral words (`EXP-U7-02` to `qubes-issues#11372`). No test scripts: the writer note forbids opening proof-of-concept code, and each log already prints every command with its return code and output. Not published: notes files, the run record with internal paths, the GitHub search dumps, the finder's lab-identity note (written prose, not output).

## Checks

render_md.py `--check` plus desktop and phone renders, style-check `--kind issue` on every page, a leak scan (host names, lane IDs, internal paths, IPs, instance IDs), and every number on a page found in a published log.

## Maintainer preference (evidence)

The tracker's published audit pages use this structure and the "Models used:" plus "Written with AI assistance." trailer: [exp-u58](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f3c4103a345b1e0b711872b3d3bea1721fba8b6/docs/audits/exp-u58-2026-12-15.md) (per-finding proof folders plus a live-checks folder), [exp-u53](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f3c4103a345b1e0b711872b3d3bea1721fba8b6/docs/audits/exp-u53-2026-12-14.md), [exp-u52](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f3c4103a345b1e0b711872b3d3bea1721fba8b6/docs/audits/exp-u52-2026-12-14.md). marmarek asked for issues users reported over code-analysis findings ([qubes-devel msg06016](https://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html)), so 2-6 stay in the tracker.

## Decision after council round 1 (GPT 6.3 Astra, blocking, 4 points answered in round-1/RESPONSES.md)

Option A stays. Changes: the READMEs don't print the substitution map (one general sentence instead; the map stays in NOTES.md). Each finding gets its own reason why the tests showed no security impact. A fact sheet (FACTS.md) maps every claim to file, line, command and return code before the prose round. Each README ends with a per-step model table and the statement that nothing was checked by hand. The section is called "Checks that passed". The audit page opens with the worst observed effect. The file name `docs/audits/exp-u36-2026-12-14.md` stays as the brief prescribes.
