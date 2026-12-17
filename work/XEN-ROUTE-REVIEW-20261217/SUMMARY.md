# XEN-ROUTE-REVIEW-20261217 summary

All four Xen security reports now carry text that a model of another family reviewed after the route change. Each goes to security@xenproject.org alone, with no Cc, and says near the top that there is no embargo and that the tracker, the finding and its proof page are public. GPT 6.3 Astra was the critic in every round (cut pass and reader test), and every round ended `RESULT: clean`. The four queue items now point at exactly the reviewed bytes.

## Result

| item | bytes changed since its last prose round | route-review council folder | critic | result | new sha256 |
|---|---|---|---|---|---|
| EXP-U39-XEN-FABLE-mail-02 | Header: the To line (xen-devel) and the Cc line became `To: security@xenproject.org`. Body: one two-line paragraph after the proof link. Against hold-fix round 2: 5,943 to 5,811 bytes (2 lines, 268 bytes out; 4 lines, 136 bytes in) | `COUNCIL/EXP-U39-XEN-FABLE-mail-02-route`, rounds 1 and 2 | GPT 6.3 Astra (`openai/gpt-6.3-astra`) | clean in both rounds; the round-1 cut was not taken, and round 2 had no edits | `e6434eeaf1541eae4649c40975f4e89e3857a7ae6db14c2e43796b348d9b7293` |
| EXP-U39-XEN-FABLE-mail-08 | Header as for mail-02. Body: PROOF_URL became the permalink (the publisher's fill, before the route change) and one two-line paragraph follows it. Against round 4: 5,754 to 5,768 bytes (3 lines, 278 bytes out; 5 lines, 292 bytes in) | `COUNCIL/EXP-U39-XEN-FABLE-mail-08-route`, round 1 | GPT 6.3 Astra (`openai/gpt-6.3-astra`) | clean; 1 cut taken | `b535f2ed98db57ff143c7cfdced9e2ae93bf31e2f2c5a3814d767fedfdb2203f` |
| EXP-U39-XEN-FABLE-mail-09 | Header as for mail-02. Body: one two-line paragraph after PROOF_URL. Against round 10: 5,566 to 5,428 bytes (2 lines, 268 bytes out; 4 lines, 130 bytes in) | `COUNCIL/EXP-U39-XEN-FABLE-mail-09-route`, round 1 | GPT 6.3 Astra (`openai/gpt-6.3-astra`) | clean; 2 cuts taken | `57107a1fa11e6916e61977b2f17da14cc271cafda05394c463218cc1433e3ea7` |
| EXP-U56-F01-WRITER-A2 | Header: To xen-devel and the six Cc lines became `To: security@xenproject.org`. Body: the public-status paragraph has new first sentences and moved, with its link, from after the fourth body paragraph to right after the first (PROOF_URL was filled before). Against round 4: 9,757 to 9,642 bytes (13 lines, 482 bytes out; 7 lines, 367 bytes in) | `COUNCIL/EXP-U56-F01-WRITER-A2-route`, round 1 | GPT 6.3 Astra (`openai/gpt-6.3-astra`) | clean; 1 cut taken | `7169aadf6c46bd4040db3d177b6ac272216365b626d28a94e4df95977df3222f` |

`COUNCIL` is /srv/qubes-lab/runs/completion-20261212/COUNCIL (the same folders are under /srv/lanes/council on aws2). The diff of each mail against its last prose round is in `diffs/diff-<mail>-vs-last-prose-round.txt` in this lane dir. Each holds only the header block and the route sentences, plus the earlier PROOF_URL fill for mail-08 and U56.

The route sentences now read:
- mail-02 and mail-08: "There is no embargo. My GitHub tracker is already public, including this finding and the proof page above."
- mail-09: "There is no embargo. My GitHub tracker is already public, including this finding and the proof page."
- U56: "There is no embargo. I've published the finding, its proof and the rest of my audit in a public GitHub repository." The paragraph's next sentence ("The proof page has the tests, run scripts, logs and steps to reproduce:") and the link are unchanged.

## What was done

- Writers of the route sentences. In the transcripts on aws2, every assistant message of the route-change sessions is `anthropic/claude-opus-5-5`: EXP-U39-XEN-FABLE from 01:56:57 to 02:17:18 UTC (mail-02 and mail-08) and EXP-U56-F01-WRITER-A2 from 01:55:46 to 02:12:33 UTC. That includes every message whose tool call wrote "There is no embargo". So GPT 6.3 Astra (OpenAI) is another family for all four. council.py counts a critique only when every assistant message of the critic session came from the assigned model.
- Mail-09 route change (step 1). Claude Opus 5.5, in this lane, replaced the To and Cc lines with `To: security@xenproject.org` and inserted the sibling paragraph of mail-02 and mail-08 right after PROOF_URL (PLAN-route.md, option A). Nothing else changed before the review.
- Review rounds (step 2). Each round ran `council.py --kind mail --repo xen-project/xen --author anthropic/claude-opus-5-5` on the full mail as it would be sent. It used a context file (the decision, what changed since the last prose round, the decisions to leave alone) and the diff against the last prose round. Every point is answered in the round's RESPONSES.md, with copies in `responses/`.
  - mail-02 round 1: the cut "My whole tracker repository on GitHub" to "The entire repository" was not taken. It names no owner and uses another word than the sentence before the link ("public in my tracker"), so a Xen reader could take it for another repository (W9). The revision uses "My GitHub tracker", the shortening the same critic made for the same phrase in mail-08 and mail-09. Round 2 judged that revision: NO EDITS, the reader restated the lead, clean.
  - mail-08 round 1 took "My GitHub tracker". mail-09 round 1 took "My GitHub tracker" and dropped "above", since the link stands right before the sentence. U56 round 1 dropped "already" from "I've already published".
  - The final file of each item is its last round's cut text, which is the text that round's reader read (byte-identical). For mail-02 that is also the round-2 input.
  - Sentences the readers said they skimmed were kept. The route sentences are what the decision requires. The others lie outside the route change, passed the earlier prose rounds and carry facts (affected releases, test limits, the disclosure), and the decision allows no other change after the last prose round.
- Style check (step 3). `style-check --kind mail --repo xen-project/xen` (with `--title` for the three U39 subjects; without it for U56, whose Xen-style subject has no tag by plan decision) gives 0 failures on all four. Outputs are in `stylecheck/`. The warnings are the same as before the route change, and none is on a new sentence:
  - S6 on the one-line "Models used:" line, in all four. The disclosure rule keeps that line in one physical line.
  - S11 twice in mail-08, on the quoted "(XEN)" console lines. Those lines are verbatim Xen output and can't be reworded.
  - INFO only: U56 line 13, W3 "has the tests", is in the proof-page sentence that round 4 judged; "has" means "holds" there.
- Queue items (step 3), updated in place at 02:48 UTC by `apply_route_review.py`. Before writing, it checked that each item and planned file still had the bytes this lane reviewed. Changes in each item:
  - `mail_sha256` set to the final bytes.
  - One new first sentence in `notes`, naming the route-review council folder and GPT 6.3 Astra.
  - A new `route_review` record: writer, rounds, critic, answers, diff, style check, and the sha256 before and after.
  - The stale "no new round" sentences in `council` and `route_change.council` now point to the review. `models` (or `model_record` for U56) names the critic.
  - Mail-09 also: `target`, the recipients part of `notes` (To security@xenproject.org, no Cc, with the decision as source; the old route-conflict paragraph is replaced because the decision settles it), and a `route_change` record like the siblings'.
  - U56 also: `text_sha256`, `council_last_round` (`EXP-U56-F01-WRITER-A2-route round 1`), `council_last_artifact_matches_text` (true), `council.route_review` and `updated`.
  - The items as they were are in `items-before/`, the new ones in `items-after/`. The previous mail bytes are kept next to each planned file as `<file>.prev-20261217-route-review` (mail-09: `.prev-20261217-route`, the round-10 text).
- Models used lines: unchanged in all four mails. Each already names Claude Opus 5.5 as the writer of the text and GPT 6.3 Astra among the reviewers, so it covers this change and its review.

## For the orchestrator and the mail judges

- U56 is claimed by JQ-MAIL-XEN-U56-R (`claimed/EXP-U56-F01-WRITER-A2/by-JQ-MAIL-XEN-U56-R`, 02:23:47 UTC). Its session was still alive on aws2 at 02:51 UTC, with its transcript idle since 02:31:46 UTC and no verdict written. Its 02:25 UTC search found no cross-family review of the route sentences, which its brief makes a hold reason. That review now exists (`COUNCIL/EXP-U56-F01-WRITER-A2-route` round 1), and the planned file changed from `61b37e65...` to `7169aadf...`. A verdict from that session that names `61b37e65...` judges bytes that are no longer planned.
- Mail-02 and mail-08 are still claimed by JQ-MAIL-XEN-U39-R (`claimed/<id>/owner`: "JQ-MAIL-XEN-U39-R mail judge 2026-12-15T23:1xZ"). A new judge's mkdir claim fails until that claim is released.
- Mail-09 still has the PROOF_URL placeholder. Its notes ask the publisher to publish `EXP-U39-09-COUNCIL/proof-for-publish/xenproject__xen__msix-stale-entry-after-forced-detach/` first. "Including this finding and the proof page" is true for the new folder only after that publish. The tracker already holds the earlier write-up of the finding (commit 56dd9748f, 16 Dec).
- U56's item field `proof` names tracker commit 73055c0256e9, and the mail links 30df593d4b56. Both commits are in origin/main, and `proofs/xen__x86-fred-eretu-event-leak/README.md` is the same at both (`git diff --quiet`), so the link in the mail is fine. I didn't change it.
- `verdicts/EXP-U39-XEN-FABLE-mail-02.json` is still the hold verdict of 2026-12-16T03:20:08Z by JQ-MAIL-XEN-U39-R (the 15 Dec pause), for sha256 `23d8f4ebb2b2...`. It names bytes that are no longer planned, so the next judge of mail-02 writes a new one.
- This lane sent nothing, posted nothing and started no VMs, builds or subagents.

## Models by step

| step | model |
|---|---|
| survey, transcript checks, mail-09 route change, PLAN-route.md, round contexts, all RESPONSES.md, the mail-02 revision, the item updates, NOTES.md and this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`): all 69 assistant messages of this lane's transcript from 02:21 to 02:50 UTC, checked at 02:51 UTC (claude-opus-5-5) |
| council critic in all five rounds (cut pass and reader test) | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| first version of the route sentences in mail-02 and mail-08 | Claude Opus 5.5 (lane EXP-U39-XEN-FABLE) |
| route sentences in U56 | Claude Opus 5.5 (lane EXP-U56-F01-WRITER-A2) |

No Gemini or Fable model took part in this lane.

## Files in this lane dir

- `PLAN-route.md`, `NOTES.md`, this `SUMMARY.md`, `STATUS`
- `ctx/`: the round contexts (the round-1 version of mail-02's is in its council round-1/inputs)
- `diffs/`: each final mail against its last prose round
- `responses/`: copies of every round's RESPONSES.md
- `stylecheck/`: the style-check output for each final mail
- `final/`: the reviewed bytes, equal to the planned files
- `items-before/`, `items-after/`: the queue items before and after the update
- `logs/`, `run-route-councils.sh`, `apply_route_review.py`, `apply-plan.json`: council logs and the scripts that ran them and applied the update
