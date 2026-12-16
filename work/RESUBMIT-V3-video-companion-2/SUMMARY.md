# RESUBMIT-V3-video-companion-2: summary

Lane dir on the lab host: `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-video-companion-2/`. Writer: Claude Opus 5.5, the writer gate's choice while Fable 5.2 access is constrained. All 883 assistant messages in this lane's transcript are `anthropic/claude-opus-5-5`; no fallback model answered.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-video-companion#49](https://github.com/QubesOS/qubes-video-companion/pull/49) `[bug:low]` | rewrite (`PR-49/DECISION.md`): the original code was Gemini 4 Carbon's (DEEP-ATTRIB), and it duplicated the format rejection and left `_sanitize` unused. Title changes to `Ignore malformed webcam parent and format entries [bug:low]` | `49535aa0` fix, `a281b9ff` test (tests after the fix: the test needs it); tree `7d9f2b5ade4b8a0585ba6b6c333d21d9b583f9be` (shape round: ship); replaces `8cc65e2e` | before: `1 file changed, 15 insertions(+), 5 deletions(-)`; after: `2 files changed, 28 insertions(+), 20 deletions(-)`, of which the fix is `+8 -20` and the test `+20` | CI lint (shellcheck, pylint) clean on `main` and on each commit. Live on Qubes OS 4.3.2, three arms (stock, branch, stock): 4 malformed cases fail on stock and list with the branch, with the 2 controls intact. New `test_023`: stock ERROR `RecursionError`, branch PASS, stock ERROR (in-process, with the shipped test method). Not run: `test_021`/`test_022` (the lab couldn't boot their qubes) | `proof-for-publish/QubesOS__qubes-video-companion__49/` (replaces the 12 Dec README of that proof folder) | `JUDGE-QUEUE/items/RESUBMIT-V3-video-companion-2-PR-49.json`, kind `pr-revision` |

## Council record

- `COUNCIL/RESUBMIT-V3-video-companion-2-PR-49/round-1` (plan): blocking, 2 points, both accepted. The parent pattern now follows the USB extension's port grammar (`usb:2-.` and `usb:2-1..2` no longer pass). The existing integration tests were added to the live plan; they couldn't complete on the lab, as recorded.
- `round-2` (patch): clean. Commit-message wording taken; tree unchanged.
- `round-3` (shape, removal-only): clean, `VERDICT: ship`, tree `7d9f2b5a` in `TREE.txt`. Nothing changed after it.
- `COUNCIL/RESUBMIT-V3-video-companion-2-PR-49-body/round-1` (prose, cut-only plus reader): clean. 14 cuts taken, two facts restored (the 60-digit USB parent, and that attaching isn't touched), plus whitespace fixes.
- Every round has its RESPONSES.md. The final `body.md` is the round's cut text with those restorations, and `title.txt` is the round's input, unchanged by the cuts.

## Checker results and answers

- Commit messages: 0 failures, 0 warnings each (one low INFO about a six-word subject, kept).
- Branch shape (`--kind shape`): 0 failures, 0 warnings; 28 changed non-test lines.
- Body (`--kind pr-body` with the title): 0 failures, 2 warnings. The lead names `qvm-device webcam list` because that command is the symptom. S6 fires on the disclosure sentence, which must be one sentence. 231 visible words against this repository's p90 of 93, which is information only; the cut round already removed what it could.
- Proof README (`--kind issue`): 1 failure kept on purpose, "KSM is off in this dom0." The workspace rule requires every proof to say whether KSM was on. 2 warnings: the lead names the symptom command, and one sentence names the two attach tests that weren't run, which the record needs.

## Models, per step (from the records named)

| Step | Model | Record |
|---|---|---|
| Finding (11 Dec) | Gemini 4 Carbon | `RESUBMIT-ATTRIB/attribution.json` (DEEP-ATTRIB) |
| Original patch (11 Dec) | Gemini 4 Carbon; not reused | same |
| Original body (11 Dec) | Gemini 4 Neon | same |
| Earlier verification (12 Dec, old head) | Claude Opus 5.5 (L2-e2e-gui) | same |
| Earlier review and body edit (12 Dec) | Claude Opus 5.5 (JQ4-L2b) | same |
| Code rewritten, commit messages, plan, decision, facts, lab scripts, live runs, CI lint and builds, proof README, push notes, the disclosure sentence (16 Dec) | Claude Opus 5.5 | this lane's transcript |
| Plan, patch and shape critiques; body cuts and reader (16 Dec) | GPT 6.3 Astra (actual `gpt-6.3-astra`) | `COUNCIL/RESUBMIT-V3-video-companion-2-PR-49*/round-*/SUMMARY.md` |
| PR body draft (16 Dec) | Claude Opus 5.5 (`prose_writer.py`, `MODEL.txt`: `claude-opus-5-5`) | `/srv/prose-writer/RESUBMIT-V3-video-companion-2-PR-49/MODEL.txt` |
| Kind judgement | original tag: unknown (attribution.json has no record); `[bug:low]` kept by Claude Opus 5.5, agreed by the GPT 6.3 Astra critic in round 1 | `PR-49/DECISION.md`, round 1 |

No Gemini model wrote anything that ships from this lane.

## Notes

- No duplicate: `docs/submissions.md` lists only our #48, #49 and QubesOS/qubes-issues#11380/#11381 for this repository, and the queue had no item for #49. The earlier rework RESUBMIT-CODE-video-companion-w2 queued nothing and has no transcript on aws2, so none of its code is reused.
- No `reply_file`: the PR has no review or comment (snapshot 11:37Z, `git ls-remote` just before queueing: head `8cc65e2e`, `main` `b9a06e94`).
- Lab: e2e1-lab3-dom0, because aws3 and aws4 timed out on SSH and the bare-metal LOCKs were held. Four starts were needed: no mirror access, then the qrexec timeout twice. The `qubes.tests` run was stopped at 11:57Z because its qubes couldn't get memory (qmemman) and keeping qubesd stopped made another lane's qrexec calls fail at 11:18Z and 11:26Z. Everything is cleaned up: 0 qubes and 0 volumes left, `rpm -V` unchanged, all of it logged in SWAP.log. Details in `NOTES.md`.
- For the judge: `test_021`/`test_022` (attaching through `qvm-device`) weren't re-run. The body's testing fold says so, and says the change doesn't touch attaching. If a maintainer asks, they can run on a lab with more free memory.
- Follow-up, not in this PR: on this lab, an AppVM's `qrexec_timeout` defaulted to 120 although its template and the global default were 600. That is a lab observation, not checked further.
