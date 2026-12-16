# PREJUDGE-20261216-0855-2: summary

Judge: Claude Opus 5.5 (anthropic/claude-opus-5-5); no fallback model answered any turn. I wrote none of these patches or texts. Skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication (2026-12-16, start of the session; no compaction).

Verdicts are in `JUDGE-QUEUE/verdicts/<id>.json`, and the full style-check output per item is in `style-check/<n>.txt` in this lane dir. Comments, reviews and inline comments were read through the GitHub API at about 09:05Z, and every PR head was re-checked with `git ls-remote` at 09:15Z.

| Item | Decision | Reason | style-check (body / commit messages / shape) |
|---|---|---|---|
| RESUBMIT-V3-core-admin-4-PR-1016 | post | Tree 8e99ab47 is the round-2 shape-reviewed tree. Fix and tests are in separate commits. The body is the clean cut text (one collapsed double space, proof permalink). Every fold line is on the proof page. | 0 FAIL, 2 WARN / 0 FAIL, 0 WARN / 0 FAIL, 0 WARN |
| RESUBMIT-V3-core-admin-4-PR-1019 | post | Tree 47280d1d is the round-2 shape-reviewed tree. The cut text has one required fact restored. Claims are on both linked pages. ben-grande's only comment is a CI retrigger. | 0 FAIL, 2 WARN / 0 FAIL, 2 WARN / 0 FAIL, 0 WARN |
| RESUBMIT-V3-core-admin-4-PR-1022 | post | Same tree as the PR head (6b71803c), split into fix and tests, Co-authored-by trailer gone. The body is the clean cut text. | 0 FAIL, 3 WARN / 0 FAIL, 1 WARN / 0 FAIL, 0 WARN |
| RESUBMIT-V3-core-admin-4-PR-1024 | post | Shape round 3 judged this exact five-commit series (tree 250e367e). Tests are apart from both fixes. Every fold line is verbatim on the linked pages. | 0 FAIL, 0 WARN / 0 FAIL, 2 WARN / 0 FAIL, 1 WARN |
| RESUBMIT-V3-core-admin-4-PR-1025 | post | Tree 5faa4510 (round-2 shape ship) drops the unrequested second commit. Fix and tests are separate. The body is the clean cut text. | 0 FAIL, 2 WARN / 0 FAIL, 1 WARN / 0 FAIL, 0 WARN |
| RESUBMIT-V3-core-admin-client-2-PR-543 | **hold** | The body links proof page 135db2a4, which still has the stray line `/bin/sh: 1: %h: not found` and no commit hashes. The fixed README (08:07Z, in the lane's proof-for-publish folder) was never published. Fix: the publisher republishes `RESUBMIT-V3-core-admin-client-2/proof-for-publish/QubesOS__qubes-core-admin-client__543-rework/`, `models_step.py` repoints the body's proof link, then a fresh pre-judge. Code, title, grounds and council all passed. | 0 FAIL, 1 WARN / 0 FAIL, 1 WARN / 0 FAIL, 0 WARN |

## One sentence per WARN

- 1016 body: T6 "The fix commit" names the commit only to state the release4.3 cherry-pick. S6 is the required disclosure sentence.
- 1019 body: the lead names `qvm-firewall <qube> del`, a command the user types (W1 allows it). T1 "On main," puts first the scope a maintainer needs, since release4.3 is not affected.
- 1019 fix commit: `Fixes: 0843cf91` is a commit reference beside the real `Fixes QubesOS/qubes-issues#11400` line. S11 flags the `--delete` option, not a dash.
- 1022 body: the lead names `qvm-start-daemon` and `qubes.FeaturesRequest`, the daemon and call a maintainer recognises. T6 "The fix commit" is the release4.3 fact. S6 is the disclosure sentence.
- 1022 fix commit: the `api/admin:` prefix is used in the repository (e.g. "api/admin: add admin.backup.Dom0HomeSize").
- 1024 fix commits: the `backup:` prefix is used in the repository (e.g. "backup: skip RemoteVM"). Shape old-tests: `run_backup()` gains the 10 s limit and the class docstring now covers qube targets.
- 1025 body: the lead names the `created-by-*` tag, which is what the user sees. T6 "The commit doesn't cherry-pick" is the release4.3 fact.
- 1025 fix commit: S11 flags the `--paranoid-mode` option.
- 543 body: S6 is the disclosure sentence. 543 fix commit: `backup:` is used in this file's own history ("backup: revoke backup storage access after paranoid restore").

## What was checked (all items)

- Bundles: the sha256 matches the item (543: matches push.md). Head and `HEAD^{tree}` equal `head_commit` and `tree_hash`. The base is on main and the branch merges into current main without a conflict. Author and committer are faycalbaklouti noreply, with no trailers. Tests are never in a fix commit.
- Council: plan rounds blocking, then answered in RESPONSES.md. The last shape round says ship on the same tree and head. The prose round is clean, and body.md differs from the cut text only by recorded changes (whitespace, the 1019 restored fact, the 543 restored "shown" ground, proof permalinks). No ORCHESTRATOR-DECISIONS line names these items.
- Authorship from the aws2 transcripts (RESUBMIT-CODE-core-admin-w2b/w2c/w2d, all attempts; RESUBMIT-V3-core-admin-4; RESUBMIT-V3-core-admin-client-2, all attempts). Each distinctive submitted line was first written by claude-fable-5-2 or claude-opus-5-5. The Gemini 4 Neon spans in w2b, w2c and w2d attempt 1 wrote only notes, handoffs and scratch runners for other PRs. Kept code from 12 Dec is Claude Opus 5.5 per attribution.json. The prose writer's MODEL.txt says claude-opus-5-5, and GPT 6.3 Astra made the cut-only edits. The 1025 title cut and reader fell back to Gemini 4 Neon with 0 cuts, so no Gemini words were submitted. Its reader point about stale `created-by-*` tags doesn't apply: no shipped policy matches those tags, and restored qubes carry the tag on main already.
- Tags: the 1016/1019/1022/1024/1025 `[bug:mid]` tags match SEC-KIND-SWEEP ("stays") and SEC-KIND-XFAM (1022: DoS only). The 543 `[sec:low]` matches SEC-KIND-XFAM "confirmed [sec:low]", QubesOS/qubes-issues#11358 and QubesOS/qubes-core-admin#1032. No PRIORITY-* verdict covers these items.
- Duplicates: open-PR searches find only the PRs themselves. docs/submissions.md lists each once.
- `last_other_activity_seen` is empty where no person has commented. The executor ignores bots, and only ben-grande's 1019 comment (2026-12-12T17:04:38Z) counts.

## Follow-up outside these items

- 1025: our comments on QubesOS/qubes-issues#8618, #9963 and #9256 still describe the dropped second commit, and need an edit in place (the lane recorded this too).

## Model record for this lane

| Step | Model |
|---|---|
| reading, checks, style-check runs, transcript analysis, verdicts, this summary | Claude Opus 5.5 (this session; no fallback) |
| council.py | not run (no round was missing) |
