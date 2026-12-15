# RESUBMIT-CODE-core-admin-w2d: summary

The three open pull requests QubesOS/qubes-core-admin#1025, #1026 and #1030 were reworked under the rules of
14 Dec 2026, as their code author. All three revisions are smaller than the PRs are today. Each has a decision,
a council record that ends with a clean shape round on the exact tree, an end-to-end proof on Qubes OS 4.3.2 and
a queue item for the judge. Nothing was pushed, posted or mailed.

| PR | keep or rewrite | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|
| #1025 | rewrite, smaller: one commit; the guard in both `created-by-*` handlers stays, the commit that stopped disposables from copying the tag is dropped, the tests moved into the Admin API fixture | 6 files +62 -3 → 3 files +34 -2 | unit: the two new tests fail with main's code, pass on the commit, fail again with either guard taken out; CI's black, pylint and mypy exit 0, and the touched test modules pass on `main` (328) and on the commit (330) | live on Qubes OS 4.3.2, `qubes-core-dom0` 4.3.53 stock, rebuilt with the change, stock again, with the must-keep list: `proof-for-publish/QubesOS__qubes-core-admin__created-by-removed-qube/` | `JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-w2d-1025.json` (pr-revision), queued 14 Dec 20:23:37Z |
| #1026 | rewrite, smaller policy: the two rules the reported failure needs (+3 instead of +7); plus the integration test the plan round asked for, as its own commit | 1 file +7 → 2 files +29 (policy +3, test +26) | policy evaluation with the qrexec parser (2 of 14 calls change); CI's commands on `main`, the policy commit alone and both commits: exit 0, 328 passed; integration test fails on stock, passes rebuilt, fails on stock again | two live runs on Qubes OS 4.3.2 (stock, rebuilt, stock again), including a named disposable on a system with a default disposable template: `proof-for-publish/QubesOS__qubes-core-admin__paranoid-restore-policy/` | `JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-w2d-1026.json` (pr-revision), queued 15 Dec 11:54:20Z |
| #1030 | rewrite of the tests, smaller; the fix (five deleted lines) and the changed `test_613` assertion are kept | 3 files +60 -6 → 3 files +47 -6 | unit: `test_613` fails with main's code, passes on the commit, fails with the chown put back; CI as on `main` (328); integration tests fail on stock, pass rebuilt, fail on stock again; `test_102` fails with the restore client's own chown disabled | live on Qubes OS 4.3.2 for the final test file, stock, rebuilt from the commit's backport, stock again, with full-display screenshots of the Qubes Backup wizard: `proof-for-publish/QubesOS__qubes-core-admin__dom0-home-chown/` | `JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-w2d-1030.json` (pr-revision), queued 14 Dec 21:59:45Z, note updated 15 Dec 10:55:23Z |

Every folder named here is in `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-admin-w2d/`:
`PR-<n>/` has DECISION.md, PLAN.md, FACTS.md, push.md, the bundle, the patch files, the logs and the queue item.
The council records are in `/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-w2d-<n>/`.

## Final branches

| PR | commits on `main` `a9419362` | tree to push | replaces |
|---|---|---|---|
| #1025 | `0d9fbc20c210b57359aa05e9193cc815bc16ff1b` | `5faa45102323a06f4dcb519afae1453f47b8c6f8` | `bc55cf91` (2 commits) |
| #1026 | `e0c455bb398be2dcefce10898c96d858370e5d21`, `40d5aff1c14356ac15a8e92f1452461f0cebbae9` | `5adf741151a9fb1be858a96f92f698c48936e01a` | `08850ae9` (1 commit) |
| #1030 | `8e49acd89f48dd6d17facc08c8ec612e174b948a` | `131973b2732bdc59159f1c3815f2a73f4ae2d516` | `323a8efc` (1 commit) |

All commits: author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`,
unsigned (the judge signs), no `Co-authored-by`. Checked again on 15 Dec from the bundles: heads and trees as in
the table. `main` moved to `fb2b66d8` on 14 Dec (one commit by ben-grande, `qubes/tests/integ/misc.py` only);
`git merge-tree` of each branch with it is clean, so the branches stay on `a9419362` and the trees stay the
reviewed ones.

## Council records

| PR | round 1 (plan) | round 2 (patch) | round 3 (patch) | round 4 (shape, on the tree to push) |
|---|---|---|---|---|
| #1025 | 3 blocking points, answered | 1 blocking point, rejected with evidence | clean | clean, three times `ship` |
| #1026 | 9 blocking points, answered | 1 blocking point, fixed (the test repeated its neighbours' steps) | clean, 2 valid critiques (see below) | clean, three times `ship` |
| #1030 | 6 blocking points, answered | 1 blocking point, fixed (the tests' own file helper could truncate and delete a file in dom0 home) | clean, 2 valid critiques (see below) | clean, three times `ship` |

The shape rounds' critics were GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 for all three PRs, each session
on its own model. The code's writers are Anthropic models, so GPT 6.3 Astra and Gemini 4 Neon are the two shape
critics outside that family. Each round folder has SUMMARY.md and RESPONSES.md; each shape round also has
TREE.txt with the tree and the sha256 of the patch files it reviewed.

Two patch rounds had fewer than three critiques:

- #1030 round 3: the third critic, GPT 6.3 Astra, never got a critic slot in 2 h 16 min, because the council
  tool's slot limit was changed on disk while the round waited. I stopped it and wrote that round's SUMMARY.md by
  hand; its first paragraph says so. GPT 6.3 Astra reviewed the final tree in the shape round.
- #1026 round 3: the first try (14 Dec 21:57-22:21 UTC) ended incomplete with no valid critique, because every
  critic hit gateway or provider errors. It is kept as `round-3-incomplete-1/` with a RESPONSES.md that says so.
  The second try (15 Dec 10:50-11:39 UTC) was clean with Gemini 4 Neon and Gemini 4 Carbon; GPT 6.3 Astra and
  Claude Opus 5.5 ended after 11 s and 16 s without an answer and count as not done. Both reviewed the final tree
  in the shape round.

## What changed on 15 Dec

- #1026: the decision said that whether the restore disposable may tie a restored qube to an existing
  disposable template was an open question. It isn't: after marmarek wrote on QubesOS/qubes-issues#11414 "I'd
  say currently it works as intended", we closed that issue and QubesOS/qubes-core-admin#1033 on 14 Dec at 19:27
  and 19:28 UTC. DECISION.md, PLAN.md, FACTS.md, push.md and the tracker note now say so. The decision stands on
  its other ground: disposable creation and notes are in neither the report nor the reporter's own list of
  rules. The reporter's other lines aren't needed with client 4.3.36 (`admin.property.Get` is a dom0-only method,
  and the restore imports volumes with `Import` or `ImportWithSize`).
- #1026: patch round 3 ran again, then the shape round, then FACTS.md was confirmed and the item queued.
- #1030: the lane TIGHTEN-COMMENTS writes the edit of our comment on QubesOS/qubes-issues#8867 for this revision,
  as queue item `TIGHTEN-POSTS-20261214-r19-QubesOS-qubes-issues-8867-c7688858107`, in sentences true of both
  trees. push.md step 4, FACTS.md and the queued item's note now point there, so the judge makes one edit, not
  two. The item was unclaimed when I changed its note, and the lane copy equals the queued file.
- The #1026 proof README's model line now lists Gemini 4 Carbon among the reviewers (style-check `--kind issue`:
  0 FAIL, 0 WARN).

## Tracker notes (nothing of them is sent)

- `PR-1025/tracker-note-dispvm-created-by.md`: disposables copy the `created-by-*` tag of their disposable
  template; the dropped commit of #1025, and what points each way.
- `PR-1026/tracker-note-paranoid-restore-gaps.md`: paranoid mode restore skips named disposables and loses qube
  notes; the dropped rules of #1026 (updated on 15 Dec: the design question is closed; 0 FAIL, 0 WARN).
- `PR-1030/tracker-note-test-helper.md`: the dom0 home restore test leaves its directory behind if restore
  itself fails.

## Texts that need an edit in place (for the judge; listed in each push.md)

- #1025: the title loses ", don't copy them to disposables"; our comments on QubesOS/qubes-issues#8618, #9963 and
  #9256 describe the dropped commit.
- #1026: the title becomes the policy commit's subject; our comment on QubesOS/qubes-issues#8481 lists the rules
  of the first version. QubesOS/qubes-core-admin#1033 is closed, so its body needs no edit.
- #1030: one sentence of our comment on QubesOS/qubes-issues#8867, written by the lane TIGHTEN-COMMENTS (see
  above). The held item `TIGHTEN-POSTS-20261214-r06-QubesOS-qubes-core-admin-1030` must not be applied.

Read again on 15 Dec at 10:42 UTC: our comment is still the last one on each of those issues, so nobody has
answered or quoted it, and no person has reviewed or commented on any of the three PRs (one Codecov comment
each). So `not_before` is empty on every item.

## Who wrote what

| Part | Model |
|---|---|
| Code, tests and commit messages of the three revisions | Claude Fable 5.2 (14 Dec). Kept from earlier versions: in #1030 the five removed lines, the changed `test_613` assertion and the first version of the two tests (Claude Opus 5.5, lane REPLY-8867); in #1025 and #1026 the guard lines and the two rule lines are character for character those of the first versions, whose model is not recorded |
| DECISION.md, PLAN.md, FACTS.md, push.md, proof READMEs, tracker notes, council responses up to round 4 of #1025 and #1030 and round 2 of #1026, the queue items of #1025 and #1030, lane notes up to 22:07 UTC on 14 Dec | Claude Fable 5.2 |
| Lane notes and a draft of this summary, 14 Dec 22:07-22:21 UTC | Claude Opus 5.5, after a provider error moved the session; no code and no commit message |
| The lane note of 15 Dec 09:59 UTC and the saved command of #1026 round 3 | Claude Fable 5.1 (attempt 6) |
| From 15 Dec 10:37 UTC: the update sections of #1026's DECISION.md and PLAN.md; the changes to #1026's FACTS.md, push.md, tracker note and proof README model line; #1030's push.md step 4, FACTS.md line and queue-item note; the responses of #1026 round 3 (both tries) and round 4 and its TREE.txt; the #1026 queue item; lane notes; this summary; STATUS | Claude Opus 5.5 (the writer gate chose it at 10:37:11 UTC under the 15 Dec rule: Fable 5.2 access is constrained, Fable 5.1 or Opus 5.5 write instead). No code and no commit message changed |
| Reviews | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Gemini 4 Carbon in the council rounds |

## Model record

Assistant messages in the lane transcripts (`attempt-*/out.jsonl` and `out.jsonl` on the lane host), by model:

| Time (UTC) | Model | Messages | What happened |
|---|---|---|---|
| 14 Dec 13:49:48 to 16:26:10 | Claude Fable 5.2 (anthropic) | 211 | attempt 1 |
| 14 Dec 16:28:36 to 16:43:27 | Gemini 4 Neon (fallback after a provider error) | 26 | wrote the 23 files listed below; the orchestrator's writer guard stopped the lane |
| 14 Dec 16:44:41 to 18:35:02 | Claude Fable 5.2 (anthropic) | 124 | attempt 2 (46 of them empty provider errors) |
| 14 Dec 18:36:04 to 18:45:21 | Claude Fable 5.2 via ai-gateway-anthropic | 9 | provider errors only |
| 14 Dec 19:08:00 to 21:11:58 | Claude Fable 5.2 (anthropic) | 220 | attempt 3 |
| 14 Dec 21:12:02 to 22:07:27 | Claude Fable 5.2 via ai-gateway-anthropic | 109 | the same model through another route |
| 14 Dec 22:07:44 to 22:21:40 | Claude Opus 5.5 via ai-gateway-anthropic | 21 | notes and a summary draft, no code |
| 14 Dec 22:51:42 to 22:57:47 | Claude Fable 5.2 (both routes) | 19 | provider errors only; attempt 3 ended |
| 15 Dec 03:06 to 03:09 and 07:28 to 07:31 | Claude Fable 5.2 | 20 each | attempts 4 and 5: error turns only, no tool call |
| 15 Dec 09:53:30 to 10:08:42 | Claude Fable 5.1 (both routes) | 37 | attempt 6: state check, one lane note, one saved command; started nothing |
| 15 Dec from 10:37:19 | Claude Opus 5.5 (anthropic) | this run | attempt 7: every assistant message on that model, no fallback |

The lane note of 15 Dec 09:59 UTC gave larger counts for attempt 3 (1355 and 95 messages); those counted other
events too. The counts above are assistant messages only.

## Files redone after the Gemini span

Gemini 4 Neon wrote no code, no commit message and no text. Every file it wrote is quarantined, unused, in
`scratch/recovery/gemini-written/` on the lane host, and each was replaced by Claude Fable 5.2 where it was
needed:

| Quarantined file | Replaced by |
|---|---|
| `out/PR-1026/ci-lint.log` | `checks-main-a9419362.log`, `checks-pr1026-e0c455bb.log`, `checks-pr1026-40d5aff1.log` (`ci/run-checks.sh`) |
| `out/PR-1026/lab-raw/26-stock.log` (a copy fetched from the test system) | fetched again; identical to the file the lab script wrote (checked by sha256 before the test system was cleaned) |
| `out/PR-1030/backport-on-v4.3.53.diff` | made again by `scratch/backport-1030.sh`, now for commit `8e49acd8` |
| `out/PR-1030/ci-rework-verify.log` | `checks-pr1030-8e49acd8.log` |
| `out/PR-1030/rework-vs-e4f81ba1.diff` | not needed |
| `out/PR-1030/rpm-payload-diff.txt` | made again by `ci/payload-diff.sh` for the final package |
| `out/PR-1030/unit-three-arms.log` | made again by `ci/run-arms.sh` for commit `8e49acd8` |
| `rpms/pr1030/` (8 files: package, spec, tarball, build logs, hashes) | built again twice by `ci/build-rpm.sh`; the final package has sha256 `76f9e8dc...` |
| `scratch/build-pr1030.sh`, `scratch/rpm-diff.py`, `scratch/run-1030-3arm.sh`, `scratch/pr1030-prod-integ.diff`, four `scratch/msg-*.txt` | not used |

No file dated inside the Gemini span exists outside that folder on the lane host, and none in the lane dir on the
lab host, the judge queue or the council folders.

## Labs and cleanup

- Shared test system: my test qubes were removed on 14 Dec at 19:47 UTC and my working directory there at
  22:03 UTC. Checked again on 15 Dec: no qube or directory of this lane, the stock `qubes-core-dom0` 4.3.53
  installed, `rpm -V` as before the tests.
- Private test VM on the KVM host: shut down on 14 Dec at 21:50:22 UTC. Its directory with the 6.2 GB disk image
  was removed on 15 Dec at 11:56:36 UTC, after each of the 126 logs and screenshots in it was checked by sha256
  against the lane dir. The 18 files that had no copy there were copied first, to `lab-private-host-copy/`.
- No process, monitor or council round of this lane is left running.

## For the judge

- #1030 round 3 has a hand-written SUMMARY.md, and #1026 round 3 has an incomplete first try kept beside it
  (see above).
- QubesOS/qubes-issues#8481 is labelled `P: major`; #1026 has `[bug:mid]` in its title. The priority judge
  decides whether the tag follows the label.
- Each `traces.md` has 36,135 (#1025), 57,533 (#1026) or 57,467 (#1030) characters, so a PR body has about 8,000
  characters left for the visible text and the trailer lines.
- The proof folders replace the tracker folders of the same names. Publish them before the bodies are written, so
  the permalinks exist.
- Don't rebase any branch: `main` has moved by one unrelated commit, the merges are clean, and the shape reviews
  are for these trees.
