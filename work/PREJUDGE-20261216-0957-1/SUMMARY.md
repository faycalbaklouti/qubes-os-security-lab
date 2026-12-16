# PREJUDGE-20261216-0957-1: summary

Judge: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, direct). Every assistant message in this session ran on it (38+ at the transcript check), and no fallback model answered. I wrote none of the judged patches or texts and changed none of them. Skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council 2026-12-16T09:59Z; clear-human-communication rules from AGENTS.md. There was no context compaction.

The verdicts are in `JUDGE-QUEUE/verdicts/<id>.json`, written at 2026-12-16T10:17:23Z through a temp file and rename. Copies are in `verdict-copies/`, and the full style-check output per item is in `stylecheck/<id>.txt`. The final live read through the anonymous API from the lab host ran at 10:12Z. All six PRs were open, each head equalled the item's `pr_head_seen`, and no person other than us had posted since the 09:29Z snapshot. Just before writing the verdicts, I re-hashed every item, body, title and bundle file on the lab host, and each was byte-identical to what I judged.

| Item | Decision | Reason | style-check (body / commit messages / shape) |
|---|---|---|---|
| RESUBMIT-V3-Kicksecure-systemcheck-PR-8 (Kicksecure/systemcheck#8) | post | Tree bac8eb6d is the shape-reviewed tree. The 09:17Z orchestrator decision settles the checkbox point, and the body is the round-4 cut text. Nobody has commented on #8. | 0 FAIL, 2 WARN / 0 FAIL, 0 WARN / 0 FAIL, 0 WARN |
| RESUBMIT-V3-ben-grande-qusal-PR-148 (ben-grande/qusal#148) | **hold** | The disclosure sentence doesn't say what was checked by hand. This is the same gap fixed on #89 at the orchestrator's request. Lane RESUBMIT-V3-ben-grande-qusal adds the true by-hand clause, records it in body round 2 RESPONSES.md and requeues. Everything else passed. | 0 FAIL, 6 WARN / 0 FAIL, 0 WARN x3 / 0 FAIL, 1 WARN |
| RESUBMIT-V3-core-admin-3-PR-1014 (QubesOS/qubes-core-admin#1014) | post | The #11371 edit to [sec:low] went live at 09:40Z, so the ordering hold is gone. Tree 6481b6cf is split into a fix commit and a tests commit, and the body and title are the clean cut text. | 0 FAIL, 1 WARN / 0 FAIL, 0 WARN x2 / 0 FAIL, 0 WARN |
| RESUBMIT-V3-core-admin-client-2-PR-543 (QubesOS/qubes-core-admin-client#543) | post | The proof page at 55e5176f is republished, with the commit hashes and without the stray `%h` line. Tree 36c8d59d puts the fix and the tests in separate commits. The body is the cut text with the "shown" ground restored. | 0 FAIL, 1 WARN / 0 FAIL, 1 WARN + 0/0 / 0 FAIL, 0 WARN |
| RESUBMIT-V3-core-qubesdb-2-PR-89 (QubesOS/qubes-core-qubesdb#89) | post | The disclosure now says nothing was checked by hand, and the orchestrator decided at 09:30Z to keep the narrowed PR. Tree 45e5eb1e is a one-line move with a bare-metal before and after run. | 0 FAIL, 0 WARN / 0 FAIL, 0 WARN / 0 FAIL, 0 WARN |
| RESUBMIT-V3-v4l2loopback-v4l2loopback-PR-685 (v4l2loopback/v4l2loopback#685) | post | The proof README was rewritten by Claude Opus 5.5 and is now linked at 83fd2d5a. The tree is the PR's own (5337f421) with a shorter commit subject. The body is the cut text with one recorded fact restored. | 0 FAIL, 0 WARN / 0 FAIL, 0 WARN / 0 FAIL, 0 WARN |

## One sentence per WARN

- #8 body, lead: the first sentence names `NOPASSWD` because that rule type is exactly what the PR removes. #8 body, S6: the disclosure has to be one sentence.
- #148 body, headings (2): they come from the repository's `.github/pull_request_template.md`, as in ben-grande's own PRs. #148 body, W11 (4): the sentences name the config keys, events, chains and files a reviewer looks up in the diff. #148 body, S6: the disclosure has to be one sentence. #148 shape size: 35 non-test lines are spread over three separate fixes, one per commit, and the Endpoint parser accounts for most of them.
- #1014 body, lead: the first sentence names the `guivm-<name>` tag, the thing the policy matches, so the security grounds need it.
- #543 body, S6: the disclosure has to be one sentence. #543 fix commit, prefix: `backup:` appears in this file's own history ("backup: revoke backup storage access after paranoid restore").

## What was checked on every item

- **Bundles:** each head and `HEAD^{tree}` equal `head_commit` and `tree_hash`. Each base is the current upstream default branch or an ancestor of it. `git merge-tree` merges every bundle cleanly onto current upstream (qubes-core-admin main moved to fb2b66d8, and #1014 still merges). Author and committer are faycalbaklouti noreply, with no Co-authored-by or Signed-off-by. Tests never sit in a fix commit.
- **Councils:** I read every round's SUMMARY.md and RESPONSES.md. The last shape round says ship on the exact tree. Blocking plan or patch points were answered, or settled by a named line in ORCHESTRATOR-DECISIONS.md (#8 09:17Z, #148 04:53Z, 06:49Z and 09:17Z, #1014 08:28Z, #89 09:30Z). Each body was diffed against its last cut text, and every difference is recorded in that round's RESPONSES.md.
- **Authorship:** I counted the model of every assistant message in all lane transcripts on aws2, all attempts. Every RESUBMIT-V3 lane is claude-opus-5-5 only. For #1014, the reused w2b code is Fable 5.2's commit. The Gemini 4 Neon span in w2b attempt-1 wrote only handoffs and notes and ran one throwaway cherry-pick test. For #8, Opus redid the deletions with the edit tool in this lane. No item depends on a lanes4-only transcript.
- **Tags:** #1014 matches PRIORITY-qubes-issues-11371 `tag: [sec:low]` and the live #11371 title. #543 matches SEC-KIND-XFAM "confirmed [sec:low]" and the live #11358 and #1032 titles. #8 and #148 match their issues #7 [bug:low] and #147 [bug:mid]. No verdict covers #89 or #685.
- **Proof pages:** every linked permalink resolves (HTTP 200). Every number and fold line in each body appears on its page or that page's raw logs. Each page's "Models used for each step" table matches attribution.json and the transcripts.
- **Duplicates:** docs/submissions.md lists each PR once. An open-PR search in each repository found only our PR, except v4l2loopback#656 (fourdollars), whose diff doesn't touch `bytesused`.

## Notes for the orchestrator

- #148: besides the disclosure fix, the body keeps a "Changes since your review on 11 Dec" list. That list is PR history inside a body (AGENTS.md rule 4, D2.9). Your 06:49Z decision asks the PR text to say that the earlier version accepted multi-line answers, so I didn't block on it. If you'd rather have that in a short reply, the lane can move it in the same pass.
- #8: the item's planned `push.md` still names an older proof commit (0937986) in its prose. The body links the right one (83fd2d5a), and push.md isn't posted.
- No item had a `reply_file`, so no verdict carries `reply_sha256`. council.py was not run (no round was missing). Nothing was created or removed under claimed/, held/ or done/.

## Models for this lane's steps

| Step | Model |
|---|---|
| reading, all checks, transcript audits, style-check runs, verdicts, this summary | Claude Opus 5.5 (anthropic/claude-opus-5-5, this session, no fallback) |
| council.py | not run |
