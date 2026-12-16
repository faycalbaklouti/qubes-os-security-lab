# SUMMARY: RESUBMIT-V3-arkenoi-qubes-dispvm-fetch

Lane on aws2, 16 Dec 2026, 03:37-04:40 UTC. Writer model: Claude Opus 5.5 (the writer gate's choice at lane start; Fable 5.2 unavailable). Lab dir: `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch/`.

| PR | keep or rewrite | commits | diff against `main` before / after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [arkenoi/qubes-dispvm-fetch#2](https://github.com/arkenoi/qubes-dispvm-fetch/pull/2) `[sec:low]` | rewrite (the old code was written by Gemini 4 Neon; same behaviour and rejection message, no type check, tests added) | 1 (`76afb78`) -> 2: `9637d26` fix + README rule, `c870e24` 3 test cases + README "Tests"; tree `d2ac77f30d51b2c9611f2bc7cc6e4fbf95863fed` (shape: ship) | `1 file changed, 6 insertions(+), 2 deletions(-)` / `4 files changed, 23 insertions(+), 7 deletions(-)` (code 7+3, README 7+3, tests 9+1) | `tests/run-tests.sh`: final 28/28, fix commit alone 25/25, tests on `main` 26/28 and fix reverted 26/28 (the two new rejection cases fail); end to end on bare-metal Qubes OS 4.3.2: stock and reverted wrote `planted-extra.txt` after "SHA-256 verified in dom0", the branch rejected and wrote nothing, clean `--sha256`, `--git` and auto-detected fetches work | `proof-for-publish/arkenoi__qubes-dispvm-fetch__2-r2/` (to publish; body says PROOF_URL) | `JUDGE-QUEUE/items/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2.json`, kind `pr-revision` |

## PR #2 in short

- State read: open, head `76afb7860b98b67553ed4c795ea07cd170785c23` on `faycalbaklouti/qubes-dispvm-fetch` `fix/single-file-tar-extraction`, base `main` `1cb87db` (unchanged). No comment, review or label on the PR or on issue #1, so no reply is owed and none is queued.
- Duplicate check: docs/submissions.md, JUDGE-QUEUE items/claimed/done/held, the repository's issue and PR list. Only our own #1 and #2 exist; the queued `RESUBMIT-V3-ISSUES-other-2-qubes-dispvm-fetch-1` is the issue's rework, not a duplicate. Not a duplicate.
- Decision and reasons: `PR-2/DECISION.md`. Plan, options and the maintainer's preference: `PR-2/PLAN.md`. Facts for the text: `PR-2/FACTS.md`. Push steps for the judge: `PR-2/push.md`. Title: `PR-2/title.txt` (`Accept only the requested file in --file mode [sec:low]`; the old title named a function).
- Security grounds (first lines of the item's notes and of the body): a compromised disposable, which controls the tar stream sent back to dom0, can add files to dom0's output directory during a `--file` download (`--sha256` implies it) while the stock tool prints "SHA-256 verified in dom0"; shown on bare-metal Qubes OS 4.3.2; low because the files stay in the new output directory with mode 0644 and the tool never runs them. Kind unchanged from the 14 Dec cross-family check.

## Council record

| Item | Round | Kind | Critic (actual model) | Result |
|---|---|---|---|---|
| `RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2` | 1 | plan | GPT 6.3 Astra | blocking, 5 points answered (RESPONSES.md) |
| same | 2 | patch | GPT 6.3 Astra | blocking, 2 points: an incomplete revert log (rerun to completion) and README/commit wording stronger than the code (fixed) |
| same | 3 | patch | GPT 6.3 Astra | clean |
| `RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-shape` | 1 | shape on tree `d2ac77f3...` | GPT 6.3 Astra | ship, no blocking point; TREE_HASH recorded |
| `RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-body` | 1 | prose, cut-only with reader test | GPT 6.3 Astra (body); Gemini 4 Neon (title; GPT returned an empty answer) | clean; 9 cuts taken, nothing restored, whitespace only normalized |

All rounds' SUMMARY.md and RESPONSES.md are in `/srv/qubes-lab/runs/completion-20261212/COUNCIL/<item>/round-N/`.

## Models used for each step (this lane from its transcript `out.jsonl`: 119 assistant messages, all Claude Opus 5.5, 31 on the anthropic route and 88 on the ai-gateway-anthropic route after a retry; no Gemini or GPT)

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json: found in the 9-12 Dec expansion passes, no record ties it to a session) |
| verification | this revision: Claude Opus 5.5 (this lane: suite arms on aws2, end-to-end runs on perf3bm); the first head's 12 Dec run: Claude Opus 5.5 (L8-e2e-build-boot) |
| code (fix, tests, README lines, commit messages) | Claude Opus 5.5, written in this lane; replaces `76afb78` by Gemini 4 Neon |
| review | earlier: unknown (none recorded); this lane's councils: GPT 6.3 Astra (plan, patch x2, shape, prose body), Gemini 4 Neon (prose round, title only) |
| text (PR body) | Claude Fable 5.1 (prose_writer.py, clean context); three factual corrections and the disclosure sentence by Claude Opus 5.5; cuts by GPT 6.3 Astra. Old body, replaced: Gemini 4 Carbon and Gemini 4 Neon |
| proof README, FACTS, DECISION, push notes | Claude Opus 5.5 |
| kind judgement | SEC-KIND-SWEEP-20261214 (GPT 6.3 Astra and Gemini 4 Neon), confirmed by SEC-KIND-XFAM (Claude Opus 5.5) |

The writer examples are three commit messages of the maintainer in this repository (`86300f7`, `878da1a`, `244df0f`, without their `Co-Authored-By` trailers): the repository has no merged pull request, and his liteqube PR bodies are of another repository. The diff given to the writer was the two-commit `series.patch` (diff plus both commit messages).

## Mechanical checks and every WARN

- `style-check --kind pr-body --repo arkenoi/qubes-dispvm-fetch --title "Accept only the requested file in --file mode [sec:low]"` on `PR-2/body.md`: 0 failures, 0 warnings (`PR-2/style-body.txt`).
- `--kind commit-msg` on both messages: 0 failures, 2 warnings each, `S11 dash_semicolon` on the literal options `--file` and `--sha256`, which must stay as spelled.
- `--kind shape --git <checkout> --base origin/main`: 0 failures, 1 warning `old-tests`: the one changed fixture line in `tests/evil.py` now writes the shared `ok/readme.txt` entry for every case except the three download cases, so the 25 existing cases get the same archive as before (`PR-2/style-shape.txt`).
- `--kind issue` on the proof README: 0 failures, 2 warnings (`PR-2/style-proof-readme.txt`). `lead`: the first sentence names dom0 and the output directory, which are the place of the effect, not a code identifier. `W11` on the Files line: those are the file names a reader opens.
- Tracker ignore rules: no file of the proof folder matches `.gitignore` (`git check-ignore` on the lab host).

## Lab use

perf3bm (bare-metal Qubes OS 4.3.2, KSM off), no package swap, so no LOCK taken; START and END lines in `/root/e2e/SWAP.log`. Throwaway qubes `e2e-rv3df-srv`, `-dvm`, `-evil` and the template clone `e2e-rv3df-tpl` (git 2.56.1 added to a clone; the shared `fedora-44-xfce` untouched) were all removed, with `/home/user/rv3df` and `/root/e2e/RV3DF`; `qvm-ls` showed none left and no disposable running (`e2e-internal/cleanup.log`). No other lab or VM was started.

## For the judge

- Publish `proof-for-publish/arkenoi__qubes-dispvm-fetch__2-r2/` and replace PROOF_URL in `PR-2/body.md` with its README permalink. The proof page uses role names; its README says so.
- Push: `PR-2/push.md` (sign both commits; the tree must stay `d2ac77f30d51b2c9611f2bc7cc6e4fbf95863fed`; `--force-with-lease` against `76afb78`).
- The queued issue rework `RESUBMIT-V3-ISSUES-other-2-qubes-dispvm-fetch-1` links the first proof page and quotes head `76afb78`; its quoted lines stay true for that head and the rejection message is unchanged. Its sentence "rejects ... before writing anything" is not exact (earlier entries reach only the hidden staging directory, which is deleted); see `PR-2/TRACKER-NOTES.md` note 3.
- Tracker notes (not in the PR): `PR-2/TRACKER-NOTES.md`.

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council 2026-12-16T03:38Z (no compaction since).
