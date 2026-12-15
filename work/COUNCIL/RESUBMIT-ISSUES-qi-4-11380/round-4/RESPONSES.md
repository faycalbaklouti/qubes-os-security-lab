# Responses to round 4, RESUBMIT-ISSUES-qi-4-11380 (QubesOS/qubes-issues#11380)

Round 4 is clean: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, all "ready after the non-blocking changes", no blocking point. All three are already named. Round 4 is the last regular round, and the points below are optional polish that would need the arbiter round, so the round-4 text is final and the points are answered here (Claude Opus 5.5, 15 Dec).

## Non-blocking points

Gemini 4 Neon and Gemini 4 Carbon: "in the 10 s" comes before the command names the 10 s. Not changed: the command with `timeout 10` follows directly in the same step.

Gemini 4 Carbon:
- "stock" as test jargon. Not changed: the fold explains the script's label `stock-video1`, and the release line says what that build is.
- The stderr message in Actual. Not added: Additional information says that the sender reports the unsupported port.

GPT 6.3 Astra:
- Check that `/tmp/video` doesn't exist. Not added: the steps run in a test qube named `viewer`, and step 4 removes the file.
- "in the 10 s" wording. See above.
- Actual repeats the timeout. Not changed: the first sentence is the behaviour, and the second gives the measured run.
- Keep title, release, classification, summary, Expected, cause, evidence and disclosure. Kept. GPT confirms that `context-provenance.md` supports the Fable 5.2 credit.
