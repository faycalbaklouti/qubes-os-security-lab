# EXP-U38-FABLE-BODY: title and description of the qubes-manager rich-text PR

Done. The PR title and body are written, pass style-check, and passed the text council (round 6 clean, three valid critiques). The new-pr item is queued for the pre-judge. Nothing was posted, pushed, commented or mailed.

## Result

| | |
|---|---|
| Title | `Show text from other qubes as plain text [sec:mid]` (the commit subject plus the tag) |
| Body | `R/EXP-U38-FABLE-BODY/pr-body.md`, 65,176 characters, sha256 `8663a7c9d3b55e5fda81d5ab09785d6c3685ef2a62827674cc55ba0b099018e3`, byte for byte the input of council round 6 |
| Queue item | `R/JUDGE-QUEUE/items/EXP-U38-FABLE-BODY-qubes-manager-escape-rich-text-pr.json`, sha256 `07e6c9f216894bf0d64f9aa5f8c4bf004d7033c4231a8969a6c767b9fc9c0777` |
| Code (not touched) | `EXP-U38-FABLE-PATCH/bundles/qubes-manager-escape-rich-text.bundle` (sha256 `f2c9bd24...e877`), branch `fix/escape-rich-text-qube-strings`, head `f0808070`, tree `d9ac6b06`, on `main` `55a87fe7` |
| Proof | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/README.md |
| Text council | `R/COUNCIL/EXP-U38-FABLE-BODY/round-1` to `round-6`, each with SUMMARY.md and RESPONSES.md; plan `R/EXP-U38-FABLE-BODY/PLAN.md` |
| Code council | `R/COUNCIL/EXP-U38-FABLE-PATCH/round-1` to `round-4`, round 4 shape clean on `d9ac6b06` |

## For the orchestrator: two items for this one PR

Lane EXP-U38-PR-TEXT wrote a second text for the same PR. At 13:30Z it rewrote `items/EXP-U38-FABLE-PATCH-qubes-manager-escape-rich-text-pr.json` with it (planned `R/EXP-U38-PR-TEXT/body.md`; same title, branch, head and tree; its text council clean in round 5). That item still has `held/EXP-U38-FABLE-PATCH-qubes-manager-escape-rich-text-pr.md`, which names this lane's item as its successor, and its old hold verdict, so the pre-judge skips it. Once this STATUS says done, only this item becomes ready. If you prefer the other text, hold this item and release that one: only one may get a post verdict. The executor would also hold a second PR with the same title or from the same branch.

## What the body says

The first paragraph carries the four security grounds: a compromised UpdateVM (sys-firewall by default) or a compromised qube that stores backups; the template descriptions and error output it sends; dom0's Qt image plugins for SVG and PDF reached through Qt rich text; the user selecting a template or a template, backup or restore operation failing on a default install; what was shown on Qubes OS 4.3.2 (SVG images from both qubes, a PDF image from the UpdateVM) and that code execution wasn't tried. Then the behaviour change, the live test (the cherry-pick onto `qubes-manager-4.3.25-1`, the Qt SVG crash as a denial of service on its own, the patched result), normal use with the openQA expectation, the new tests, the container equivalent of the CI jobs, the `qui` gap, the proof link, the overlap with #451, one full-screen before and after capture pair, seven folds with the published logs, the `Models used:` line and `Written with AI assistance.`

## Checks

- style-check on the final bytes (`--kind pr-body --repo QubesOS/qubes-manager --title "<title>" --sec`): 0 failures, 1 warning. WARN S6 long_sentence on the `Models used:` line: kept, because it is the one-line form the rules require (AGENTS.md rule 4, qubes-description-quality D2.1). There is no `--kind title`; the title is checked with `--title` in the same run (40 characters before the tag). style-check skips `<details>`, so the fold prose was also checked on its own: no warning (its only FAIL is the comment-disclosure rule, which doesn't apply to an excerpt). Output: `R/EXP-U38-FABLE-BODY/style-check-final.txt`.
- Executor checks, with the patterns of `post_apply.py` and `resubmit_apply.py` (tracker copies of 13:14Z): no placeholder, a `Models used:` line, last line `Written with AI assistance.`, title tag; item ID, kind, target, branch, exactly one `.bundle` in `planned`, and both planned files on the lab host with the expected sha256.
- Bundle, re-checked 13:14Z: one head, one commit on `main`, author and committer faycalbaklouti noreply, no trailers, unsigned, diff equal to the reviewed patch; upstream `main` and the lab mirror still `55a87fe7`; no such branch on the fork.
- Proof: README.md and traces.md equal the lane copies; SHA256SUMS equal; all 23 links in the body answer 200; both embedded captures equal SHA256SUMS and were looked at.
- Fold claims checked against the published logs, scripts and captures; two claims of the pixel fold were corrected before round 4 (the failed-refresh box keeps its size and sits 9 pixels lower; the official crash capture is an empty desktop).
- Duplicates: GitHub searches at 13:27Z (qubes-manager, qubes-issues, the exact title in org:QubesOS, PRs from this branch, the fork branch) and `docs/submissions.md` plus the queue at 14:36Z found nothing but the two held items above; #451 is open and conflicting.

## Text council

| Round | Kind | Result | Valid critics (configured model = actual model) | Failed |
|---|---|---|---|---|
| 1 | plan | blocking (8) | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | none |
| 2 | prose | blocking (9) | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | none |
| 3 | prose | blocking (7) | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | Claude Fable 5.2 (503 errors) |
| 4 | prose | blocking (1) | GPT 6.3 Astra, Gemini 4 Neon | Gemini 4 Carbon (900 s timeout) |
| 5 | prose, arbiter | clean | GPT 6.3 Astra, Gemini 4 Neon | Gemini 4 Carbon (900 s timeout) |
| 6 | prose, confirmation | clean | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | none |

Every valid critic session ran on its configured model (the "actual" column of each SUMMARY.md). council.py ran with `SENPI_NO_FALLBACK=1` and `REFUSAL_FALLBACK_CHAIN` unset, so no fallback model could answer for a critic. Round 5 was the arbiter round that qubes-submission-council asks for after four rounds. Both of its critics asked for the same non-blocking changes, which were applied, and round 6 judged the exact title and body that are queued. The optional points of round 6 are answered in its RESPONSES.md and not applied.

## Models, from the transcripts and lane records

- Finding: Claude Opus 5.5 (EXP-U38; the mix as the EXP-U38-PR-TEXT item records it, because the finder's transcripts aren't on this host).
- Verification: Gemini 4 Neon and Gemini 4 Carbon (EXP-U38-ver).
- Patch and testing: Claude Fable 5.2 (EXP-U38-FABLE-PATCH, 549 of 549 turns).
- Code review: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (the configured models of the patch council; its SUMMARY.md files predate the actual-model column).
- Text: Claude Fable 5.2 (attempt 1: plan and first draft), Claude Fable 5.1 (attempt 2), Claude Opus 5.5 (attempts 4 and 5, the final wording). Attempt 3's 22 turns all ended in errors. Part of attempt 5 ran on the ai-gateway-anthropic route of the same Opus 5.5 model. No Gemini or GPT message is in this lane's transcripts (lanes4, `/srv/lanes/EXP-U38-FABLE-BODY/attempt-1/` to `attempt-4/` and `out.jsonl`).
- Text review: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Gemini 4 Carbon.

The brief asked for Claude Fable 5.2 to write the text. The writer gate found Fable 5.2 and 5.1 unavailable for attempts 4 and 5, so the final wording is Claude Opus 5.5's, and the body's `Models used:` line names all three writers.

## Not done, and follow-ups

- Nothing was posted, pushed, commented, mailed or published, nothing went to Matrix, and no subagent was started. No lab VM, build or job was started in any attempt, so there was nothing to remove.
- The orchestrator chooses between the two items for this PR (see above).
- council.py's Gemini 4 Carbon critic hit its 900-second limit in rounds 4 and 5 on this 65 KB body.
- `work/count_models.py` in this lane ignores its argument and always counts attempt 1.
