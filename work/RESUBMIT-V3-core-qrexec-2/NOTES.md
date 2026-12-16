# RESUBMIT-V3-core-qrexec-2: lane notes

Lane host aws2 (`qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636). Lab host aws. Model of this session: `anthropic/claude-opus-5-5` (PI_MODEL), the writer gate's choice at 03:44:25Z (family.note: Fable 5.2 unavailable). From the first provider failure on, the retry engine moved the session to `ai-gateway-anthropic/claude-opus-5-5` (same model, gateway route). Records name Claude Opus 5.5 either way.

skills loaded: qubes-code-quality debe010d, qubes-description-quality 05feccfa, clear-human-communication bb48f5b4, qubes-submission-council cbac893b 2026-12-16T03:54:35Z
guide read: qubes-core-qrexec ebae2b73 (references/repos/qubes-core-qrexec.md, families/qrexec-ipc.md) 2026-12-16T03:54:35Z
rules read: /srv/lanes/AGENTS.md, rules/PROOF-RULES.md, CLARITY-RULES.md, REVIEW-RULES.md, ISSUE-FIX-RULES.md, JUDGE-QUEUE/README.md, DUP-999-ROOTCAUSE/INSTRUCTIONS.md, WRITER-CARD.md, council.py, prose_writer.py

## State read (GitHub snapshot taken 2026-12-16T03:03:15Z)

| PR | head | base | comments and reviews | diff against main |
|---|---|---|---|---|
| #263 | ff1fdbdf | main af105736 | Codecov only; assigned to marmarek | 2 files, +44 -1 |
| #259 | 5bd47686 | main af105736 | Codecov only | 3 files, +173 -11 |
| #262 | b63afa9a | main af105736 | Codecov only | 2 files, +292 -38 |
| #257 | 3f4e0451 | 662cbf08 (one CI commit behind main) | Codecov only; label `Low priority` | 4 files, +67 -3 |
| #261 | 2e2737bf | main af105736 | Codecov only | 5 files, +75 -16 |

Upstream main is still af105736 (7 Dec), checked with a fresh clone at 03:5xZ.

## Who wrote the code now on each PR, and what may be reused

- #263: commit ff1fdbdf has the tree ce404c67 that RESUBMIT-CODE-core-qrexec wrote (Claude Fable 5.2, transcript /srv/lanes/RESUBMIT-CODE-core-qrexec/out.jsonl on this host) and the judge pushed on 15 Dec. Reused.
- #257: commit 3f4e0451 by Claude Opus 5.5 in OpenCode session ses_db22eea24ffehu7pH2980DG7r1 (RESUBMIT-ATTRIB/attribution.json, DEEP-ATTRIB, 8 Dec backup store). Carries a `Co-authored-by: sisyphus-dev-ai` trailer that has to go.
- #259: commit 5bd47686 by Claude Opus 5.5 (session 01a25998, attribution record), with the trailer. The rework of 15 Dec in RESUBMIT-CODE-core-qrexec-w2 ran on a host whose boot_id (f5499e3c) is not this host's, so it ran on lanes4: no readable transcript, so its revision counts as unverified and is not reused as code.
- #261, #262: commits by Gemini 4 Carbon (attribution record), so written again here. The w2 revisions are unverified for the same reason as #259.
- The w2 lane left no STATUS, no SUMMARY and no queue item; its council rounds 2 never ran (empty logs). Its decisions and plans were read as background only.

## Environments

- aws3, aws4: ssh connection timeout at 04:0xZ. e2e1: CAPACITY WAIT (one private lab running). Shared nested labs e2e1-lab2/lab3: 2.3 and 1.4 GB free.
- perf2bm: bare metal, KSM off, 14.6 GB free Xen memory, LOCK free (another lane swaps libvchan there). perf3bm: 3.9 GB free.
- Tests: image localhost/rv3qr2-ci-f41 (Fedora 41, the CI package list, vchan-socket from git), runner ci/run.sh; lint image localhost/rv3qr2-lint (fedora:latest with the distro black and pylint and the CI's astroid patches, as the shared .lint job).
- Baseline: `xvfb-run ./run-tests` on main af105736: 404 passed (logs/main-suite.log).

## Host fix on aws2 (for the orchestrator)

At 04:2xZ every new `omo` session on aws2 failed at start with `EMFILE: too many open files, watch .../session-holders/...`: root held about 128 inotify instances, the per-user limit (`fs.inotify.max_user_instances = 128`), of which 56 were `gpg-agent` daemons left behind by other lanes (temporary GnuPG homes under /srv/lanes/RESUBMIT-V3-ISSUES-qi-4, RESUBMIT-V3-builder-gentoo, EXP-U64, EXP-U34, EXP-U66-ver, /srv/openbsd-drop2-check, many already defunct) and 39 `omo` sessions. Council critics therefore died within seconds with no text (rounds 1 of PR-261 and PR-262: RESULT incomplete). This lane raised the limit at runtime with `sysctl -w fs.inotify.max_user_instances=1024` (not persisted; a reboot restores 128). The leaking lanes should stop their gpg-agents (`gpgconf --homedir <dir> --kill gpg-agent`); this lane did not touch other lanes' processes.

- skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council, repo guide qubes-core-qrexec.md 2026-12-16T05:34:10Z (after context compaction)

## Resume session, 16 Dec (from 07:19 UTC): #261 withdrawal

skills loaded: qubes-description-quality, qubes-submission-council (read), clear-human-communication rules via AGENTS.md 2026-12-16T07:20Z. Model: Claude Opus 5.5 (session transcript shows only claude-opus-5-5).
- FACTS-withdraw.md -> prose_writer.py --kind reply (Claude Opus 5.5) -> council reply round 1 (GPT 6.3 Astra, 5 cuts, clean) -> comment.md (two punctuation-only splits and the comment disclosure form after style-check; 0 FAIL 0 WARN).
- Proof README lead and title rewritten for the withdrawal (style-check --kind issue 0 FAIL 0 WARN); every proof file passes git check-ignore.
- Queued JUDGE-QUEUE/items/RESUBMIT-V3-core-qrexec-2-PR-261.json (pr-withdraw). Container images rv3qr2-* removed on aws2. No VM or qube created in this session.

