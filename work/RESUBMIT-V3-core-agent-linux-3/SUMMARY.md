# RESUBMIT-V3-core-agent-linux-3: summary (16 Dec 2026)

Brief: bring QubesOS/qubes-core-agent-linux#709 and #714 to the standards of 15 Dec. Both PRs have a decision, a clean
shape round on the tree that would ship, a body from prose_writer.py with a clean cut-only round, and a queue item.
Nothing was pushed, posted or mailed. Neither PR has a human comment or review (snapshot 04:07 UTC 16 Dec), so neither
needs a reply. No duplicates: both items rework our own open PRs.

| PR | Keep or rewrite | Commits | Diff vs main, before -> after | Tests | Proof | Queue item |
|---|---|---|---|---|---|---|
| [#709](https://github.com/QubesOS/qubes-core-agent-linux/pull/709) mount-dirs reload `[perf:low]` | rewrite (same behaviour; test smaller, split out) | 43222acd fix, 975371f6 test + spec line; tree 2ef9fb6a | 3 files +87 -1 -> 3 files +66 -1 | `./run-tests` 35/35/37 OK and shellcheck clean on main and each commit; three arms of the new test | `proof-for-publish/QubesOS__qubes-core-agent-linux__709-mount-dirs-v3/` (to publish); live run of 12 Dec holds (same mount-dirs.sh blob) | `JUDGE-QUEUE/items/RESUBMIT-V3-core-agent-linux-3-PR-709.json`, pr-revision |
| [#714](https://github.com/QubesOS/qubes-core-agent-linux/pull/714) IPv6 `meta l4proto` `[sec:low]` | keep the change (lines written again, same tree), new message | e63e968e; tree ed6659f6 (= posted head) | 2 files +5 -5 -> same | `./run-tests` 35 OK and shellcheck clean on main and the commit; three arms of `test_firewall` (22) | `proof-for-publish/QubesOS__qubes-core-agent-linux__714-ipv6-l4proto-v3/` (to publish); live run of 12 Dec holds (same tree) | `JUDGE-QUEUE/items/RESUBMIT-V3-core-agent-linux-3-PR-714.json`, pr-revision, title -> `[sec:low]` |

Lane dir: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-agent-linux-3/ (PR-709/, PR-714/ with PLAN,
DECISION, FACTS, body, push.md, bundle; ci-logs/; proof-for-publish/).

## Councils (one critic per round, GPT 6.3 Astra, another family than the author)

| Item | Round 1 plan | Round 2 shape (tree) | Round 3 prose (cut-only + reader) |
|---|---|---|---|
| PR-709 | blocking (4); answered, 3 accepted in text and structure, re-run of live boots rejected with evidence | clean, ship (2ef9fb6a) | clean; cut text taken, one clause restored ("and this removes it", the only statement of the change) |
| PR-714 | blocking (4); answered, one-commit exception shown with arms, CAP_NET_RAW claim narrowed | clean, ship (ed6659f6) | clean; cut text and title taken as they are (one trailing space removed) |

Records: /srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-core-agent-linux-3-PR-{709,714}/round-{1,2,3}/
each with SUMMARY.md and RESPONSES.md; round-2/TREE holds the shape-reviewed tree.

## For the judge

- #709: plan round 1 recommended withdrawing it (no user report; the gain is one fewer manager reload per boot, and
  boot time was not measured). I prepared it as the brief asked; keeping it open is the orchestrator's decision.
- #714: one commit on purpose. The change only updates the expected output of the existing `test_003_prepare_rules6`,
  and either hunk alone fails it (ci-logs/arms-714.txt), so a separate test commit would leave a red commit. This
  item supersedes `SEC-KIND-XFAM-QubesOS-qubes-core-agent-linux-714` (retitle and grounds paragraph) and the held
  `RESUBMIT-CODE-core-agent-linux-w2b-714`; apply only this one.
- Both bodies carry PROOF_URL; publish the proof folder first. Both READMEs pass `style-check --kind issue` with
  0 failures and 0 warnings, and no file name in them is ignored by the tracker's .gitignore.
- Correction to PR-714/PLAN.md: it says the w2b lane's transcript showed only Opus 5.5. That came from counting the
  lane's top-level file, which holds no transcript. attempt-2/out.jsonl has 1464 Fable 5.2 and 850 Opus 5.5
  messages. The code was written again here anyway (DECISION.md).

## style-check warnings, one sentence each

- Commit messages, prefix `mount-dirs:` and `firewall:` not in the checker's list: each file's own history uses it (a89634aa; earlier commits on firewall.py).
- #714 shape, old-tests (4 lines): they are the expected output that the fix changes.
- #709 body, lead names code / framing opener: the first sentence says when the reload runs and where; the cut round kept it, and the repo's merged example #649 leads the same way.
- #714 body line 1, long sentence and identifier density: it is the "shown" security ground and quotes the exact rules tested.
- Both bodies, long disclosure sentence: the required one-sentence form.

## Which model did what (this lane's transcript: Claude Opus 5.5 throughout; no refusal fallback seen)

| Step | #709 | #714 |
|---|---|---|
| finding | unknown (RESUBMIT-ATTRIB) | unknown (H12-03, 1 Dec) |
| verification | Claude Opus 5.5 (live, L4-e2e-net, 12 Dec); Claude Opus 5.5 (CI and arms, this lane) | Kimi K3 (1 Dec verdict); unknown (live runs 12 Dec); Claude Opus 5.5 (CI and arms, this lane) |
| code | Claude Opus 5.5 (this lane, all lines written again) | Claude Opus 5.5 (this lane; same tree as posted and as w2b's Fable 5.2/Opus 5.5 rewrite) |
| review | Claude Opus 5.5 (judge JQ22-L4); GPT 6.3 Astra (this council) | Claude Opus 5.5 (judge JQ5-B2B); GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (RCALW2B-714); GPT 6.3 Astra (this council) |
| text | Claude Fable 5.1 (prose_writer.py), cut by GPT 6.3 Astra; restoration and disclosure by Claude Opus 5.5 | Claude Fable 5.1 (prose_writer.py), cut by GPT 6.3 Astra; disclosure by Claude Opus 5.5 |
| kind judgement | unknown (set at creation; kept) | SEC-KIND-XFAM cross-family review, confirmed `[sec:low]` |
| plans, decisions, facts, proof READMEs, items | Claude Opus 5.5 | Claude Opus 5.5 |

## Limits and cleanup

- No live run was repeated: both shipped files are unchanged from the trees tested on 12 Dec (#709: same mount-dirs.sh
  blob; #714: same tree). Not tested on either: Debian templates. #709: a unit linked into /rw, boot time. #714:
  ICMPv6 rules live, other extension headers.
- No VM, qube or lab was started; no capacity was used on aws3, aws4, e2e1 or the bare-metal hosts. CI ran in the
  existing container image localhost/rccal-ci-f44b on aws2; its worktrees were removed. Scratch clone remains under
  /srv/lanes/RESUBMIT-V3-core-agent-linux-3/tmp on aws2.
- Tracker note (not queued): an integration test in qubes-core-admin `qubes/tests/integ/network_ipv6.py` for
  `proto=` rules with an extension header would cover #714 at the cross-qube level (plan round 1 suggestion).
