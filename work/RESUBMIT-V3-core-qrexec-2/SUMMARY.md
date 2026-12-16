# RESUBMIT-V3-core-qrexec-2: summary (16 Dec 2026)

Lane: rework of our open PRs QubesOS/qubes-core-qrexec#263, #259, #262, #257 and #261 to the standards of 15 Dec. Every step of this lane ran on Claude Opus 5.5 (the writer gate's fallback while Fable access is constrained): all 1037 assistant messages in /srv/lanes/RESUBMIT-V3-core-qrexec-2/out.jsonl on aws2 are `claude-opus-5-5`, and no refusal fallback answered. Skills loaded at the start and again after the context compaction (NOTES.md, last line 05:34 UTC). Nothing was pushed, posted or mailed.

Result: four revisions queued, one held with a recorded reason.

| PR | Keep or rewrite | Commits (final tree) | Diff against the base, posted head -> revision | Tests | Proof | Queue item |
|---|---|---|---|---|---|---|
| #263 `[sec:mid]` | keep the code, split the commit | `341a686e` fix, `0452fee4` tests (`ce404c67`, unchanged) | +44 -1 -> +44 -1 | main 404, fix only 404, both 406, lint clean; new tests fail on main plus tests; the 14 Dec bare-metal record covers the unchanged tree | proof-for-publish/QubesOS__qubes-core-qrexec__263-v3 | items/RESUBMIT-V3-core-qrexec-2-PR-263.json, pr-revision |
| #259 `[perf:mid]` | rewrite, same design, smaller | `ae77282` fix, `b760cb4` tests (`d1bfa463`) | +173 -11 -> +133 -5 (64 -> 30 non-test lines) | main 404, fix only 404, both 407, ASan 407, vim, lint; arms and two guard trees; bare metal 16 Dec: idle wakeups per minute 60/59/60 official, 0/0/0 with the change, 60/59/60 after the revert; calls, masks, restarts, shutdown alike | proof-for-publish/QubesOS__qubes-core-qrexec__259-v3 | items/RESUBMIT-V3-core-qrexec-2-PR-259.json, pr-revision |
| #262 `[bug:mid]` | rewrite, smaller | `302d478` fix, `a341824` tests (`bd0f8992`) | +292 -38 -> +75 -8 | main 404, fix only 404, both 407, vim, lint; valid passes and both invalid names fail on main plus tests; bare metal 16 Dec: official and main scripts write the bad line and the parser rejects the file, the fix refuses and writes nothing; the patched dom0 package registers normally | proof-for-publish/QubesOS__qubes-core-qrexec__262-v3 | items/RESUBMIT-V3-core-qrexec-2-PR-262.json, pr-revision, new title |
| #257 `[bug:low]` | keep the code, split the commit, drop the trailer, narrow the help text | `95c377d7` fix, `23c6ff5a` tests (`babe5c6d`) on `662cbf08` | +67 -3 -> +66 -3 | base 404, fix only 404, both 407, ASan 407, lint; 20-run repeat of a flaky socket test (1 of 20 on base, 0 of 20 on the fix); fallback tests fail without the retry; the 12 Dec bare-metal record covers the unchanged retry | proof-for-publish/QubesOS__qubes-core-qrexec__257-v3 | items/RESUBMIT-V3-core-qrexec-2-PR-257.json, pr-revision, new title |
| #261 `[bug:low]` | **withdraw** (orchestrator decision, 16 Dec); the smaller rewrite is not shipped | none pushed; the rewrite `83d6f88` fix, `6cdce31` tests (`e1083e86`) stays in PR-261/PR-261.bundle for reference | +75 -16 -> +60 -7 | main 404, fix only 404, both 409, ASan 409, fuzz, vim, lint; each of the five new tests blocks on main plus tests and passes with the fix; bare metal 16 Dec: works with the change everywhere, but see below | proof-for-publish/QubesOS__qubes-core-qrexec__261-v3 | JUDGE-QUEUE/items/RESUBMIT-V3-core-qrexec-2-PR-261.json (`pr-withdraw`: closing comment PR-261/comment.md, then close) |

## Shape and prose rounds

| PR | Last code round | Prose rounds |
|---|---|---|
| #263 | round 2 shape: ship on `ce404c67` (GPT 6.3 Astra) | round 1 clean (writer Claude Fable 5.1; one shown-fact sentence restored) |
| #259 | round 3 shape: ship on `d1bfa463` (GPT 6.3 Astra) | rounds 1 and 2 clean (writer Claude Opus 5.5; trace fold replaced by the verbatim log lines before round 2; "as it already does for SIGCHLD" restored after round 2) |
| #262 | round 3 shape: ship on `bd0f8992` (GPT 6.3 Astra) | rounds 1 and 2 clean (writer Claude Opus 5.5; round 2 brought the fold to five sentences; a first start of round 1 was stopped before it wrote anything, to rename the scratch path) |
| #257 | round 3 shape: ship on `babe5c6d` (GPT 6.3 Astra) | rounds 1 and 2 clean (writer Claude Fable 5.1), title judged in round 2 |
| #261 | round 3 shape: shrink on `89835ba9`; no round 4, because no code ships (withdrawn) | closing comment: reply round 1, GPT 6.3 Astra, 5 cuts, clean (council RESUBMIT-V3-core-qrexec-2-PR-261-close); style-check --kind comment 0 FAIL 0 WARN |

Council records: COUNCIL/RESUBMIT-V3-core-qrexec-2-PR-<n> and -PR-<n>-body on the lab host; every round has SUMMARY.md and RESPONSES.md. Incomplete attempts are kept as round-*-incomplete* (aws2 ran out of inotify instances at about 04:15 UTC; TRACKER-NOTES.md 5).

## Style-check warnings and their answers

- #263: branch 2 WARN test-copy (the expected answer block is asserted inline by every `execute()` test of `TC_40`, the module's own pattern); commit messages clean; body 3 WARN in the writer's and the cutter's sentences, answered in COUNCIL/...-PR-263-body/round-1/RESPONSES.md.
- #259: branch 3 WARN, answered in PR-259/DECISION.md: test-ratio (69 test lines for 17 non-test lines, three tests for three behaviours, each red without its part); test-copy of the trigger-and-refuse sequence that `main` already writes 7 times without a helper; the exec message sent by hand, as the existing test at `main` line 283 does, because `execute()` connects the data vchan before the mask can be read. Commit messages clean. Body 1 WARN: S6 on the one-sentence disclosure, which the rules require.
- #262: branch 1 WARN old-tests (a local `from unittest import mock` moved to the module imports, since the new tests use it too). Commit messages clean. Body 1 WARN: S6 on the disclosure.
- #257: commit messages WARN only where `--buffer-size` is read as a dash; branch 2 WARN (same-stmt: `buffer_size = VCHAN_BUFFER_SIZE` already appears twice and the retry needs it once more; old-tests: two test helpers gain an optional `preexec_fn`); body 2 WARN (the lead names the command and option the user types; S6 on a semicolon the cut introduced), answered in COUNCIL/...-PR-257-body/round-2/RESPONSES.md.
- #261: commit messages and branch 0 WARN.
- All five proof READMEs: 0 FAIL, 0 WARN. No file in them matches the tracker's .gitignore.

## #261: why it was held, and the withdrawal

After the points below, the orchestrator decided to withdraw #261 (ORCHESTRATOR-DECISIONS.md, 06:14 UTC). This lane then wrote the closing comment (PR-261/FACTS-withdraw.md, prose_writer.py --kind reply, one cut-only reply round, PR-261/RESPONSES of council RESUBMIT-V3-core-qrexec-2-PR-261-close) and queued the `pr-withdraw` item. The comment says the PR is closed for the mixed-version case, corrects the body's claim about long dom0 command lines, and says QubesOS/qubes-issues#11377 stays open. The proof README's title and lead now say the PR was withdrawn (style-check --kind issue 0 FAIL 0 WARN). Nothing is pushed.

1. Shape round 3, the council's last, said shrink. The shrink is done, test-only, but the new tree needs a shape round, and `council.py` runs round 4 only with GRANT-ROUND-4 from the orchestrator in /srv/lanes/council/RESUBMIT-V3-core-qrexec-2-PR-261/.
2. The live run answers round 2's mixed-version point, and the answer is a problem. With the change in dom0 and the official 4.3.15 agent in the target, a 4,500-byte call from another qube makes the target's daemon exit, so the target loses qrexec. With the official dom0 only the caller loses it, and one qube can't make another lose qrexec this way. The repository guide asks for exactly this upgrade case to keep working (#182, #141, #98). The options, none chosen, are in PR-261/FACTS.md: accept it, refuse command lines longer than the ring, or let the agent announce that it reads long messages in parts. That is a design question for the maintainers.
3. The posted PR body says long dom0 command lines already worked with the official packages. The 12 Dec run behind that used `qvm-run`, which never sends a long command line; on 16 Dec `qrexec-client -d` with 5013 bytes made the official daemon exit (TRACKER-NOTES.md 9).

The design question stays in FACTS.md and TRACKER-NOTES.md 8 and 9. The comment carries no design proposal.

## Models for each step

The queue items' `models` fields hold the full record (earlier steps from RESUBMIT-ATTRIB/attribution.json after DEEP-ATTRIB; this lane's from its transcript and the council records). In short:

| PR | Finding | Verification | Code | Review | Text |
|---|---|---|---|---|---|
| #263 | Gemini 4 Carbon (the redirect case); the `@default` symptom reported by marmarek | Claude Fable 5.2 (14 Dec live), Claude Opus 5.5 (this lane) | Claude Fable 5.2 (tree reused), split by Claude Opus 5.5 | Claude Opus 5.5 judges; GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (14 Dec council); GPT 6.3 Astra (this lane) | Claude Fable 5.1 writer, GPT 6.3 Astra cuts, Claude Opus 5.5 facts and disclosure |
| #259 | unknown | Claude Opus 5.5 (12 Dec and this lane) | Claude Opus 5.5 (this lane) | Claude Opus 5.5 before posting; GPT 6.3 Astra (this lane) | Claude Opus 5.5 writer, GPT 6.3 Astra cuts |
| #262 | unknown | Claude Opus 5.5, Claude Fable 5.2, Gemini 4 Carbon (earlier); Claude Opus 5.5 (this lane) | Claude Opus 5.5 (this lane; Gemini 4 Carbon's posted code replaced) | Claude Opus 5.5 before posting; Gemini 4 Neon (plan round), GPT 6.3 Astra (this lane) | Claude Opus 5.5 writer, GPT 6.3 Astra cuts |
| #257 | unknown | Claude Opus 5.5 (12 Dec and this lane) | Claude Opus 5.5 (7 Dec code kept; split and help text in this lane) | unknown before posting; GPT 6.3 Astra (this lane) | Claude Fable 5.1 writer, GPT 6.3 Astra cuts |
| #261 | unknown | Claude Opus 5.5, Claude Fable 5.2, Gemini 4 Carbon (earlier); Claude Opus 5.5 (this lane) | Claude Opus 5.5 (this lane; Gemini 4 Carbon's posted code replaced) | unknown before posting; Gemini 4 Neon (plan round), GPT 6.3 Astra (rounds 2 and 3, and the reply round of the closing comment) | closing comment: Claude Opus 5.5 (prose_writer.py, Fable unavailable), cuts by GPT 6.3 Astra, splits and disclosure by Claude Opus 5.5; proof README lead by Claude Opus 5.5 (the posted text: Claude Opus 5.5 and Gemini 4 Neon) |

Kind judgements are unchanged from the posted titles; #263's `sec:mid` comes from the 14 Dec SEC-GROUNDS judge (Claude Opus 5.5) and the others have no recorded judge (unknown).

## For the publisher and the judge

- Publish before the pushes: proof-for-publish/QubesOS__qubes-core-qrexec__263-v3, __259-v3, __262-v3 and __257-v3, then replace PROOF_URL in each body.md with the README permalink. __261-v3 goes out with the #261 withdrawal item, and its README permalink replaces PROOF_URL in PR-261/comment.md.
- The two older #263 items still in JUDGE-QUEUE/items (RESUBMIT-CODE-core-qrexec-263 and TIGHTEN-POSTS-20261214-r11-QubesOS-qubes-core-qrexec-263) have records in done/; the new #263 item's `pr_head_seen` is ff1fdbdf, the head the RESUBMIT-CODE item pushed.
- Each push.md lists the tree checks; signing changes the commit hashes but not the trees the shape rounds named.

## Duplicate check

Each item revises its own open PR. No other open queue item targets #257, #259, #261 or #262, and the two older #263 items are done. The GitHub snapshot (05:11 UTC) shows no comment or review by a person on any of the five since 12 Dec (#263: 15 Dec push).

## Tracker notes (TRACKER-NOTES.md)

1. Both sides of qrexec can wait on each other when long messages cross (#261).
2. The mode half of QubesOS/qubes-issues#11378 has no visible effect; the issue text could be corrected (issue-edit, not queued).
3. A socket test that fails about once in twenty runs on unmodified code.
4. The tests for long control messages block on unfixed code (vchan library retries its wait after SIGTERM).
5. aws2 ran out of inotify instances (leftover gpg-agents of other lanes); the limit was raised to 1024, not persisted.
6. #257: the plan critic and the 15 Dec rework both recommend withdrawing it; the body asks the maintainer whether `--buffer-size` should stay strict.
7. #262: the refusal's log line shows `:None:` as the line number (cosmetic).
8. #261: a new daemon makes a qube with the older agent lose qrexec on a long call.
9. #261: the posted body's claim about long command lines on the official packages is wrong.

## Cleanup

- perf2bm: no test qubes, policy files or RPC wrappers left; dom0 runs the official qrexec 4.3.15-1.fc41 packages with `rpm -V` clean; SWAP.log has this lane's START, SWAP and END lines; /root/e2e/RV3QR2 removed.
- aws2: worktrees and /var/tmp/rv3qr2-* removed. The container images localhost/rv3qr2-ci-f41, rv3qr2-lint, rv3qr2-build-f41 and rv3qr2-build-f44 (3.6 GB) were removed with `podman rmi` after the #261 withdrawal was decided.

## Hold answer, 16 Dec 10:23 UTC (Claude Opus 5.5)

RESUBMIT-V3-core-qrexec-2-PR-257: the pre-judge held it because round-3 had no RESPONSES.md and the withdraw points of plan round 1 had no orchestrator decision. The orchestrator decided keep (10:16 UTC). COUNCIL/RESUBMIT-V3-core-qrexec-2-PR-257/round-3/RESPONSES.md now answers the ship round and records the decision. The item notes and models.review were updated in place. No code, commit, body or title change: bundle head 23c6ff5a, tree babe5c6d.
