# Responses, council RESUBMIT-V3-gui-daemon-2-PR-200, round 1 (plan)

Author: Claude Opus 5.5 (this lane's writer). Critic: GPT 6.3 Astra, verdict blocks submission (4 blocking points).

`git diff --shortstat origin/main` before and after this round: 1 file changed, 15 insertions(+), 7 deletions(-), unchanged (tree ef5f0f0a; only commit 2's message changed).

## Blocking

| # | Point | Outcome |
|---|---|---|
| 1 | Eligibility under C0.2 is unresolved | Rejected, with evidence. C0.2 governs which problems get new submissions. This PR was submitted on 11 Dec, and the user's rule of 16 Dec covers exactly this case: "we want all already submitted brought to the same standard, no pacing on that". The lane brief lists #200 to be prepared ("Prepare every listed PR"). Withdrawal stays the orchestrator's call and is named in DECISION.md. |
| 2 | The impact statement understates the dom0 memory effect | Accepted, fixed in PLAN.md and FACTS.md: "A qube can make its audio daemon in dom0 abort, or make it use more and more dom0 memory. No isolation break was shown." Kind stays `bug`, priority `mid` (orchestrator's tag). |
| 3 | Proof reuse lacks tree IDs and a permalink | Accepted, fixed in PLAN.md, DECISION.md and FACTS.md. The tested tree is `ef5f0f0a42de734ceec6790e2cba60d2136fb5d6` (first line of the proof README); this lane's branch has the same tree (`git rev-parse HEAD^{tree}`), on the same base `main` 4d8c2519 (unchanged on 16 Dec 06:41 UTC). The run installed RPMs built from that tree in a Qubes OS 4.3.2 dom0 on real hardware, with KSM off. The proof folder goes to the tracker as `proofs/QubesOS__qubes-gui-daemon__200-revision/`, linked as PROOF_URL until the publisher writes its permalink. |
| 4 | Evidence layout and disclosure | Accepted. The body has the bold Testing and verification spoiler first, then one plain fold per run with only its decisive lines (abort case, flood case, normal use), then the one-sentence disclosure; the models per step go on the proof page through the item's `models` field. |

## Non-blocking

| # | Point | Outcome |
|---|---|---|
| 1 | Keep both fixes in pacat-simple-vchan.c, reject A | Agreed, no change. |
| 2 | "Stream already corked" is logged for an absent stream | Rejected. It changes the tree that was proven, and the message stays true for what the code does: the request is stored as corked, the same path the existing comment describes for a stream that isn't connected yet. The 15 Dec council of w2b (Gemini 4 Neon) preferred keeping the existing line too. |
| 3 | Rename the helper's `b` to `cork` | Rejected. `b` is libpulse's own name for this parameter (`pa_stream_cork(pa_stream *s, int b, ...)`), and renaming changes the proven tree. |
| 4 | Keep sys-audio and the audio-server reconnect untested and distinct from agent restart | Accepted, in FACTS.md (limits). |
| 5 | "Every pa_stream_cork() leaks" contradicts the NULL return | Accepted: commit 2 now says "each successful call leaks one operation"; FACTS.md says the same. |
| 6 | The logging trade-off claims more than measured | Accepted: FACTS.md says "The daemon still logs each command; this change doesn't address that." |
| 7 | Commit 1's first sentence | Partly accepted: the sentence was split in two (style-check now 0 warnings); the order of events stays, because the reader needs the free before the late command. |
| 8 | Title | Kept `pulse: avoid abort and leak on cork commands [bug:mid]`: "abort" and "leak" are what the two commits fix; the issue reference to #11330 is dropped. |
