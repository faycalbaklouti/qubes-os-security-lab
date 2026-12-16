# RESUBMIT-V3-video-companion: summary

Lane dir on the lab host: `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-video-companion/`. Writer: Claude Opus 5.5, the writer gate's choice while Claude Fable 5.2 access is constrained. Every assistant message in this lane's transcript is `claude-opus-5-5`; no fallback model answered.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-video-companion#48](https://github.com/QubesOS/qubes-video-companion/pull/48) `[bug:low]` | rewrite with the same behaviour: the one line written again in this lane because the original commit was Gemini 4 Neon's (DEEP-ATTRIB). The tree is identical, the commit message is new, and the body is new (`PR-48/DECISION.md`) | `99a1b4d6` (one commit, replaces `63d4b5b8`); tree `2f7bda2e7a32117742133ad3cc64d8d6f6336ce4`, the same as the PR head | before: 1 file changed, 1 insertion(+); after: the same | CI lint on `main` and on the commit (Fedora 44 container): shellcheck 0.9.0 exit 0, pylint 4.0.5 10.00/10 (`PR-48/lint.txt`). No unit tests in the repository; no integration test added (council round 2, point 1). End to end: the 12 Dec bare-metal Qubes OS 4.3.2 run on `release4.3` with the same `sender/webcam.py` change still holds and wasn't rerun | existing tracker permalink `1c4ca704` .../proofs/QubesOS__qubes-video-companion__48/README.md (no new proof folder) | `JUDGE-QUEUE/items/RESUBMIT-V3-video-companion-PR-48.json`, kind `pr-revision` |

## Council record

- `COUNCIL/RESUBMIT-V3-video-companion-PR-48/round-1` (plan): blocking, 4 points. Answered in `RESPONSES.md`. Accepted: scope the proof to `release4.3`, one fold per run, and drop the wrong QubesDB claim ("where nothing reads it"; dom0's `on_device_list_webcam` does read that path). The integration-test point was assessed and declined.
- `round-2` (patch): blocking, 1 point (add an integration test commit). Rejected with evidence: none of the 37 commits touching `sender/`, `core3ext/` or `qubes-rpc/` adds a test, marmarek's own commits to this function included. Commit-message wording points taken (tree unchanged). `git diff --shortstat` the same before and after.
- `round-3` (shape, removal-only, tree `2f7bda2e` in `TREE.txt`): `RESULT: clean`, `VERDICT: ship`.
- `COUNCIL/RESUBMIT-V3-video-companion-PR-48-body/round-1` (prose, cut-only plus reader): `RESULT: clean`. 7 cuts taken, one fact restored ("and isn't affected").

## Checker warnings and their answers

- Commit message (`PR-48/style-commit-msg.txt`): WARN `prefix 'webcam:' is not among this repository's prefixes`. The prefix is kept: marmarek uses it on this file (`69a1bcb` "webcam: ignore fractional FPS", `ce725b8`).
- Shape (`PR-48/shape-check.txt`): 0 failures, 0 warnings.
- Body (`PR-48/style-body.txt`): 0 failures, 0 warnings. 91 visible words, against this repository's p90 of 93.

## Models, per step (from the records named)

| Step | Model | Record |
|---|---|---|
| Finding (11 Dec) | Gemini 4 Carbon | `RESUBMIT-ATTRIB/attribution.json` (DEEP-ATTRIB) |
| Original patch and body (11 Dec) | Gemini 4 Neon | same |
| Live bare-metal verification (12 Dec) | Claude Opus 5.5 | same (lane L2-e2e-gui) |
| Earlier body edit and review (12 Dec) | Claude Opus 5.5 | same (JQ4-L2b) |
| Code line rewritten, commit message, decision, plan, facts, lint runs, push instructions, the disclosure sentence (16 Dec) | Claude Opus 5.5 | this lane's transcript |
| Plan, patch and shape reviews; prose cuts and reader (16 Dec) | GPT 6.3 Astra (actual `gpt-6.3-astra`) | `COUNCIL/RESUBMIT-V3-video-companion-PR-48*/round-*/SUMMARY.md` |
| PR body draft (16 Dec) | Claude Fable 5.1 (`prose_writer.py`, `MODEL.txt`: `claude-fable-5-1`) | `/srv/prose-writer/RESUBMIT-V3-video-companion-PR-48/MODEL.txt` |
| Kind judgement | original tag: unknown (attribution.json); `[bug:low]` confirmed in this lane by Claude Opus 5.5, with the GPT 6.3 Astra critic agreeing | `PR-48/DECISION.md`, council rounds 1 and 2 |

No Gemini model wrote anything that ships from this lane.

## Notes

- No duplicate: `docs/submissions.md` has only our #48/#49 and issues #11380/#11381 for this repository. The JUDGE-QUEUE has issue-edit items for #11380 and #11381 only. The earlier rework RESUBMIT-CODE-video-companion-w2 queued nothing, and none of its code is reused.
- No `reply_file`: the PR has no review or comment. No `title_file`: the title doesn't change.
- #49 was not in this lane's brief and wasn't touched.
- Follow-up, not in this PR: the issue text of QubesOS/qubes-issues#11380 (queued as an issue-edit by RESUBMIT-V3-ISSUES-qi-10) still says "Verified with unit tests". That is that item's concern.
