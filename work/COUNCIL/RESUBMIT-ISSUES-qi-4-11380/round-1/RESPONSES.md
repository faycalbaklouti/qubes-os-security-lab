# Responses to round 1, RESUBMIT-ISSUES-qi-4-11380 (QubesOS/qubes-issues#11380)

Round 1 judged the first draft of 14 Dec, by Claude Opus 5.5. The text was revised on 14 Dec by Claude Opus 5.5 (20:45 UTC) and Claude Fable 5.2 (21:52 UTC), and on 15 Dec by Claude Opus 5.5, who writes these answers. Valid critiques: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon. Claude Fable 5.2 returned no review and isn't counted.

## Blocking points

GPT 6.3 Astra:
1. "The default policy asks the user before each call" and the prompt alternative. Fixed. The prompt alternative is gone. Step 2 writes the allow rule to `/etc/qubes/policy.d/30-test.policy`, which sorts before the default files. The summary says only that the default policy asks the user before a qube gets video from `sys-usb`, which matches the ask rules of `90-default-video-companion.policy` (L12-L14).
2. The test script's result line was shown as the output of step 3. Fixed. Actual states the result in prose and says that I ran the same call from a test script. The script's two result lines are in the fold, and the fold explains their labels.
3. No fold for the live comparison. Accepted: one fold with the two result lines, which have no lab qube names.

Gemini 4 Neon:
1. The prompt alternative and the `.policy` suffix. Fixed, see GPT point 1.
2. The harness line shown as step 3 output. Fixed, see GPT point 2.
3. The review list was filled in early. Fixed. It names the round-1 critics with state `ok` and `unknown` for the earlier review (attribution.json).

Gemini 4 Carbon:
1. The prompt alternative and the `.policy` suffix. Fixed.
2. Step 3 didn't produce the fenced output, and it would print the sender's message on stderr. The first part is fixed, see GPT point 2. The second isn't taken into the text: the test script read the sender's message from the journal of the sending qube (`t48.sh`, "sender messages"). So the body doesn't claim what step 3 prints on stderr.
3. Review list. Fixed, with Gemini 4 Carbon named.

## Non-blocking points

GPT 6.3 Astra:
- The summary implied a second camera. Accepted: "even when the receiving qube asks for a port the sender doesn't support", with `qvc.Webcam+dev-video1` as the example.
- RPM name and version, backticks, the `vivid` camera. Accepted. The release line names `qubes-video-companion-sender` 4.3.2-1. Step 1 gives `modprobe vivid n_devs=1 node_types=0x1`, the parameters the test used.
- Expected without an exit-status contract. Accepted: "The sender rejects the unsupported port and sends no video."
- First person for the test. Accepted.
- Title, priority, template. Kept.
- Confirm the reviewers. Done, see above.
- CHOICE B. Accepted.

Gemini 4 Neon:
- Heavy subject in sentence 1. Fixed.
- "this happens". Fixed: the sentence is gone.
- "sends the video of". Fixed: "streams `/dev/video0`".
- The sender as the subject in Actual. Fixed.
- Package name and version. Fixed.
- The QubesDB `connected-to` detail. Not added. It is a second effect that the steps don't show, and the PR carries it (D1.3, one example).
- The fragment and the untested scope. Fixed: "I tested ... with a `vivid` virtual camera, not with a physical webcam".
- Bare qube names. Fixed.
- CHOICE A. Not taken: one fold with the two result lines meets D3.7 and carries no lab qube names.

Gemini 4 Carbon:
- Sentence 1 subject and the multi-camera reading. Fixed.
- "sends the video of". Fixed.
- Step 1 assumptions, backticks, `vivid`. Fixed.
- The verbless fragment and the repeated release. Fixed in substance: one sentence says what I tested and where.
- Keep the decisions; spell out "unknown" in words. Kept the decisions. The form of the model line stays as the brief fixes it.
- CHOICE A. Not taken, as for Gemini 4 Neon.
