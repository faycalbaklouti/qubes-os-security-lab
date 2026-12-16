# qubes-manager: dots in the clone name and search fields (QubesOS/qubes-manager#486), the split commits

The pull request now has two commits: the fix, then the tests in their own commit. This page has the checks of those two commits. The live runs, the screenshots and their logs are in the [earlier record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/364fee3d6e1fb52d58f4496b9ceb4a33b5f61ff2/proofs/QubesOS__qubes-manager__issue-10433/README.md).

The two commits together have the same tree as the commit tested there, so its live results apply unchanged. The excerpts in the pull request use role names for the qubes. The earlier record has the names used in the lab.

The two commits together have tree `41c8d2aa8478ff8dd69b3d06f559c151795dce31`. They are in [`patches/`](patches).

## Results

The CI jobs of the repository, run in a Fedora 41 container with [`scripts/ci.sh`](scripts/ci.sh):

| Run | Result | Log |
|---|---|---|
| `main` | pylint 10.00/10, 422 passed, 1 skipped, screenshots job passed | [`logs/ci-main.log`](logs/ci-main.log) |
| The fix commit | pylint 10.00/10, 422 passed, 1 skipped | [`logs/ci-486-c1.log`](logs/ci-486-c1.log) |
| The tests commit | pylint 10.00/10, 424 passed, 1 skipped | [`logs/ci-486-c2.log`](logs/ci-486-c2.log) |
| The tests commit with the fix commit reverted | both new tests fail (`'test.dot-clone-1' == 'test.dot-clone-10'`, `'sys' == 'sys.'`) | [`logs/ci-486-arm-revert.log`](logs/ci-486-arm-revert.log) |

Written with AI assistance: a user reported the bug, and AI models wrote the fix, tests and this page and ran the tests, without manual checks.

<!-- models: QubesOS/qubes-manager#486 -->
## Models used for each step of QubesOS/qubes-manager#486

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | none: a person reported the problem (QubesOS/qubes-issues#10433) |
| verification | Claude Opus 5.5 (lane IF3: live runs and unit tests, proof 364fee3d); this lane, Claude Opus 5.5: CI jobs on both new commits and the test arm |
| code | Claude Opus 5.5 (lane IF3, RESUBMIT-ATTRIB; its transcript is not on aws2). This lane retyped every changed line (transcript /srv/lanes/RESUBMIT-V3-manager/out.jsonl, Claude Opus 5.5 on the anthropic and, after one provider failure, the ai-gateway-anthropic route), and the tree is byte-identical to the PR head; only the commit split and one sentence of the fix message changed |
| review | Claude Opus 5.5: judge JQ-IF3 (13 Dec), GPT 6.3 Astra (shrink, answered), then GPT 6.3 Astra and Gemini 4 Neon (ship): shape rounds of RESUBMIT-CODE-manager-w2-486 on the same tree (15 Dec), GPT 6.3 Astra: council RESUBMIT-V3-manager-PR-486, plan round 1 (blocking, rejected with evidence) and shape round 2 (ship, tree 41c8d2aa), GPT 6.3 Astra: prose round RESUBMIT-V3-manager-PR-486-body (clean) |
| text | Claude Fable 5.1 (prose_writer.py); mechanical fixes, one cut the reader asked for and the disclosure sentence by Claude Opus 5.5; cut by GPT 6.3 Astra |
| kind judgement | [bug:low] as filed in lane IF3 (not in RESUBMIT-ATTRIB); re-checked by Claude Opus 5.5 |
<!-- /models: QubesOS/qubes-manager#486 -->
