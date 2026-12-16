# PREJUDGE-20261216-0757-2: summary

skills loaded: qubes-code-quality qubes-description-quality qubes-submission-council clear-human-communication 2026-12-16T08:02Z
guide read: qubes-core-admin 2026-12-16T08:03Z

Judge of six rework items, run on 16 Dec 2026. I wrote none of the patches or texts and edited none of them. Nothing was
pushed, posted or mailed, and no claim dir was created or removed. Verdicts are in `JUDGE-QUEUE/verdicts/<id>.json`
(copies in `verdict-copies/`). The style-check outputs are in `style/`.

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-core-admin-5-PR-1026 | post | Policy fix, then its test, on shape tree 5adf7411. Clean councils, body = last cut plus recorded repairs, [bug:high] = P: major on qubes-issues#8481 | body 0 FAIL 1 WARN; commits 0 FAIL (1 WARN); shape 0/0 |
| RESUBMIT-V3-core-admin-5-PR-1030 | post | Tree 131973b2 split into stale-assert removal, fix, tests. Each commit passes lint and the unit modules; body = last cut plus one restored fact | body 0/0; commits 0 FAIL (1 WARN); shape 0 FAIL 1 WARN |
| RESUBMIT-V3-core-admin-6-PR-1017 | hold | [sec:low] conflicts with our issue qubes-issues#11374, edited to [bug:low] at 07:24Z on SEC-KIND-XFAM "stays bug" (bypass "never run"), while this PR cites the 14 Dec deny-rule run. The body also cites c62902d2, release4.3 and vm_shutdown, which aren't on the proof page | body 0/0; commits 0/0; shape 0/0 |
| RESUBMIT-V3-core-admin-6-PR-1018 | post | pr-keep, docs-only commit ac008e38 unchanged; body = cut text with the proof URL filled in | body 0/0; commit 0 FAIL (1 WARN); shape 0 FAIL 1 WARN |
| RESUBMIT-V3-core-admin-6-PR-1021 | post | Fable's 3-line xen.xml fix, then tests, on shape-r3 tree 71e4a59a; [bug:low] = SEC-KIND-XFAM keep bug | body 0 FAIL 2 WARN; commits 0 FAIL (1 WARN); shape 0 FAIL 1 WARN |
| RESUBMIT-V3-core-admin-6-PR-1023 | post | Fable's rewrite split into the fix (+7) and tests on tree 0fb89e09; DoS only, so [bug:low] | body 0/0; commits 0/0; shape 0 FAIL 1 WARN |

## One sentence per WARN

- 1026 body W11: the sentence names `--ignore-missing`, `--skip-broken`, `default_template` and `default_dispvm`, which users type and see in the error.
- 1026 tests commit S11: "--" is the option name `--ignore-missing`, not a dash (false positive).
- 1030 fix commit prefix `backup:`: it is the PR's existing subject, and the repository uses component prefixes.
- 1030 shape old-tests: the one removed line asserted the chown that the fix deletes, and it sits in its own commit that passes on main.
- 1018 commit prefix `qubesvm:`: it is the unchanged subject of the kept commit.
- 1018 shape same-stmt: the three repeated lines are the reST table borders that the commit restores.
- 1021 body lead: the first sentence names the user command `qvm-block assign --required`, which W1 allows.
- 1021 body T1 "At startup,": a two-word time frame before the point, kept from the cutter's wording, and the point follows at once.
- 1021 fix commit S11: "--" is part of `blockdev --setro` (false positive).
- 1021 shape test-copy: test_617 builds three devices in the one TestQubesDB fixture, accepted in shape round 3.
- 1023 shape test-copy: the QubesDB setup follows the neighbouring test_002/test_003, accepted in shape round 2.

## What I checked, per item

Council records (every round's SUMMARY.md and RESPONSES.md; I diffed each final body word by word against the last cut text),
bundles (sha256, head, tree, base, files per commit, authors, trailers) in a local clone, per-commit CI logs (trees matched
to the bundle commits; failure lists identical to the base), the proof pages at tracker f9fb0954 (every number and claim of
each body found there or in its raw logs), the per-step model tables against the transcripts, and SEC-KIND-XFAM, the
SEC-KIND-SWEEP results and the PRIORITY verdicts (none covers these items). I checked duplicates in the snapshot index and with search.

Transcripts (all on aws2; lanes4 doesn't resolve, and none of these lanes ran there):

| Transcript | Models of assistant messages | Non-Claude spans |
|---|---|---|
| RESUBMIT-V3-core-admin-5 | claude-opus-5-5 x100 | none |
| RESUBMIT-V3-core-admin-6 | claude-opus-5-5 x132 | none |
| RESUBMIT-CODE-core-admin-w2d attempts 1-6 + root | Fable 5.2, Fable 5.1, Opus 5.5, plus Gemini 4 Neon x26 in attempt-1 | The Gemini span made CI runs, an RPM build and lab calls, with no source edits; its files were quarantined and redone by Fable (w2d SUMMARY.md) |
| RESUBMIT-CODE-core-admin-w2c attempts 1-8 + root | Fable 5.2, Fable 5.1, Opus 5.5, plus Gemini 4 Neon x1 in attempt-1 | one log-reading eval call |
| prose-writer runs (6) | claude-opus-5-5 (MODEL.txt, per item records) | none |

## For the orchestrator

- 1017: decide the kind once for QubesOS/qubes-core-admin#1017 and QubesOS/qubes-issues#11374 together. The 14 Dec run in
  proof `QubesOS__qubes-core-admin__1017-r2/raw/01-base.log` shows the deny-then-bypass that SEC-KIND-XFAM said was never run,
  but the issue body posted at 07:24Z today says the bypass claim was dropped as unrun. After a cross-family re-judge, the issue
  (new issue-edit item) and this PR (RESUBMIT-V3-core-admin-6) carry the same tag and grounds.
- 1026: the owed in-place correction of our comment on qubes-issues#8481 (issuecomment-7659648635) is still owed after the push.
- The core GitHub API was rate-limited at my final read (08:15Z). PR heads came from `git ls-remote` (all equal pr_head_seen),
  and updated_at and comment counts from one search call (unchanged since the 07:20Z snapshot, only codecov comments).
  #8481's labels (P: major) came from its HTML page.

## Which model did what

| Step | Model |
|---|---|
| All judging, checks, verdicts and this summary | Claude Opus 5.5 (claude-opus-5-5, every assistant message of this session; no refusal, no fallback) |
| council.py | not run (every record was complete) |
