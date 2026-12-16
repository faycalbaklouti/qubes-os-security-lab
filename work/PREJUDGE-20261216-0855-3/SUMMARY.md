# PREJUDGE-20261216-0855-3

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council (clear-human-communication rules from AGENTS.md) 2026-12-16T08:59Z
guide read: the repository guides weren't needed, because I edited no code. Judging used C8 and D6.

Six rework items judged. Each has a verdict in JUDGE-QUEUE/verdicts/<id>.json, and all six are `post`. I left nothing under claimed/, held/ or done/.

| Item | Decision | Title | Tree | Reason | style-check (saved in style-check/<id>.txt) |
|---|---|---|---|---|---|
| RESUBMIT-V3-core-admin-client-2-PR-544 | post | qvm-start-daemon: skip GUI checks in audio-only qubes [bug:low] | `9b6534d2` | Code, tree, council, authorship and text all check out; the only maintainer comment was a pipeline retry. | pr-body: 0 FAIL, EXIT 0; WARN S6 on the disclosure sentence, which must stay one sentence. commit-msg x3: clean. shape: 0 FAIL, tree 9b6534d2, no WARN. |
| RESUBMIT-V3-core-admin-client-2-PR-545 | post | backup/restore: exit with an error when extraction fails [bug:low] | `00e97786` | Narrowed fix for qubes-issues#11402 with a clean shape review on the exact tree, the [bug:low] tag from that issue's priority verdict, and a text that matches the proof page. After the push, the orchestrator should correct the lines in qubes-issues#11383 and #11401 that still name #545 as their fix. | pr-body: 0 FAIL, EXIT 0; WARN S6 on the disclosure sentence (must stay one sentence). commit-msg: WARN prefix 'backup/restore:' (19 earlier commits in this repository use it); test commit clean. shape: 0 FAIL, tree 00e97786; WARN old-tests: the one removed line is the import line extended to import ExtractWorker3 and QUEUE_FINISHED. |
| RESUBMIT-V3-core-admin-client-2-PR-547 | post | vm: fix klass of dom0 without a cached class [bug:low] | `3df6793c` | Fix kept byte-identical, commits split fix then test, councils clean on this tree and text, no maintainer activity. | pr-body: 0 FAIL, EXIT 0; WARN lead (first sentence names `qvm-remove`, the command the user runs and reported), WARN S6 on the disclosure sentence. commit-msg: WARN prefix 'vm:' (15 earlier commits use it); test commit clean. shape: 0 FAIL, tree 3df6793c, no WARN. |
| RESUBMIT-V3-core-admin-client-2-PR-548 | post | qvm-device: list only the selected qubes' assignments [bug:low] | `dfe11166` | The round-4 rewrite granted by the orchestrator has a 'ship' shape review on this exact tree and a clean prose round on this exact text, and was re-run live. | pr-body: 0 FAIL, EXIT 0; WARN lead (first sentence names the command the user reported in #9890), WARN W12 possessive (one possessive, 'every qube's assignments', reads naturally). commit-msg: WARN prefix 'qvm-device:' (6 earlier commits use it); test commit clean. shape: 0 FAIL, tree dfe11166; WARN test-copy: test_007 makes five calls to the class's own expected_device_call fixture with different data, as test_001/test_002 do. |
| RESUBMIT-V3-core-agent-linux-2-PR-705 | post | network: drop unsolicited forwarding from uplinks by default [bug:mid] | `9ffd21e4` | The Gemini-written posted commit is replaced by Opus 5.5 code with a 'ship' shape review on this tree. The body states the published-port cost and the bridge limit, which answers HW42's design notes on the issue. | pr-body: 0 FAIL, EXIT 0; WARN S11 (two parentheticals give the group numbers, which a maintainer compares with the rules), WARN S6 on the disclosure sentence. commit-msg: clean. shape: 0 FAIL, tree 9ffd21e4; WARN size 38 non-test lines: reason recorded in shape round 3 RESPONSES (same 5 lines in each of two family files plus the D-Bus lookup; posted head had 79). |
| RESUBMIT-V3-core-agent-linux-2-PR-707 | post | Start the printer applet only if the cups service is enabled [perf:low] | `39816272` | The drop-in is byte-identical to the live-tested one, the test is in its own commit, and the councils are clean on this tree and text. | pr-body: 0 FAIL, EXIT 0; WARN T1 ('In Debian qubes,' names who is affected), WARN S6 on the disclosure sentence. commit-msg: fix commit clean; WARN prefix 'tests:' on the test commit (8 earlier test-only commits in this repository use it). shape: 0 FAIL, tree 39816272, no WARN. |

## What I checked, per item

- Live state: an anonymous API read from the lab host at 2026-12-16T09:10:52Z (this host's quota was used up). PR heads matched each item's `pr_head_seen`. The only human comment on any of the six PRs is marmarek's "PipelineRetry" on #544 (2026-12-15T03:05:04Z). qubes-issues#11320 (HW42, 3 Dec) was read for #705.
- Bundles: `git bundle verify` passed, head tree = `tree_hash`, and the base is current main (core-admin-client e0746d6, core-agent-linux 573c5c05). Author is faycalbaklouti noreply on every commit, with no Co-authored-by trailer. Tests are in their own commits.
- Councils: every round has SUMMARY.md and RESPONSES.md. The last code round is a shape `ship` on the exact tree. Each body equals its last cut text apart from whitespace, the PROOF_URL replacement and (#707) one number restored to the final log. #548's round 4 is covered by ORCHESTRATOR-DECISIONS.md GRANT-ROUND-4.
- Transcripts: every assistant message in /srv/lanes/RESUBMIT-V3-core-admin-client-2/{attempt-1,attempt-2,}/out.jsonl and /srv/lanes/RESUBMIT-V3-core-agent-linux-2/out.jsonl is anthropic/claude-opus-5-5. The prose_writer logs show claude-fable-5-1 and claude-opus-5-5. No transcript was needed from lanes4. Gemini 4 Neon only critiqued #548 patch round 3. #705's Gemini-written posted commit is replaced by Opus 5.5 code.
- Proof pages: they are at tracker 135db2a4 (#544, #545, #547) and 238befc8 (#548, #705, #707), and each carries the per-step model table matching attribution.json. Checked claims: #548's "nine other listings" (logs/live-arms.log) and #707's "Ran 36 tests in 0.457s" (logs/ci/series-880380d0.txt).
- Tags: #545's [bug:low] follows PRIORITY-qubes-issues-11402/VERDICT.md. The PRIORITY-11401 note to keep [bug:mid] concerned the old five-change scope that also fixed #11383, and this revision dropped that scope.
- Code read in full where the diff's safety depends on it. #544: dom0 has both services, so the stubdomain GUI in dom0 is unchanged. #545: every cleanup_tar2 caller joins the import process, and terminate=True runs only on failure paths. #705: the hook's `&&` inside `if` is safe under sh. #707: the drop-in is packaged by the existing globs.

## Follow-up for the orchestrator (not blocking)

- After #545 is pushed, correct the lines in qubes-issues#11383 and #11401 that still name #545 as their fix (from the item notes).
- #548 body line 3 ends with two trailing spaces before a blank line. It renders nothing, and it is the council's cut text byte for byte.

## Models

| Step | Model |
|---|---|
| All judging, checks, verdicts and this summary | Claude Opus 5.5 (anthropic/claude-opus-5-5), this session; no refusal fallback answered |
