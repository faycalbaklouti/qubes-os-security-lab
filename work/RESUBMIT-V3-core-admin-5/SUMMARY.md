# RESUBMIT-V3-core-admin-5: summary

Task: bring QubesOS/qubes-core-admin #1026, #1030, #1007, #1010 and #1011 up to the 15 Dec 2026 standards, as
their code author. Written on 16 Dec 2026 by Claude Opus 5.5 (`claude-opus-5-5`, the model this session ran on
for every message; the writer gate's choice while Fable 5.2 access is constrained). Nothing was pushed, posted or
mailed. No VM, qube or lab was started; the only compute was CI containers on aws2 (removed after each run).

## Result

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#1026](https://github.com/QubesOS/qubes-core-admin/pull/1026) | keep the w2d rewrite, unchanged (already fix then tests); new title `[bug:high]` and body | 2: policy fix, then integration test | 1 file +7 -> 2 files +29 | CI lint and four unit modules on main, policy commit and both commits (earlier lane; same commits); live stock / rebuilt / stock and integration test three arms (earlier lane, same tree) | [paranoid-restore-policy](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f8afe7f90c7385a446299ef06538b181b363c753/proofs/QubesOS__qubes-core-admin__paranoid-restore-policy/README.md) | `RESUBMIT-V3-core-admin-5-PR-1026` (pr-revision), tree `5adf7411` |
| [#1030](https://github.com/QubesOS/qubes-core-admin/pull/1030) | keep the w2d rewrite, split into 3 commits; new body | 3: drop stale test_613 assertion, fix, tests | 3 files +60 -6 -> 3 files +47 -6 | this lane: black, pylint, mypy, api_admin + backup modules (310 passed) on main and each commit; earlier lane: unit three arms, live stock / rebuilt / stock with screenshots, same tree | [dom0-home-chown](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2244aefa063a68695c7c3dc2adcdadbc8656cbff/proofs/QubesOS__qubes-core-admin__dom0-home-chown/README.md) | `RESUBMIT-V3-core-admin-5-PR-1030` (pr-revision), tree `131973b2` |
| [#1007](https://github.com/QubesOS/qubes-core-admin/pull/1007) | withdraw (w2a decision confirmed) | none ship | 2 files +95 -> nothing | none needed; measurements of the earlier proof | [measurements](https://github.com/faycalbaklouti/qubes-os-performance-review/blob/dce1c012e117024ea9bd25d86a6ec8f158536aeb/impl/maintenance/evidence/bare-metal-rpm-tarwriter/README.md) | `RESUBMIT-V3-core-admin-5-PR-1007` (pr-withdraw: closing comment) |
| [#1010](https://github.com/QubesOS/qubes-core-admin/pull/1010) | withdraw (w2a decision confirmed) | none ship | 2 files +36 -> nothing | none needed; the 12 Dec test record | [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d07a6fff5845e1643a8eeefe3cc0a09d43544d24/proofs/QubesOS__qubes-core-admin__1010/README.md) | `RESUBMIT-V3-core-admin-5-PR-1010` (pr-withdraw: closing comment) |
| [#1011](https://github.com/QubesOS/qubes-core-admin/pull/1011) | keep the w2a rewrite, split into fix and tests; new title and body | 2: fix, then unit test | 3 files +1093 -31 -> 2 files +45 | this lane: black, pylint, mypy, vm/mix/net + vm/qubesvm modules on main (117), fix commit (117), tests commit (118); earlier lane: three arms and mutations, full suite, bare-metal live run, same tree | [1011-revision](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/acbd96320e9abef4644c2d9bc958a6499a45b08c/proofs/QubesOS__qubes-core-admin__1011-revision/README.md) | `RESUBMIT-V3-core-admin-5-PR-1011` (pr-revision), tree `1639582a` |

No new end-to-end run was needed: every shipped tree is byte for byte the tree the published proof tested
(`git rev-parse HEAD^{tree}` in each PR-<n>/TREE.txt). No proof folder to publish.

## Council records (lab host COUNCIL/, aws2 /srv/lanes/council/)

| Item | Round 1 | Round 2 |
|---|---|---|
| `RESUBMIT-V3-core-admin-5-PR-1026` | plan, blocking (5), answered | shape on `5adf7411`, clean, ship |
| `RESUBMIT-V3-core-admin-5-PR-1030` | plan, blocking (3), answered: layout changed to three commits | shape on `131973b2`, clean, ship |
| `RESUBMIT-V3-core-admin-5-PR-1011` | plan, blocking (4), answered | shape on `1639582a`, clean, ship |
| `RESUBMIT-V3-core-admin-5-PR-1007` | plan, blocking (1: no unreviewed body edit), answered by dropping the edit | plan, clean |
| `RESUBMIT-V3-core-admin-5-PR-1010` | plan, blocking (2, same point), answered by dropping the edit | plan, clean |
| `...-PR-1026-body`, `-1030-body`, `-1011-body` (rounds 1-2) | prose cut-only, clean | prose cut-only, clean; final body = round-2 cut text plus the restorations in RESPONSES.md |
| `...-PR-1011-body` round 3 (hold answer) | | prose cut-only on the held body, clean; final body = round-3 cut text byte for byte, nothing restored |
| `...-PR-1007-body`, `-1010-body` | reply cut-only, clean; final comment = cut text byte for byte | |

Every critic was GPT 6.3 Astra (another family than the writer, Claude). Every round folder has RESPONSES.md;
shape rounds have TREE.txt.

## Mechanical checks and the answer to every WARN

- Bodies (`--kind pr-body`): 0 failures. #1026 1 WARN W11 (one sentence names `--ignore-missing`,
  `--skip-broken`, `default_template`, `default_dispvm`): those are the option and property names users type and
  see in the error. #1030, #1011: 0 warnings.
- Comments (`--kind comment`): 0 failures, 1 WARN each (S6, long disclosure sentence): it is the required
  parenthesised form listing steps and models.
- Commit messages: 0 failures. #1030 fix commit WARN "prefix `backup:`": the PR's existing subject and title; the
  repository uses component prefixes (`storage:`, `ext/block:`). #1026 tests commit WARN S11: `--ignore-missing`
  read as a dash, a false positive.
- Shape (`--kind shape`): 0 failures. #1030 WARN old-tests: one line removed from test_613, which asserted the
  chown the fix removes.

## For the orchestrator

- All five items are non-security. They are revisions or withdrawals of our open PRs, prepared because this task
  asks for them (no pacing, user 16 Dec).
- Each item replaces the held item of the earlier lane (w2d-1026, w2d-1030, w2a-1007-withdraw,
  w2a-1010-withdraw, w2a-1011); never apply both.
- #1026's tag goes from `[bug:mid]` to `[bug:high]` to match `P: major` on QubesOS/qubes-issues#8481 (council round
  1 point; label as recorded by lane w2d on 14 Dec, the anonymous API was rate-limited today).
- Owed corrections after the pushes, not prepared here (each is its own text with its own review): our comment on
  QubesOS/qubes-issues#8481 (issuecomment-7659648635) lists rules #1026 no longer adds; our 11 Dec comment on
  QubesOS/qubes-issues#11365 says running-qube `netvm`/`ip` changes are checked (unman answered it), and #1011
  now checks starts only. #8867's correction already exists as TIGHTEN-POSTS-20261214-r19.
- The live bodies of #1007 and #1010 keep lab qube and build names in their folds (#1007: `e2e-px2-a`,
  `vm-e2e-px2-a-private`, `vm-e2e-px2-empty-private`, `px2base1007`, `px2pr1007`, `/var/tmp/e2e-px2/bk1007/`;
  #1010: `e2e-l1-mgmt`, `e2e-l1-child`, `e2e-l1-child2`, `30-e2e-l1.policy`, tags with the `e2e-l1` prefix, plus an
  out-of-date release4.3 paragraph). The plan rounds blocked an unreviewed rename, so these items don't touch
  the bodies; a reviewed body edit for a closed PR would be its own item.
- Kind `pr-withdraw` for #1007 and #1010 is the kind the earlier held items used; the brief's list doesn't name it.

## Which model did what (from this session and the records named)

| Step | Model |
|---|---|
| This lane: decisions, plans, FACTS, commit splits, two tests commit messages, the removed test_613 line, CI runs, bundles, push plans, trailers and disclosures, restorations after cuts, queue items, this summary | Claude Opus 5.5 (every assistant message of this session; no refusal, no fallback) |
| PR bodies and closing comments | Claude Opus 5.5 via prose_writer.py in a clean context (`WRITER-OUT ... model=claude-opus-5-5`) |
| Critique, shape, cut and reader rounds | GPT 6.3 Astra (`actual: gpt-6.3-astra` in each SUMMARY.md) |
| Reused code | #1026: Claude Fable 5.2 (lane RESUBMIT-CODE-core-admin-w2d); #1030: Claude Opus 5.5 (lane REPLY-8867, by RESUBMIT-ATTRIB) and Claude Fable 5.2 (w2d); #1011: Claude Fable 5.2 and Claude Opus 5.5 (lane RESUBMIT-CODE-core-admin-w2a). Transcripts of w2a and w2d are on aws2 under /srv/lanes/<lane>/; REPLY-8867 has no lane dir on aws2, so its five deleted lines and one test line rest on RESUBMIT-ATTRIB's session count (293 Opus 5.5 messages, no other model); this lane wrote the split commits itself |
| Earlier verification | as in each item's `models` field (RESUBMIT-ATTRIB and the w2a/w2d summaries) |

## Where things are

Lane dir on the lab host: `PR-<n>/` with PLAN.md, DECISION.md, FACTS.md, push.md, body.md or comment.md, title.txt
(where it changes), TREE.txt, commits.patch, final.diff, the bundle, queue-item.json; `ci/` with the per-commit
check logs; NOTES.md. Queue items: `JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-5-PR-<n>.json`.

## Hold answer, 16 Dec (PR-1011)

The pre-judge held `RESUBMIT-V3-core-admin-5-PR-1011` because the body had words joined after round 2's cut.
Body round 3 ran on that body (GPT 6.3 Astra, cut and reader, clean). `PR-1011/body.md` is now round 3's
`cut-body-r3.md` byte for byte, and `title.txt` is round 1's `cut-title.txt` byte for byte. The style check
gives 0 failures and 0 warnings. The `models` record now names body rounds 1, 2 and 3. Open point for the
orchestrator: the Testing fold has six sentences after round 3's cuts, one over the three-to-five guide.
Rejoining two of them would need a body round 4. The code, tree `1639582a` and bundle are unchanged.
Model: Claude Opus 5.5 for every step of this answer; GPT 6.3 Astra for round 3.
