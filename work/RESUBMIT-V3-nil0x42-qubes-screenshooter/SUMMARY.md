# RESUBMIT-V3-nil0x42-qubes-screenshooter: summary

| PR | keep or rewrite | commits | diff before and after (vs master) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [nil0x42/qubes-screenshooter#4](https://github.com/nil0x42/qubes-screenshooter/pull/4) `[bug:low]` | rewrite: same behaviour, every line written again (DEEP-ATTRIB: original author unknown) | 1 (`ef322ba8`, tree `ad49022d`); no tests or CI in the repository, so no test commit | 19+/3- before, 15+/3- after | live, bare-metal Qubes OS 4.3.2: 3 dom0 states x stock/patched/reverted, all as expected, dom0 restored; stub run, 5 cases x 2 scripts | `proof-for-publish/nil0x42__qubes-screenshooter__unstripped-send-v3/` (README by Claude Opus 5.5) | `JUDGE-QUEUE/items/RESUBMIT-V3-nil0x42-qubes-screenshooter-PR-4.json` (`pr-revision`) |

## What changed against the PR head

- chosen-vm has no one-caller `fail` sub. Its one failure is handled inline (council round 1, C3.2).
- The `mogrify` calls keep upstream's string form. Only their result is checked now (C3.3).
- The commit message says which failure leaves which information (council round 2).
- Title: `Don't send the screenshot if stripping fails [bug:low]`, the commit subject plus the tag.
- Body: written by prose_writer.py from FACTS.md. Cut-only round clean, with a bold testing fold and one decisive-lines fold. It ends `Related to #3` and the disclosure sentence.

## Council record

| round | kind | critic | result |
|---|---|---|---|
| PR-4 round 1 | plan | GPT 6.3 Astra | blocking (5), all answered |
| PR-4 round 2 | patch | GPT 6.3 Astra | blocking (1), fixed |
| PR-4 round 3 | shape | GPT 6.3 Astra | ship, tree `ad49022d93328e2426992120641046ba321e015f` |
| PR-4-body round 1 | prose (cuts + reader) | GPT 6.3 Astra | clean |

## Models (from this lane's transcript: 81 of 81 assistant messages anthropic/claude-opus-5-5)

| step | model |
|---|---|
| finding | unknown (attribution.json) |
| verification | earlier: Claude Fable 5.2 and Gemini 4 Carbon (advisory 56 review). This lane: Claude Opus 5.5 (live and stub runs) |
| code | Claude Opus 5.5 (this lane) |
| review | earlier: unknown. This lane: GPT 6.3 Astra (plan, patch, shape, prose) |
| text | Claude Opus 5.5 (prose_writer.py and this lane's edits), cuts by GPT 6.3 Astra |
| kind judgement | Claude Opus 5.5 (K1a-sub 12 Dec; kept here) |
| proof README, harness | Claude Opus 5.5 (this lane) |

## WARNs

- PR body, lead: the first sentence names `mogrify`. Kept: it's the command whose failure the sentence describes.
- Proof README: the title WARN (component prefix) doesn't apply to a proof page. W11 on one line: two file names in a parenthesis, kept so readers find the files.

## Notes for the judge

- The live run ran on perf2bm under its LOCK (SWAP.log START, NOTE and END). Attempt 1 stopped before any change because dom0 lacks `libgs`. Attempt 2 passed, rpm -qa and /opt were identical afterwards, and the test qube was removed. No VM or qube of this lane is left.
- The desktop captures show other lanes' windows on the shared display. The body embeds no screenshots for that reason. The proof page shows them with that caveat.
- Only one merged PR by another author exists in this repository (#2), so prose_writer.py had one example instead of three.
- Before the push, check that the PR head is still `4f7b1153` and master is still `8ac06ad` (push.md).
