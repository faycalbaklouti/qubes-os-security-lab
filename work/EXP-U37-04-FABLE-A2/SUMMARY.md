# EXP-U37-04-FABLE-A2 summary

Blocked: Claude's cyber safeguards stopped this lane at 22:05:49 UTC on 15 Dec, so nothing for submission was written. The writer note says to stop at that point, and this lane did.

## What was done

This lane took over from EXP-U37-04-FABLE, which got stuck on lanes4. It read that lane's work and the evidence. The stranded lane had finished one council round on its plan (COUNCIL/EXP-U37-04-FABLE/round-1). Both critics wanted a private mail to the security contact that describes the fix in words. They raised seven points that must be fixed first: how exact the evidence is, the bypass claim, what changed since #1481, the condition the fix must meet, the publication status, and the mail structure. There is no RESPONSES.md, no text, no planned file and no proof README yet.

The kind review (EXP-U37-04-KIND/KIND.md) keeps the finding as security, so the "not security" stop does not apply.

## Where it stopped

The next step was to go through the verifier's evidence before answering the round-1 points. The provider flagged that turn ("Cyber safeguards flagged this message"). The refusal fallback tried three more times (22:07, 22:12 and 22:32 UTC) and every model declined. The chain has only Claude routes (anthropic/claude-opus-5-5, ai-gateway-anthropic/claude-opus-5-5), because Gemini and GPT may not write submitted text.

## Not done

- PLAN.md for this lane, RESPONSES.md for the 7 round-1 points, and later council rounds.
- The mail text for the security contact named in freedomofpress/securedrop-workstation SECURITY.md.
- The full duplicate search right before writing. A quick check here: tracker docs/submissions.md has no entry on composite USB devices or usb-attach, and the JUDGE-QUEUE has only the earlier held item.
- The proof README for proof-for-publish/freedomofpress__securedrop-workstation__usb-attach-composite-keyboard/ in the stranded lane.
- Queue item EXP-U37-04-FABLE-A2.json: not written.

The earlier item JUDGE-QUEUE/items/EXP-U37-ver-sdw-usb-composite-keyboard.json and its held note are NOT superseded, because nothing replaces them yet.

## Suggested next step for the orchestrator

Rerun the writing step once Fable 5.2 or Fable 5.1 answers through the writer gate. Give the writer only facts-level input (the verifier's verdict and the round-1 points), not the raw evidence files, since the flagged turn was the one that went through those. If Claude keeps declining, the item needs the user's decision, because no other family may write submitted text.

## Model record (from out.jsonl, model of each assistant message)

| Step | Model |
|---|---|
| Orientation, reading evidence and council record | anthropic/claude-opus-5-5 (14 of 14 assistant messages) |
| Flagged evidence turn, 22:05:49Z | anthropic/claude-opus-5-5 (declined by safeguards) |
| Fallback retries 22:07, 22:12, 22:32Z | Claude routes only, all declined |
| Finding, verification, text, patch, tests | none in this lane |

## Style check

No text was written, so the style check was not run.

## Cleanup

No VM, qube, lab job or monitor was started. Scratch is only under /srv/lanes/EXP-U37-04-FABLE-A2/tmp on aws2.
