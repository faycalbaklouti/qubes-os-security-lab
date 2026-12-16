# PREJUDGE-20261216-0606-2: six qubes-core-admin rework items judged

Judge session on aws2, Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`, provider anthropic; no refusal fallback answered). I wrote none of the patches or texts. Nothing was pushed, posted or mailed. Verdicts are in `JUDGE-QUEUE/verdicts/<id>.json`, written 2026-12-16T06:30:23Z through a temp file and a rename, after re-reading each item, body and bundle on the lab host.

| Item | PR | Decision | Reason | style-check (body / commit-msg / shape) |
|---|---|---|---|---|
| RESUBMIT-V3-core-admin-3-PR-1042 | [#1042](https://github.com/QubesOS/qubes-core-admin/pull/1042) `[sec:low]` | post | Tree 4477a14e (= PR head tree, shape clean), two commits fix then tests, body = clean cut text with the proof link, only codecov commented | 0 FAIL 0 WARN / 2 commits clean / exit 0, WARN size |
| RESUBMIT-V3-core-admin-3-PR-997 | [#997](https://github.com/QubesOS/qubes-core-admin/pull/997) `[feat:mid]` | post | 4-line Fable commit replaces the 7-line GPT head, shape clean on 0a3e698a, body = cut text minus a reader-quoted sentence; #703 open, head 47c7d183, still `qubes.ConnectUDP` | 0 FAIL, WARN T1 / clean / exit 0 |
| RESUBMIT-V3-core-admin-3-PR-999 | [#999](https://github.com/QubesOS/qubes-core-admin/pull/999) `[sec:mid]` | post | Tree 66e8a93b unchanged since the 15 Dec rewrite that answers marmarek's review, now three commits; our question of 15 Dec is still open and the push doesn't pre-empt it | 0 FAIL 0 WARN / 3 commits, WARN prefix / exit 0, WARN size, old-tests |
| RESUBMIT-V3-core-admin-PR-1000 | [#1000](https://github.com/QubesOS/qubes-core-admin/pull/1000) `[sec:mid]` | post | Tree f8a23152, +26 instead of +219, title carries PRIORITY-11318's `[sec:mid]` and says named disposables, prose round 2 clean | 0 FAIL, WARN W12, S6 / clean / exit 0 |
| RESUBMIT-V3-core-admin-PR-1015 | [#1015](https://github.com/QubesOS/qubes-core-admin/pull/1015) `[sec:mid]` | post | Tree e5f5982c, +32 instead of +88, firewall half only, body says the tag half stays open (Related to) | 0 FAIL, WARN S6 / clean / exit 0, WARN test-copy |
| RESUBMIT-V3-core-admin-PR-1029 | [#1029](https://github.com/QubesOS/qubes-core-admin/pull/1029) `[sec:mid]` | post | Tree 655b64f8, +109 -12 instead of +169 -12, user-reported #6829 with the maintainers' security label | 0 FAIL, WARN S6, W12 / clean / exit 0, WARN size, prod-copy |

The style-check outputs are in `style/` in this lane dir. My own per-commit test runs are in `my-unit-runs.txt`.

## What I checked, for every item

- Final read at about 06:23Z. GitHub's PR refs and the fork's branches (`git ls-remote`) show the heads the items replace. The public PR pages show no comment or review after the snapshot of 05:11Z: only our own tracker commits referencing the PRs, at 05:27 to 05:33Z. The anonymous API quota was used up (reset 06:58Z), so the pages and git refs stood in for the API read.
- Bundles: the sha256 matches; head and tree equal `head_commit` and `tree_hash`; the base is an ancestor. Author and committer are faycalbaklouti noreply, with no trailers. Tests are in their own commits.
- Council: each shape round is clean and ran on the exact tree that ships. The lane-3 plan rounds' blocking points all have answers in RESPONSES.md. The 14 Dec councils of #1000, #1015 and #1029 hold their PLAN.md. The prose rounds are clean. Each body equals the round's cut text once its proof link is read back as `PROOF_URL`. The only other changes are the protocol's own (council.py: "delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays"). Each deleted sentence appears in that round's reader answer 6.
- Body hashes: `proof_placeholders_replaced` no longer matches the bodies because `models_step.py` (06:03 to 06:04Z) moved the link's tracker commit to e6bda377. That commit is on tracker main and carries the "Models used for each step" table. Nothing else changed.
- Authorship comes from the transcripts (model of every assistant message). The code lanes, the V3 split lanes and the writer sessions answered on Claude only: Fable 5.2, Fable 5.1 and Opus 5.5. In RESUBMIT-CODE-core-admin-w2a, RESUBMIT-CODE-core-admin, RESUBMIT-CODE-core-admin-w2b and REV-999-DEDUP, Gemini 4 Neon wrote only notes, handoffs and check or build scripts. Its one git action on a submitted file was a `git checkout --` restore in a scratch worktree. No lanes4 lane wrote any shipped code or text.
- Independent test run (container `localhost/rcca-f41`, the lanes' image): the touched test modules on the base and on each commit, plus black and py_compile. Each commit passes on its own, and the new tests pass only once the fix is in. #1029's 4 failures (`TC_80_QubesInitialPools`) are main's own and appear in the lane's base list. For #997, qrexec's policy parser gives AllowResolution on the base and AccessDenied with the commit for a late wildcard allow.
- Numbers in the bodies appear on the linked proof pages or their logs. "within 0.1 s" comes from 0.02 s and 0.09 s on the #999 live page; "release4.3" is "the 4.3 branch, version 4.3.55" on the #1000 page.
- Duplicates: none in submissions.md or among open PRs. No item has a `reply_file`, so no `reply_sha256`.

## WARNs, one sentence each

- #997 body T1: the opener names the #703 condition first because the deny changes nothing without that service.
- #999 commit-msg prefix `firewall:`: the subject is the PR's existing title, which the maintainer has already reviewed, and it names the module it changes.
- #999 shape old-tests: two lines of `test_006_auto_expire_rules` change because that test never ran its timer, which the body says.
- #1000 body W12 and S6: both sit in cut text the round may only shorten; they name whose rules are cloned and state the limit.
- #1015 body S6: the opening sentence carries attacker, control and boundary as the security grounds require.
- #1015 shape test-copy: the new integration test repeats the set-up of its three siblings, as that file does.
- #1029 body S6 and W12: the opening states the grounds, and "the stubdomain's interface" is the cause in one clause.
- Shape size (#1042 46, #999 44, #1029 54 non-test lines): each tree passed a shape review that found nothing to remove. #1029's count includes 31 re-indented lines of the existing loop.
- #1029 prod-copy: the repeated block is the existing `fire_event` call, not a second implementation.

## Follow-ups for the orchestrator, not part of these items

- QubesOS/qubes-issues#11318 still carries `[sec:high]`. PRIORITY-11318 moves it to `[sec:mid]` together with #1000, so an issue edit is owed.
- The proof pages of #1000 and #1029 have no "proof readme" row in their models table. Their lane's SUMMARY.md says Claude Opus 5.5 wrote every README.
- #999 and #1042 both add tests after `test_180_shutdown`, and #1042 also conflicts with #1011. Whichever is merged second needs a rebase.

## Models used by this judge session

| Step | Model |
|---|---|
| reading records, transcripts and the live PR pages; all checks; test runs; verdicts; this summary | Claude Opus 5.5 (this session, every assistant message) |
| re-run council rounds | none run |
