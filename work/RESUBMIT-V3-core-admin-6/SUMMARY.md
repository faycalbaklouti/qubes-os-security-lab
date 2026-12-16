# RESUBMIT-V3-core-admin-6: summary

This lane brought our open PRs QubesOS/qubes-core-admin#1017, #1018, #1021 and #1023 up to the standards of 15 Dec
2026. Written by Claude Opus 5.5 (the writer gate started this lane on Opus 5.5 because Fable is constrained) on
16 Dec 2026. All four PRs were read again from the GitHub snapshot of 06:16 UTC: each is open and unchanged since
12 Dec, with only the Codecov bot's comment and no review.

| PR | keep or rewrite | commits | diff before -> after (`git diff --shortstat` against the base) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#1017](https://github.com/QubesOS/qubes-core-admin/pull/1017) `[sec:low]` (was `[bug:low]`) | keep the held rework's code (Claude Fable 5.2), split | fix 787840e7, tests 7088c12a; tree f2dd29ee | 2 files +35 -2 -> 2 files +25 -2 | test_313: base fails, fix passes, reverted fails, merged into main fb2b66d8 passes; CI's black, pylint 10.00/10, mypy pass on both commits; full suite: the same 50 failing ids as the base | live run of 14 Dec on the same tree, new page `proof-for-publish/QubesOS__qubes-core-admin__1017-r2` | `JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-6-PR-1017.json`, pr-revision |
| [#1018](https://github.com/QubesOS/qubes-core-admin/pull/1018) `[bug:low]` | keep the commit (docs only, nothing to split) | ac008e38 unchanged; tree 26666fb7 | 1 file +9 -> unchanged | Sphinx three-arm build of 14 Dec; this lane: CI's lint passes, the release4.3 suite has the same 17 errors on the base and the commit | new page `proof-for-publish/QubesOS__qubes-core-admin__1018-r2` | `...-PR-1018.json`, pr-keep |
| [#1021](https://github.com/QubesOS/qubes-core-admin/pull/1021) `[bug:low]` | keep the held fix (Claude Fable 5.2), split; test shrunk after the shape round | fix 471d013e, tests 731d27ca; tree 71e4a59a | 2 files +11 -1 -> 2 files +47 (held rework +56) | test_617: base fails, fix passes, reverted fails, merged passes (105 passed); CI's lint passes on both commits; full suite: the same 50 ids as the base | published 14 Dec run (tracker 82aa452b), same xen.xml change | `...-PR-1021.json`, pr-revision |
| [#1023](https://github.com/QubesOS/qubes-core-admin/pull/1023) `[bug:low]` | keep the held rework's code (Claude Fable 5.2), split | fix 3dae95f8, tests 3f8c906b; tree 0fb89e09 | 2 files +33 -> 2 files +33 | both tests fail on the base (the constant is missing), pass with the fix, fail reverted, pass merged (23 passed); CI's lint passes; full suite: the same 50 ids as the base | published 14 Dec run (tracker af7cdf61), same tree | `...-PR-1023.json`, pr-revision |

Every item has an empty `not_before`, the shape round's tree hash, and the council records listed in it.

## Council

| PR | plan | shape (last code review, on the shipped tree) | prose (cut-only) |
|---|---|---|---|
| #1017 | round 1, GPT 6.3 Astra: 5 blocking points answered (kind changed to sec, limits, 4.3 status, proof scope, folds) | round 2, GPT 6.3 Astra: ship, f2dd29ee | body rounds 1 and 2, GPT 6.3 Astra: clean |
| #1018 | round 1, GPT 6.3 Astra: 2 answered | round 2, GPT 6.3 Astra: ship, 26666fb7 | body round 1: clean |
| #1021 | round 1, GPT 6.3 Astra: 2 answered (fix subject reworded) | round 2 shrink (use `DeviceAssignment.new()`, drop the fixed UUID and netvm line, removals only, tests re-run), round 3 ship on 71e4a59a | body round 1: clean |
| #1023 | round 1, Gemini 4 Neon (GPT 6.3 Astra's answer was cut off): 5 answered (timing sentence in the fix message reworded, tree unchanged) | round 2, GPT 6.3 Astra: ship, 0fb89e09 | body round 1: clean |

Every round has its RESPONSES.md under `/srv/lanes/council/<item>/round-<n>/` and on the lab host in `COUNCIL/`. The
final bodies are the cut texts of their last round, with these recorded exceptions: #1017 restores "This was shown on
a main build in a Qubes OS 4.3.2 dom0:", a security ground the cut removed; #1021 differs only in whitespace; #1023's
title stays the commit subject, which the cut had reworded.

## For the orchestrator

- Publish first: `proof-for-publish/QubesOS__qubes-core-admin__1017-r2` and `__1018-r2` (READMEs by Claude Opus 5.5
  from the raw logs). Then replace PROOF_URL in the #1017 and #1018 bodies. Every proof file passed
  `git check-ignore`, and none holds a lab host name or IP (one line naming the test host was changed to "a test
  container"; the README says so).
- #1017 is now `[sec:low]`. Our issue QubesOS/qubes-issues#11374 still carries `[bug:low]` and says Qubes OS 4.3
  is affected. It needs the same tag, the security grounds in its Brief summary (D4.9), and the 4.3 correction,
  because release4.3 has no option parser. This lane prepared no issue edit.
- Titles change for #1017, #1021 and #1023 (each becomes its fix commit's subject plus the tag). #1018's title stays.
- Reused code: all four come from Claude transcripts on aws2. #1017 is from RESUBMIT-CODE-core-admin-w2b attempt-2
  (claude-fable-5-2). An earlier Gemini 4 Neon span in attempt-1 also carried the fix line, but attempt-2 wrote it
  again. #1021 and #1023 are from RESUBMIT-CODE-core-admin-w2c attempts 1 to 3 (claude-fable-5-2 only). The
  #1018 commit is Claude Opus 5.5's (12 Dec, attribution.json).
- The four earlier held items (`held/RESUBMIT-CODE-core-admin-w2b-1017`, `-1018`, `w2c-1021`, `w2c-1023`) are
  superseded by these items.

## Tracker note (non-security, not queued)

- #1023: the limit bounds one request. A qube can still add up to 1024 new `supported-rpc.*` names per call and
  repeat the call, so the total that `qubes.xml` stores per qube is not bounded by this change (the reader point of
  the #1023 prose round). Not folded into the PR.

## style-check WARNs and their answers

- Fix commit of #1021: S11 on "--", line 5 of the code author's message (the token `--required` in prose). It is a
  command option, not a dash.
- Shape check, #1018: same-stmt on the table border line. A reST simple table needs it three times.
- Shape check, #1021 and #1023: test-copy. #1021 builds three devices in one TestQubesDB fixture. #1023 follows the
  neighbouring tests' `configure_qdb` setup. Both shape rounds agreed.
- #1021 body: `lead` and `T1` on the cutter's first sentence. The code name there is the command the user types (W1).
- Proof READMEs: W11 on the file lists of the "Files" section of #1017-r2. File names are what that list is for.

## Which model did what

| Step | Model |
|---|---|
| Decisions, plans, facts, push notes, proof READMEs, queue items, this file | Claude Opus 5.5 (this lane) |
| Commit split, commit messages of the tests commits, #1021 fix subject, #1023 timing sentence, #1021 test removals | Claude Opus 5.5 (this lane) |
| Fix and test code of #1017, #1021, #1023 | Claude Fable 5.2 (earlier lanes, see above) |
| #1018 commit | Claude Opus 5.5 (12 Dec) |
| PR bodies | Claude Opus 5.5 through prose_writer.py in a clean context; small edits before and after the cuts and the disclosure sentences by Claude Opus 5.5 (this lane) |
| Council critics | GPT 6.3 Astra (all rounds but one), Gemini 4 Neon (#1023 plan round) |
| Unit arms and CI runs | Claude Opus 5.5 (this lane), in the Fedora 41 test container on aws2 |

No refusal-fallback model answered in this lane's session: every assistant message in its transcript is claude-opus-5-5.

## Cleanup

This lane started no VM and no throwaway qube. Its test containers ran with `--rm`. The temporary source copies
under `/var/tmp/rv3ca6-ci` were removed after each run. Worktrees and scratch files stay under
`/srv/lanes/RESUBMIT-V3-core-admin-6/work` on aws2.

## Hold answer, 16 Dec (RESUBMIT-V3-core-admin-6-PR-1017)

The pre-judge held PR-1017 because the PR says [sec:low] while our issue QubesOS/qubes-issues#11374 was edited to [bug:low], and because the body cites c62902d2, release4.3 and vm_shutdown without the proof page showing them. The orchestrator kept [sec:low] (ORCHESTRATOR-DECISIONS.md, 16 Dec 09:07Z), and GPT 6.3 Astra, a second family, agreed from the 14 Dec logs in plan round 3.

| Point | What changed |
|---|---|
| Tag | Kept [sec:low]; the title and grounds are unchanged. The issue #11374 is left for an issue lane (item notes). |
| References | The proof page has a new section "Which branches have the bug" and raw/upstream-refs-16dec.txt (git branch --contains, git log -S, the release4.3 handlers, vm_shutdown). The body keeps the references. |
| Proof README | Wording fixes from plan round 3 ("on main but not on 4.3", "qubesd logs each invalid option", "main at fb2b66d8"). style-check: 0 failures, 2 warnings on the Files list, which has to name the files. |
| FACTS.md | The date of c62902d2 is 15 Oct 2026, not Aug 2026. |
| Body | Prose round 3 (body item): 4 cuts taken, "This was shown on a main build in a Qubes OS 4.3.2 dom0" restored (a security ground; style-check FAILs without it). style-check: 0 failures, 0 warnings. PROOF_URL restored for the republish. |
| Code | Unchanged: tree f2dd29ee, bundle and commits as queued, shape round 2 said ship. |

The hold is not cleared: plan round 3 (the code item's third round) ended blocking. Its points are (1) "only on main" on the proof page, fixed; (2) a per-step model list on the proof page, not done because the pipeline writes it from the models field; (3) the body wasn't in the plan packet, so it went through prose round 3 afterwards. The orchestrator decides on a round 4 or accepts these answers (RESPONSES.md in COUNCIL/RESUBMIT-V3-core-admin-6-PR-1017/round-3).

Models for this answer: Claude Opus 5.5 (this lane: plan, proof README section and fixes, raw file, restoration, item update); GPT 6.3 Astra (plan round 3 critique and kind check, prose round 3 cuts and reader).
