# RESUBMIT-V3-core-admin-3: five open PRs in QubesOS/qubes-core-admin brought to the 15 Dec standards

Lane on aws2, one session on 16 Dec 2026 from 03:38Z, on Claude Opus 5.5 (the writer gate moved the lane from Fable 5.2 because Fable access is constrained; family.note). The session's 195 assistant messages up to 04:52Z were all `claude-opus-5-5`, 54 through the `anthropic` route and 141 through `ai-gateway-anthropic` after a provider fallback at about 04:00Z; no other family answered. Four of the five PRs are queued for the judge; #1006 has a decision and a reviewed plan but no queue item, for the reason below. Nothing was pushed, posted or mailed. The record of each step is in `NOTES.md` and the `PR-<n>/` folders.

| PR | keep or rewrite | commits | `git diff --shortstat` against the base, PR head then this revision | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#999](https://github.com/QubesOS/qubes-core-admin/pull/999) `[sec:mid]` | keep the code, split one commit into three | d888a220 tests that pass on main, eb0875cb fix, 645f3835 tests that need the fix | +111 -14, then +111 -14 (tree 66e8a93b, same as the PR head) | CI commands on main and each commit: main's 50 failing storage tests only; unit arms 5 failed, 70 passed, 5 failed | new `proof-for-publish/QubesOS__qubes-core-admin__999-commits`, linking the live proof (tracker c4d15cec) | `RESUBMIT-V3-core-admin-3-PR-999` (pr-revision) |
| [#1042](https://github.com/QubesOS/qubes-core-admin/pull/1042) `[sec:low]` | keep the code, split into fix and tests | d70f1eb0 fix, b2fcac11 tests | +153 -5, then +153 -5 (tree 4477a14e, same as the PR head) | as above, run one at a time; unit arms 2 failed, 15 passed, 2 failed | new `proof-for-publish/QubesOS__qubes-core-admin__1042-commits`, linking the live proof (tracker 0a6f3771) | `RESUBMIT-V3-core-admin-3-PR-1042` (pr-revision) |
| [#1014](https://github.com/QubesOS/qubes-core-admin/pull/1014) `[bug:mid]` to `[sec:low]` | reuse the earlier rework (lane RESUBMIT-CODE-core-admin-w2b), split into fix and tests; new title | 01382c70 fix, 083173d3 tests | +63 -1, then +46 -1 (tree 6481b6cf) | as above; unit arms 2 failed, 2 passed, 2 failed | new `proof-for-publish/QubesOS__qubes-core-admin__1014-r2` (live run of 14 Dec on this tree, README written again from the raw logs) | `RESUBMIT-V3-core-admin-3-PR-1014` (pr-revision) |
| [#997](https://github.com/QubesOS/qubes-core-admin/pull/997) `[feat:mid]` | rewrite: the earlier rework's four-line commit (lane RESUBMIT-CODE-core-admin-w2a) replaces the GPT-written head | e3e4525e | +7, then +4 (tree 0a3e698a) | CI commands on main and the commit: main's failing storage tests only; no unit test exists for default policy lines | new `proof-for-publish/QubesOS__qubes-core-admin__997-commits`, linking the live proof (tracker 13df56b3) | `RESUBMIT-V3-core-admin-3-PR-997` (pr-revision) |
| [#1006](https://github.com/QubesOS/qubes-core-admin/pull/1006) `[perf:mid]` | rewrite needed: planned and reviewed, not implemented | none new (PR head 8b194aea, held rebase 556875ea) | +222 -21 and +996 test lines at the PR head; the rebase +246 -21 and +1047 test lines; unchanged here | rebase: style-check FAIL test-ratio (785 test code lines for 151 non-test lines); shape round 1: shrink | needs a new KSM-free bare-metal run on a quiet host | none: held with a recorded reason (below) |

Diffs only shrank or stayed the same; none grew. No maintainer asked for any of these changes since our last answers, so no item has `reply_file`. On #999 our question to marmarek of 15 Dec stays open in the thread.

## #1006: why there is no queue item

The shape round on the held rebase said shrink (five blocking points), and style-check fails it on test-ratio. The plan round then turned the rework into a redesign: keep the raised-maximum rule (the PR's own measurements show a regression without it), fix the reservation timer with a test that observes the earlier balance, share one `mem_info()` result between `algo.balance()` and `do_balance()`, keep the existing significance rule under memory pressure unless a failing case justifies a change, and use three commits. The production code then changes, so the performance claim and its regression checks need a new run on a KSM-free bare-metal Qubes OS 4.3.2 host. perf3bm, the only such host, ran about 30 qubes of other lanes at 04:46 UTC, and swapping qmemman there would disturb them and make the balance counts meaningless. `PR-1006/DECISION.md` lists what an implementation lane gets (plan, two council rounds with all points accepted, the rebased bundle, the REBASE-1006 proof scripts). The held item REBASE-1006-revision stays held.

## Follow-ups for the orchestrator

- QubesOS/qubes-issues#11371 (ours) still carries `[bug:mid]` and a functional Brief summary; with #1014 now `[sec:low]`, its title and Brief summary need the same change (D4.9). This lane didn't queue an issue edit.
- #999 and #1042 both add a test after `test_180_shutdown` in `qubes/tests/vm/mix/net.py`; whichever is merged second needs a rebase. #1042 also conflicts with #1011 in `qubes/vm/mix/net.py`, as its earlier item recorded.
- #1006: an implementation lane with a quiet bare-metal window (above).

## Proof folders to publish

Each holds a README written by Claude Opus 5.5 in this lane and checked with `style-check --kind issue` (no failure), and no file name that the tracker's `.gitignore` excludes (`git check-ignore` on the lab host).

| Folder in `proof-for-publish/` | For | Links |
|---|---|---|
| `QubesOS__qubes-core-admin__999-commits` | #999: per-commit CI, unit arms, decisive live lines | live proof at tracker c4d15cec |
| `QubesOS__qubes-core-admin__1042-commits` | #1042: per-commit CI (serial), unit arms | live proof at tracker 0a6f3771 |
| `QubesOS__qubes-core-admin__1014-r2` | #1014: the live run of 14 Dec (raw logs, scripts, environment), per-commit CI, unit arms | replaces tracker 993fe4e6 |
| `QubesOS__qubes-core-admin__997-commits` | #997: CI on the commit and its base, what the policy decision depends on | live proof at tracker 13df56b3 |

## Models used, per step

From this session's transcript (195 assistant messages, all `claude-opus-5-5`), the writer sessions' `MODEL.txt`, the council round summaries, RESUBMIT-ATTRIB/attribution.json and the earlier lanes' transcripts on aws2. The same record is in each queue item's `models` field.

| Step | #999 | #1042 | #1014 | #997 |
|---|---|---|---|---|
| finding | Gemini 4 Carbon | Claude Opus 5.5 and Gemini 4 Neon | unknown (attribution.json) | unknown (companion policy for #703) |
| verification, earlier | Kimi K3, Claude Opus 5.5; live run by Claude Fable 5.2 (logs packaged by Gemini 4 Neon with Fable's scripts) | Gemini 4 Neon, Claude Fable 5.2, Claude Opus 5.5 | Claude Opus 5.5 (12 Dec), Claude Fable 5.2 (14 Dec, this tree) | Claude Opus 5.5 (earlier run), Claude Fable 5.2 (this commit) |
| verification, this lane | Claude Opus 5.5 (CI per commit, unit arms) | same | same | same (CI) |
| code | Claude Fable 5.2 from a draft by Claude Opus 5.5; three `test_006` lines written again and the split by Claude Opus 5.5 | Claude Fable 5.2 and Claude Opus 5.5; split by Claude Opus 5.5 | handlers by Claude Opus 5.5, comments, tests and message by Claude Fable 5.2; split by Claude Opus 5.5 | Claude Fable 5.2 (replaces a GPT 6.2 Astra head) |
| review, earlier | Claude Opus 5.5; GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Neon (REV-999-SHAPE) | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 (16 rounds) | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (RCW2B-1014) | Claude Opus 5.5; GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (RESUBMIT-w2a-PR997) |
| review, this lane | GPT 6.3 Astra (plan, shape, prose) | GPT 6.3 Astra (plan, shape, prose) | GPT 6.3 Astra (plan rounds 1 and 2, shape, prose) | GPT 6.3 Astra (plan, shape, prose) |
| text | Claude Fable 5.1 (prose_writer.py), cuts by GPT 6.3 Astra, disclosure by Claude Opus 5.5 | same | same | same, plus one skimmed sentence removed by Claude Opus 5.5 |
| kind judgement | sec:mid kept, Claude Opus 5.5 | sec:low kept, Claude Opus 5.5 | bug:mid to sec:low, Claude Opus 5.5, confirmed by GPT 6.3 Astra | feat:mid kept, Claude Opus 5.5 |
| proof README, decision, facts, push file, item | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 |

For #1006 this lane did only planning and review: plan and decision by Claude Opus 5.5, shape and plan rounds by GPT 6.3 Astra.

## Checks and cleanup

- style-check on every commit message, branch, body and proof README: no failure; every WARN has its sentence in `NOTES.md`.
- No VM, qube or lab was started; the test containers ran with `--rm`; no package was swapped anywhere.
- `skills loaded` and `guide read` lines are at the top of `NOTES.md`; there was no context compaction before the last edit.
