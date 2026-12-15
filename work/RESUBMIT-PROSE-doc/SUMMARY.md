# RESUBMIT-PROSE-doc: summary

New bodies for our open pull requests QubesOS/qubes-doc#1787 and #1788, written to the rules of 14 Dec 2026 from the code lane's FACTS.md and final diffs. Both are council-clean on the exact bytes that go out, and both queue items carry them. Lane dir on the lab host: `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-PROSE-doc/`. Internal record, not for posting.

Writers: Claude Fable 5.2 (session 1, 14 Dec) and Claude Opus 5.5 (session 2, 15 Dec). The writer gate moved the lane from Fable 5.2 to Opus 5.5 at 10:04 UTC on 15 Dec because Fable 5.2 did not answer.

| PR | written or skipped | council result | model line |
|---|---|---|---|
| [QubesOS/qubes-doc#1787](https://github.com/QubesOS/qubes-doc/pull/1787) | written: `PR-1787/body.md`, sha256 `14e6d89f9c71c003681594a6620017297e1abe15c8153870ca0d14f1a42877e2`, 282 visible words, 20,246 characters, five folds | `COUNCIL/RESUBMIT-PROSE-doc-1787`: round 1 (plan) blocking, answered; rounds 2 and 3 clean; round 4 first attempt incomplete (one critique), answered; **round 4 clean**: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon "ready", 0 blocking points | Models used: finding by Claude Opus 5.5, verification by Claude Fable 5.2, patch by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5. |
| [QubesOS/qubes-doc#1788](https://github.com/QubesOS/qubes-doc/pull/1788) | written: `PR-1788/body.md`, sha256 `a9f6393d902c7827d3ce466b0a24b3cd797fdc117e64ec977bdfc56dcaf0d09e`, 351 visible words, 57,044 characters (limit 65,536), eight folds | `COUNCIL/RESUBMIT-PROSE-doc-1788`: round 1 (plan) blocking, answered; round 2 first attempt stopped (one critique), answered; round 2 blocking (1 point), answered; round 3 clean (two critiques), answered; **round 4 clean**: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon "ready", 0 blocking points | Models used: finding by Claude Opus 5.5, verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5. |

Both round 4s ran with `--author anthropic/claude-opus-5-5`, so their critics come from the two other families. Claude Fable 5.2 was the queued Anthropic critic in both and returned an empty answer, so it isn't counted or named. Every answer of every round is in that round's `RESPONSES.md`, also copied as `PR-<n>/RESPONSES-round-<k>.md`. Nothing was changed after round 4: the process allows four rounds, and no point blocked.

## Queue items

`JUDGE-QUEUE/items/RESUBMIT-CODE-doc-1787.json` and `-1788.json` got three keys in place: `body_file` (the lane's `PR-<n>/body.md`), `body_council` (`COUNCIL/RESUBMIT-PROSE-doc-<n>`) and `model_line_sources` (one entry per step with its record, the exact line, and `ATTRIBUTION-EVIDENCE.md`). No existing key changed. The kind stays `pr-revision`, because the code lane rewrote both commits. No item was claimed, done, held or judged at 11:03 UTC.

## Titles: kept, one decision for the orchestrator

Both tags stay `[sec:low]`: SEC-KIND-XFAM/final has no record for qubes-doc. As the brief says, no `title_file` is set, so the live titles stay. Both still describe what ships, but neither is the new commit subject, which the description skill (D6 row 11) and the code lane's `push.md` step 6 ask for. #1788's live title, "Emergency restore v4: verify every part before extracting it [sec:low]", can be read as the earlier head's verify-everything-first behaviour; FACTS.md says "It no longer fits". The commit-subject titles were context in council rounds 2 to 4 and no critic objected. They are in `PR-<n>/title-suggestion.txt`, renamed from session 1's `title.txt` so they don't read as a planned change. If you want them, add `"title_file"` pointing at that file. Without it, a verdict that names the commit subject as the title makes the executor hold the item; it can't post a wrong title.

## Checks

- `style-check --kind pr-body --repo QubesOS/qubes-doc --title "<live-or-suggested title>" --all-linguistics` (spaCy and the private denylist installed): 0 failures for both. #1787 has 1 warning, S6 on the `Models used:` line, which has the prescribed one-line form. #1788 has 2 warnings: S6 the same, and S2 on "An attacker who can modify the backup file in storage or in transit", kept in the form of QSB-122 as rounds 2 to 4 asked. Output: `PR-<n>/style-check.txt`.
- Links: every link in both bodies opened with HTTP 200 on 15 Dec at 11:00 UTC. The five `localhost` URLs sit inside folded log blocks and aren't links. There are no placeholders and no doubled `README.md/` paths.
- Nobody has quoted the bodies. The GitHub snapshot of 15 Dec 09:56:31 UTC shows both PRs open on their first heads (`fb42d7b3`, `5a2771e9`) with no comment, review or label.
- This rewrites our own existing PRs. It is not a new submission, so there is nothing to duplicate.

## Notes for the judge

- Posting order is the code lane's `push.md`: push the signed tree first, then set the body in one edit.
- The folds quote the published logs, and those name the unsigned commits `a7918c81` and `8fd757e1` together with their trees `a2102025` and `3f3e1257`. Signing changes the commit hash, not the tree.

## Tracker follow-ups (outside this lane)

1. Both proof READMEs, at `71b4844d` and `f54a159d`, carry the older model line ("finding by a Claude model whose version the record doesn't name ..."), and #1787's says patch by Fable only. The PR bodies carry the line from the records (`ATTRIBUTION-EVIDENCE.md`).
2. The r4.3 fold of each body has no log in its proof folder. Add `PR-<n>/r43-check.txt` from this lane dir to the proof folder with the README fix. Gemini 4 Neon asked for this in #1788 round 2 and Gemini 4 Carbon in round 3.
3. The code lane's FACTS.md files have proof paths with a doubled `README.md/` from a placeholder substitution. The bodies don't use them.

## Model record for this lane

| Step | Model | From |
|---|---|---|
| Plans, first drafts of both bodies, answers to #1787 rounds 1 to 3 and #1788 rounds 1 and 2 | Claude Fable 5.2 (501 assistant messages) | session 1, `attempt-1/out.jsonl` on the writer host; every body edit of that session is Fable's (the last at 22:04:37 UTC on 14 Dec) |
| State checks and a draft queue script, after the last text edit of session 1 | Claude Opus 5.5 (30 messages) | the same file |
| Text changes after #1787's incomplete round 4 and #1788's round 3, the answers to those and to both round 4s, the attribution additions, the queue updates and this summary | Claude Opus 5.5 (78 assistant messages when this summary was written: 36 via `anthropic`, 42 via `ai-gateway-anthropic` after a provider fallback) | session 2 transcript on the writer host |
| Critiques | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, per round as listed in each `SUMMARY.md` | council records |
| Finding, verification, patch | not this lane | `RESUBMIT-ATTRIB/attribution.json` and the code lane, with the evidence in `ATTRIBUTION-EVIDENCE.md` |

No text was declined. No VM, lab or remote job of this lane is left running.
