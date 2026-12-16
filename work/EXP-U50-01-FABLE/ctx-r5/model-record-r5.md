# Model record behind the comment's disclosure line (from the lanes' transcripts, model of each assistant message)

| Step | Models | Source |
| --- | --- | --- |
| Finding, Xfce | Claude Opus 5.5 (368 of 368 assistant messages) | finder lane transcript |
| Finding, KDE | Claude Opus 5.5 (240 of 240) | KDE finder lane transcript |
| Verification, Xfce and KDE | Gemini 4 Neon and Gemini 4 Carbon (Carbon was the refusal fallback that ran the live checks); one Claude Opus 5.5 retry turn declined with no tool call and did no work | verifier lane transcripts |
| Design analysis (options G and P, the blocking read in qubes-guid) | Claude Fable 5.2 (round-3 plan; first read of the blocking read path, attempt 2 messages 39-103), Claude Opus 5.5 (plans of rounds 1, 2, 4 and 5; attempt 2 messages 143-152) | this lane's attempts 1, 2, 8, 10 |
| Tests | Claude Opus 5.5 (run 1 harness on bare metal, run 2 harness and runs), GPT 6.3 Astra (stopped the hung run 1; its exit trap saved the partial data and cleaned up) | attempts 8, 9, 10 |
| Text (comment, proof README) | Claude Opus 5.5 (direct and ai-gateway routes); the writer gate found no Fable model | attempts 10 and 11 |
| Review (council critics) | round 2: GPT 6.3 Astra, Gemini 4 Neon; round 3: Claude Opus 5.5 (on the Fable 5.2 plan), Gemini 4 Carbon; round 4: GPT 6.3 Astra, Gemini 4 Neon; round 5: this round's critic (one of GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon) | council SUMMARY.md files |

Not credited: Claude Fable 5.1 (attempt 5, read-only calls), GPT 6.3 Astra's record keeping in attempt 2, the prototype of option G (not submitted, not cited).

TRACKER_SHA in the proof link is a placeholder: the judge publishes the proof folder in the tracker first and replaces it with that commit, so the link is a permanent permalink.
