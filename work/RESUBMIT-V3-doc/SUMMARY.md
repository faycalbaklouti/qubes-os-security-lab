# RESUBMIT-V3-doc: summary (16 Dec 2026)

Both open qubes-doc PRs keep their code and get a new description; both are queued as `pr-keep` items for the pre-judge. Nothing was pushed or posted from this lane.

| PR | keep or rewrite | commits | diff before and after (against `main` 43dfee9c) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-doc#1787](https://github.com/QubesOS/qubes-doc/pull/1787) `[sec:low]` | keep the code, new body | 1, unchanged: `d7a88f06` (signed), tree `a2102025` | 2 insertions, 2 deletions; the same after | no unit tests in qubes-doc; Read the Docs check on the head: success; 14 Dec end-to-end runs on bare-metal Qubes OS 4.3.2 still hold (same tree); shape round (GPT 6.3 Astra): ship | republish `proof-for-publish/QubesOS__qubes-doc__1787-connecttcp-one-port/` (README header and disclosure line changed, logs unchanged) | `JUDGE-QUEUE/items/RESUBMIT-V3-doc-PR-1787.json` |
| [QubesOS/qubes-doc#1788](https://github.com/QubesOS/qubes-doc/pull/1788) `[sec:low]` | keep the code, new body | 1, unchanged: `714f8ec8` (signed), tree `3f3e1257` | 6 insertions, 2 deletions; the same after | no unit tests in qubes-doc; Read the Docs check on the head: success; 14 Dec restore runs with Qubes OS 4.3.2 backups still hold (same tree); shape round (GPT 6.3 Astra): ship | republish `proof-for-publish/QubesOS__qubes-doc__1788-extract-only-verified-parts/` (README header and disclosure line changed, logs unchanged) | `JUDGE-QUEUE/items/RESUBMIT-V3-doc-PR-1788.json` |

## Why keep

Both commits are the smallest change in the code that owns the problem: two policy lines on the firewall page, and the two places on the restore page that hand decrypted data to `gzip` and `tar`. Claude Fable 5.2 wrote both in its own checkout (lane RESUBMIT-CODE-doc, transcript `/srv/lanes/RESUBMIT-CODE-doc/out.jsonl` on aws2, 279 of 279 assistant records `claude-fable-5-2`). qubes-doc has no tests, so there is nothing to split into its own commit; each PR is one commit that builds with 0 warnings. The commit messages pass `style-check --kind commit-msg` and the trees pass `--kind shape`, both with 0 failures and 0 warnings. Details: `PR-*/DECISION.md`.

## Council records (all on the lab host under `COUNCIL/`)

| Item | Round | Critic | Result |
|---|---|---|---|
| `RESUBMIT-V3-doc-PR-1787` | 1, plan | GPT 6.3 Astra | 3 blocking points, all answered in `RESPONSES.md` (two accepted, one accepted in part with reasons); the plan was revised |
| `RESUBMIT-V3-doc-PR-1788` | 1, plan | GPT 6.3 Astra | 3 blocking points, all answered in `RESPONSES.md`; the plan was revised |
| `RESUBMIT-V3-doc-PR-1787-shape` | 1, shape on tree `a2102025` | GPT 6.3 Astra | clean, ship, 0 blocking (`TREE.txt`) |
| `RESUBMIT-V3-doc-PR-1788-shape` | 1, shape on tree `3f3e1257` | GPT 6.3 Astra | clean, ship, 0 blocking (`TREE.txt`) |
| `RESUBMIT-V3-doc-PR-1787-body` | 1 and 2, cut-only with reader test | GPT 6.3 Astra | both clean, lead restated; `body.md` is round 2's cut text byte for byte |
| `RESUBMIT-V3-doc-PR-1788-body` | 1 and 2, cut-only with reader test | GPT 6.3 Astra | both clean, lead restated; `body.md` is round 2's cut text byte for byte |

Round 2 of each prose council ran because I changed my own disclosure sentence after round 1 (the first had a semicolon and, for #1788, was too long). In #1788 round 1 cut "who can modify" from the grounds; I restored those three words (what the attacker controls) before round 2.

## The two bodies

- `PR-1787/body.md`: sha256 `c27818a2b0bbe91271f64d3050f90c10ac34ba7efab76364df6d25eea5a8ff8d`, 137 visible words, grounds and change visible, bold testing fold of five sentences, three plain folds with the decisive lines (page as written, with the change, normal use), disclosure last. No issue exists, so no `Fixes` line.
- `PR-1788/body.md`: sha256 `3577f187957a5864653e30521b0d79c51ebe73da4531e32747a137a35050a52a`, 185 visible words, the same layout with four plain folds (page as written, with the change, normal use, the summary lines of all 56 modified runs).
- Both link the proof page as `PROOF_URL`, which the publisher replaces. The fold log links point at the published commits `71b4844d` and `f54a159d`; the logs are unchanged, and the pipeline repoints them.
- The writer ran three times per PR. The first two drafts failed `style-check` on the security grounds (attacker, what they control, what was shown) or carried "This PR"; I tightened the fact sheets each time and kept the third draft, which passed. All drafts are kept as `PR-*/body-writer-attempt*.md`.

## style-check results and the answer to each WARN

| Text | Result | Answer |
|---|---|---|
| #1787 commit message | 0 failures, 0 warnings | |
| #1788 commit message | 0 failures, 0 warnings (one `[low]` INFO) | |
| #1787 branch (`--kind shape`) | 0 failures, 0 warnings | |
| #1788 branch (`--kind shape`) | 0 failures, 0 warnings | |
| #1787 body | 0 failures, 1 warning: W12, two possessives in "Example 3's `+445` rule now handles port 445 even below example 1's rule." | The sentence came from the cut round, reads clearly, and the cut-only rule allows me to restore facts, not to reword. |
| #1788 body | 0 failures, 0 warnings | |
| #1787 proof README (`--kind issue`) | 0 failures, 0 warnings | |
| #1788 proof README (`--kind issue`) | 0 failures, 0 warnings | |

The visible word counts (137 and 185) are above qubes-doc's usual bodies (median 14); `style-check` reports them as information only. A `sec` item has to carry its four grounds, and the plan round chose that over a one-line body.

## Models, step by step (from the transcripts and council records)

| Step | Model |
|---|---|
| finding | Claude Opus 5.5 (lane EXP-U28, RESUBMIT-ATTRIB/attribution.json) |
| verification | Claude Fable 5.2 (lane EXP-U28-ver; the end-to-end runs on the proof pages by lane RESUBMIT-CODE-doc, 14 Dec) |
| code | Claude Fable 5.2 (lane RESUBMIT-CODE-doc, 14 Dec), kept unchanged; the two #1787 lines were first written by Claude Opus 5.5 (EXP-U28) |
| kind judgement | `sec:low` by Claude Fable 5.2 (EXP-U28-ver), confirmed by Gemini 4 Neon; kept by Claude Opus 5.5 (this lane) and GPT 6.3 Astra (plan round) |
| review | earlier: Gemini 4 Neon (first heads), Claude Opus 5.5 (judge JQ-EXP-U28-DOC), GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (code councils of 14 Dec), GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (prose councils of 15 Dec on the replaced bodies); this lane: GPT 6.3 Astra (plan, shape and two prose rounds per PR) |
| text | Claude Opus 5.5: the bodies by `prose_writer.py` (clean context, MODEL.txt `claude-opus-5-5`); decisions, plans, fact sheets, push notes, the disclosure sentences, the two README edits, queue items and this summary by this lane |

This lane's transcript `/srv/lanes/RESUBMIT-V3-doc/out.jsonl` on aws2: 102 assistant records at 04:25Z, all Claude Opus 5.5 (46 on route `anthropic`, 56 on `ai-gateway-anthropic` after the retry engine moved the session at about 04:00Z). The writer gate had moved the lane off Fable at start (`family.note`). No Gemini or GPT model wrote any submitted line. The full per-step records are in each queue item's `models` field, from which the pipeline writes the table on the proof page.

## Open points for the judge

- The anonymous GitHub API quota was used up at 04:2xZ, so the last live read of comments and reviews is the snapshot of 04:07:35Z (both PRs open, nothing by anyone else); `git ls-remote` at the same time showed both heads and `main` unchanged. Please re-read the threads before posting.
- The disclosure sentences say "with nothing checked by hand", which matches the records: every step was done by AI models.

## Tracker notes (not submitted)

Nothing new from this lane. The earlier lane's notes still stand: wording nits on the firewall page, and the unconfirmed lead about steps 1 and 7 of the restore page (`RESUBMIT-CODE-doc/TRACKER-NOTES.md`).

## Cleanup

No VM, qube or lab was started; the end-to-end proofs of 14 Dec still hold for the unchanged trees. Scratch on aws2 stays under `/srv/lanes/RESUBMIT-V3-doc/work/` (shallow qubes-doc clone and copies of the proof folders, about 1 MB).
