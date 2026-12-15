# RESUBMIT-CODE-core-admin-w2b: summary

Lane: bring our open PRs QubesOS/qubes-core-admin#1014 to #1018 in line with the rules of 14 Dec 2026, as their
code author. Lane host aws2; lane dir on the lab host
`/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-admin-w2b/`. Written last, on 15 Dec 2026, by Claude
Opus 5.5 in attempt 8, a session the writer gate started on Opus 5.5 because Claude Fable 5.2 and 5.1 weren't
answering (15 Dec rule: Fable 5.1 or Opus 5.5 write while Fable 5.2 is constrained).

All five PRs were read again anonymously on 15 Dec at 12:09 UTC (`gh/live-1215/`). None has a review or a
comment by a person, only one Codecov bot comment each, and none has moved since 12 Dec (#1015's title was
edited by our own kind judge on 14 Dec). Their issues #11371 to #11374 have no comment. Upstream `main` is at
fb2b66d8. The four `main` revisions merge onto it without a conflict, and its five new commits touch none of
their files.

## Per-PR table

| PR | keep or rewrite | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|
| [#1014](https://github.com/QubesOS/qubes-core-admin/pull/1014) | rewrite (fix kept, tests and message new) | 3 files, +63 -1 -> 3 files, +46 -1 | 2 tests (4 subtests) fail without the fix, pass with it, fail again, also on a release4.3 cherry-pick; CI's black, pylint 10.00/10, mypy as on `main`; full suite: the same 50 failing ids as `main` | live 3 arms on Qubes OS 4.3.2: `proof-for-publish/QubesOS__qubes-core-admin__1014/` | `items/RESUBMIT-CODE-core-admin-w2b-1014.json`, pr-revision, commit cd7808ed, tree 6481b6cf, shape round RCW2B-1014 r4 clean |
| [#1015](https://github.com/QubesOS/qubes-core-admin/pull/1015) | rewrite (firewall comparison only; refresh handler and tag half dropped) | 4 files, +88 -> 3 files, +32 (3 lines outside tests) | unit test in 3 arms, integration test `test_022` in 3 arms in dom0; CI as on `main`; full suite: the same 50 ids | live 3 arms plus the qubesd-restart case in 2 arms: `proof-for-publish/QubesOS__qubes-core-admin__1015/` | `items/RESUBMIT-CODE-core-admin-w2b-1015.json`, pr-revision, `[sec:mid]` grounds first, commit cc29073e, tree e5f5982c, shape rounds RCW2B-1015 r5 and r6 clean |
| [#1016](https://github.com/QubesOS/qubes-core-admin/pull/1016) | rewrite (20 s time limit only; lock and dom0 workaround dropped) | 5 files, +184 -5 (2 commits) -> 5 files, +118 -1 (1 commit, 22 lines outside tests) | 2 tests fail with the scripts from `main`, pass with the commit, pass again; 2 mutations fail; CI's lint as on `main`; full suite: the same 50 failing ids as `main` (all on the final tree 8e99ab47) | live 3 arms on Qubes OS 4.3.2 (3 sets) plus 24-call bursts on bare metal: `proof-for-publish/QubesOS__qubes-core-admin__1016/` | `items/RESUBMIT-CODE-core-admin-w2b-1016.json`, pr-revision, commit 074da490, tree 8e99ab47, shape round RCW2B-1016 r10 clean |
| [#1017](https://github.com/QubesOS/qubes-core-admin/pull/1017) | rewrite (unknown option refused; feature-name check dropped) | 2 files, +35 -2 -> 2 files, +25 -2 | `test_313` in 3 arms and 2 mutations; CI as on `main`; full suite: no id fails only on the branch | live 3 arms on a `main` build: `proof-for-publish/QubesOS__qubes-core-admin__1017/` | `items/RESUBMIT-CODE-core-admin-w2b-1017.json`, pr-revision, commit fa0f7488, tree f2dd29ee, shape round RCW2B-1017 r3 clean |
| [#1018](https://github.com/QubesOS/qubes-core-admin/pull/1018) | keep (release4.3 docstring table) | 1 file, +9 -> unchanged | docutils and Sphinx 9.2.0 on today's release4.3: broken, fixed, broken again | published, tracker 547647d | `items/RESUBMIT-CODE-core-admin-w2b-1018.json`, pr-keep, commit ac008e38, tree 26666fb7, shape round RCW2B-1018 r1 clean; still held, see below |

Every queue item has an empty `not_before`: no person has reviewed or commented on any of the PRs, and fixed
waits were dropped on 14 Dec.

## For the orchestrator

- #1018: `JUDGE-QUEUE/held/RESUBMIT-CODE-core-admin-w2b-1018.md` (14 Dec 15:25 UTC) holds the item until this
  lane redoes the Gemini span's version with Claude Fable 5.2. That happened on 14 Dec: Fable rewrote
  DECISION.md, FACTS.md, push.md and the bundle at 15:56 UTC and replaced the item at 15:57 UTC. The hold's
  condition is met; this lane doesn't touch `held/`, so please lift it.
- #1016 is queued now, for the first time. Its shape round 9 was cut off when attempt 7 ended, so round 10
  reviewed the same tree again (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon: ship).
- #1015: the queue item now carries the corrected upstream sentence (fb2b66d8, five commits, none touching its
  files, merge clean), and its proof folder has `raw/cleanup.txt`, listed in its README. Its tree and texts are
  otherwise as queued on 14 Dec.
- #1014 and #1017 are unchanged since they were queued on 14 Dec (Claude Fable 5.2 throughout).
- Kind and priority: #1014 `[bug:mid]` and #1017 `[bug:low]` ask the kind judge to look again, because the new
  live runs show the cross-qube effect (FACTS.md of each). #1016 stays `bug` (denial of service only); its
  `:mid` was set for the lock version and should be judged again.
- Proof folders to publish: `proof-for-publish/QubesOS__qubes-core-admin__1014/`, `__1015/`, `__1016/` and
  `__1017/`; style-check `--kind issue` on their READMEs: 0 FAIL each, one WARN on #1016 (its model line is one
  long sentence).

## Redone after the fallback spans

The orchestrator asked to redo what the availability-fallback turns on Claude Opus 5.5 wrote on 15 Dec from
03:09 to 04:04 UTC. Attempt 7 (Opus 5.5 through the writer gate) redid them:

- #1016 commit message: written again; the code of that span's commit cf25512c (Fable's tree a77cfdf7) was
  unchanged. Council round 7 (patch) then found a real test defect (the tests asked git about the working
  directory but loaded the scripts relative to the test module; reproduced), fixed in the test module, round 8
  (patch) clean. Final commit 074da490, tree 8e99ab47.
- #1016 FACTS.md, push.md, proof README, proof spec, bundle and patch: rewritten from the raw logs, every number
  checked again. DECISION.md: the section that span appended replaced, and the round-7 change recorded.
- #1015 push.md: the upstream line checked again and rewritten.
- TRACKER-NOTES.md: the second paragraph of note 6 and note 10 rewritten from the logs, notes 7 and 8 updated
  for the new test skip, the models line corrected.
- Kept as evidence, not rewritten: the live logs, probes and harness scripts that span ran (nested lab and the
  perf2bm burst check), and the round-4 to round-6 records in the council (superseded by rounds 7 to 10).

Attempt 8 (this one) finished what attempt 7 left: the round-9 and round-6 answers (both rounds incomplete),
round 10 (shape, clean), the placeholders in #1016 FACTS.md and its proof README (with the README's style-check
FAILs fixed and `main`'s lint added to `raw/ci.txt`), the #1016 queue item, the #1015 file list, and the copies
of every lane file on the lab host. It checked the two tracker-note claims of attempt 7 against the code and the
burst script.

The Gemini span of 14 Dec (15:05-15:33 UTC) was redone by Claude Fable 5.2 in attempt 2: #1018's decision,
facts, push and bundle at 15:56 UTC, and the #1017 work from FABLE-HANDOFF.md and its draft diff before #1017
was queued at 20:04 UTC.

## Which model wrote what

| Part | Model |
|---|---|
| #1014, #1017 code, texts, proofs | Claude Fable 5.2 (14 Dec) |
| #1015 code, plan, decision, push | Claude Fable 5.2 (14 Dec); FACTS.md and proof README updated by Claude Opus 5.5 in refusal-fallback turns (14 Dec 22:15-22:50 UTC); push.md upstream line, queue-item sentence and README file-list line by Claude Opus 5.5 (writer gate, 15 Dec) |
| #1016 scripts and tests | Claude Fable 5.2 (e92e5710, 14 Dec) |
| #1016 test skip condition, commit message, FACTS.md, push.md, proof README, decision sections of 15 Dec, queue item | Claude Opus 5.5 (writer gate, 15 Dec from 10:09 UTC, attempts 7 and 8) |
| #1016 live runs of 14 Dec 22:45 onward and 15 Dec, bare-metal bursts | Claude Fable 5.2 (first set) and Claude Opus 5.5 (availability-fallback span 15 Dec 03:09-04:04 UTC; logs checked again in attempts 7 and 8) |
| #1018 decision, facts, push, bundle | Claude Fable 5.2 (14 Dec 15:56 UTC, replacing a Gemini 4 Neon version) |
| Tracker notes | Claude Fable 5.2 (notes 1-9); Claude Opus 5.5 (note 10 and parts of notes 6-8, attempt 7) |
| Council critics | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 |

Model record of the lane's attempts: attempt 1 Fable 5.2 (13:49-15:03 UTC 14 Dec), then Gemini 4 Neon 15:05-15:33
(internal work only; everything it wrote that decided code, facts or queue items was redone by Fable in attempt 2);
attempts 2 and 3 Fable 5.2 (two routes), with Claude Opus 5.5 refusal-fallback turns at 22:15 and 22:27 UTC on 14
Dec; attempt 4 Fable 5.2 for 11 messages, then Claude Opus 5.5 03:08-04:03 UTC 15 Dec (availability fallback);
attempt 5 no work (errors); attempt 6 Claude Fable 5.1 09:53-10:08 UTC (notes only); attempt 7 Claude Opus 5.5
through the writer gate, 10:09-11:06 UTC; attempt 8 Claude Opus 5.5 through the writer gate from 11:07 UTC, some
turns on the route ai-gateway-anthropic/claude-opus-5-5 (same model).

## Cleanup

Private lab rcw2b on aws4: removed (15 Dec 04:01 UTC; checked again at 11:40 UTC: no folder on aws3 or aws4, no
QEMU process). Its throwaway qubes went with it. Bare-metal host perf2bm: the two test qubes removed,
`qubes.GetDate` and `clockvm` restored with `rpm -V` as before (the lane's SWAP.log START, END and two FIX
lines); checked again at about 13:31 UTC: `clockvm` at its default, no qube or file of this lane. perf3bm was never
used. Test containers rcw2b-f41 and rcw2b-f41b on aws2: removed at 13:31 UTC.
