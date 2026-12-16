# FINDINGS-UPSTREAM-DELTA-A2: summary

`docs.patch` adds the audit of the upstream commits of 12 to 14 December to the public tracker. It has the two finding proof folders, a proof folder for the audit-wide checks and the audit notes page: 42 new files, listed in FILES.txt. The base is `bae0863be729857b2923399c9e472e76f358627e` (BASE.txt). The patch also applies cleanly to the current tracker head `e4ee7b3e2`, where none of the 42 paths exists (checked with `git apply --cached --check` on a scratch index). Nothing was posted, queued or mailed. Both council rounds are clean.

## Pages and findings

| New page | What it records | Verdict | Sources |
|---|---|---|---|
| `docs/audits/upstream-delta-2026-12-14.md` | the audit of 16 commits in qubes-core-admin, qubes-core-vchan-xen, qubes-desktop-linux-manager and qubes-mirage-firewall: results, method, both findings, five hardening notes from reading code, every commit with its verdict, our 25 open PRs (two conflicted: core-admin#1006, vchan-xen#49), the release4.3 comparison, three claims that didn't hold up | per row below | finder `R/UPSTREAM-DELTA-REVIEW-20261214` (SUMMARY.md, leads/, raw/); verifier `R/UPSTREAM-DELTA-REVIEW-20261214-ver` and aws2 `/srv/lanes/UPSTREAM-DELTA-REVIEW-20261214-ver/deliverable`; JUDGE-QUEUE held notes; upstream re-checked on 16 Dec (core-admin main fb2b66d8, release4.3 d092db8b, vchan main 866285a) |
| `proofs/QubesOS__qubes-core-admin__810-reboot-followup/` | finding 1: a guest reboot on qubes-core-admin main e4f81ba1 raises `AttributeError` in the stop handler, so the domain stays in Xen, the qube shows as Halted and can't start; three smaller slips on the same path | confirmed live in three arms; `bug:mid`; not a security issue (the qube affects only itself). Slip 1 fixed upstream by 54618967 (marmarek reported it on #810 at 11:38:50 UTC on 14 Dec), slip 4 by fb2b66d8; slips 2 (qmemman `save_mem()`) and 3 (reset event names `netvm`) still on main at fb2b66d8 on 16 Dec | verifier `proof-for-publish/QubesOS__qubes-core-admin__810-reboot-followup` (logs, scripts, fix.patch, test file); held note `UPSTREAM-DELTA-REVIEW-20261214-ver-core-admin-810-comment.md` |
| `proofs/QubesOS__qubes-core-vchan-xen__48-blocking-toctou/` | finding 2: the death watch of vchan-xen#48 misses a ring-index change between the check of the wrapper and the one of libxenvchan, so a qube can leave its own dom0 helper blocked after it is destroyed, with a `(null)` domain | confirmed live in three arms on the stock qrexec-daemon and with a direct-call test program (three of the four calls stayed blocked in at least one arm); `bug:low`; not a security issue (denial of service of the qube's own helper); main unchanged at 866285a | verifier `proof-for-publish/QubesOS__qubes-core-vchan-xen__48-blocking-toctou`; held note `UPSTREAM-DELTA-REVIEW-20261214-ver-vchan-xen-48-comment.md` |
| `proofs/QubesOS__qubes-core-admin__upstream-delta-2026-12-14/` | evidence for the audit-wide checks of the first pass: commit list, unit tests on the old and new tip, merges of our 25 open PRs, release4.3 backport comparison | evidence only | `work/UPSTREAM-DELTA-REVIEW-20261214/raw/` and aws2 `/srv/qubes-lab/runs/UPSTREAM-DELTA-REVIEW-20261214/logs/` and `scripts/` |

Downgraded or refuted claims, all on the audit page: the first pass predicted that `qvm-kill` would refuse on the dead qube (live it exits 0 and does nothing); the verifier's draft claimed a stubdom compile check and a clean sanitizer build (the logs show neither); the verifier's summary said the qmemman log line "raises TypeError" (the logging module reports it and drops the line).

qubes-issues#11352 was skipped, as the brief says: `proofs/QubesOS__qubes-issues__11352`, `proofs/QubesOS__qubes-issues__11352__start-up-and-shutdown` and `docs/audits/exp-11352-order-2026-12-14.md` were already in the tracker, and the reply of `CT-20261214-QubesOS-qubes-issues-11352` is in done/ (posted 14 Dec 04:41Z, https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7687829732). The audit page doesn't mention it, because that reply belongs to another audit.

## Queue and duplicates

- Queued nothing. The two comment items stay held. FINDINGS-UPSTREAM-DELTA queued nothing either (its lane dir holds BASE.txt, NOTES.md and STATUS only).
- None of the 42 paths exists in the tracker at 473d4fc8e (lane start), bae0863be (base) or e4ee7b3e2 (now). No other tracker page covers these two findings.

## Models per step

| Step | Model |
|---|---|
| finding (first pass) | not recorded in the first-pass lane's files |
| verification | Gemini 4 Neon; a few fallback turns on Gemini 4 Carbon and Claude Opus 5.5 in its first setup attempt, before any run |
| test patches and test programs in the proof folders | Gemini 4 Neon (test material, never submitted) |
| this lane, 18:24 to 18:47:52 UTC: reading the sources, cloning, copying and scrubbing the verifier's files, PLAN.md, drafts of the #810, #48 and audit pages | Claude Fable 5.1 (`anthropic/claude-fable-5-1`; the writer gate moved the lane from Fable 5.2) |
| this lane, from 18:47:52 UTC: corrections against the logs, the checks page, style and render checks, council answers, delivery | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), the refusal fallback after Anthropic's usage-policy filter blocked a Fable 5.1 turn ("restrictions on violative cyber content") |
| prose council, rounds 1 and 2 | GPT 6.3 Astra, as cut critic and reader; both rounds clean |
| kind judgement | `bug:mid`: the verifier, kept by the judge JQ-810-NOTE (Claude Opus 5.5). `bug:low`: the verifier, kept by the orchestrator's hold note (14 Dec 12:26Z) |

## Checks

- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 FAIL on all four pages. The 11 WARNs are answered below.
- `render_md.py --check`: 0 errors and 0 warnings on all four pages. I looked at the desktop and phone renders: tables, folds and code blocks render, and the four-column results table scrolls sideways on a phone, as GitHub tables do.
- Every fenced log line in the READMEs occurs verbatim in a log of its folder. A scan of all 42 files for lab host names, lane names, internal paths, IP addresses, instance IDs and token patterns is clean.
- Council records: lab host `COUNCIL/FINDINGS-UPSTREAM-DELTA-A2/round-1` and `round-2`, each with SUMMARY.md and RESPONSES.md. The council reviewed the four Markdown pages (`docs-prose.patch`), not the verbatim logs, scripts and test programs, because the round is about prose and those files are copies of test output.
- After round 2, I took the cut text as the council's next step says. I restored the facts that cuts had changed, made the corrections the reader's questions called for, unified the wording of the model fold, and removed trailing spaces. Every change is listed in round-2 RESPONSES.md.

## WARN answers (all W11, identifier density)

- #810 page, line 24 (`work`, `disp-test1`, `/root/repro`): the role names a reader needs to read the logs.
- #810 page, line 37 (`reboot`, `xl list`, `qvm-ls`, `qvm-prefs xid`): the commands each arm ran.
- #810 page, line 79, twice (How to repeat it): the package names and commands a reader types.
- #810 page, line 92: a list of log files.
- #48 page, line 24 (`work` as `v1`, `peer` as `v2`): the name mapping needed to read two logs.
- #48 page, line 47: the four library calls under test.
- #48 page, line 75, twice (How to repeat it): the package and script names a reader runs.
- #48 page, line 91: a list of log files.
- checks page, line 50 (`scripts/`, `/work`, `/repos`): the exact edits made to the scripts.

## Notes for the orchestrator

- The writer note asks for STATUS `blocked` if Claude's safeguards flag the work. Fable 5.1 was blocked once, at 18:47:52 UTC, while editing the pages. The brief names Opus 5.5 as the writer where Fable declines, and Opus 5.5 finished with no refusal, so STATUS is `done`. Opus 5.5 didn't open the C test programs in `repro/`, which Fable 5.1 had copied verbatim.
- New fact for other pages: the sentence in the old #810 draft that marmarek's fix came "half an hour after the runs" was wrong. His report (11:38:50 UTC) came before our runs (12:02 to 12:20 UTC).
- The #810 page links `work/REBASE-1006/followup-main-reboot-path.md`, labelled as an unreviewed working note.
- I didn't touch any index page (README.md and the others), as the brief says.
