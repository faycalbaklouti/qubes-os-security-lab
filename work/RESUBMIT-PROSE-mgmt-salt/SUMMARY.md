# RESUBMIT-PROSE-mgmt-salt

| PR | Written or skipped | Council result | Model line |
|---|---|---|---|
| QubesOS/qubes-mgmt-salt#50 | Written, held out of the queue. The title keeps `[sec:mid]`. | Round 3 cleared v6. Round 4 has no verdict for v7. | Models used: finding by Gemini 4 Carbon, verification by Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Neon, patch by Claude Fable 5.2 (commit message edited by Claude Opus 5.5), review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5. |

At 15:33 UTC on 15 December 2026, the round 4 process launched at 14:55 was still alive. All three workers had been waiting for capacity. The host had 32 slots in use when checked, and resubmissions require fewer than 30 active critics. The 900-second limit applies to each critique only after it gets a slot. There was no round 4 result on the lab host.

The body in `PR-50/body.md` and the round 4 input both have SHA-256 `9e85841dcfaa52bb75bc98c76dbaed9dd5e7f379a7950536a2746595f84dbb25`. The text changed after round 3 to distinguish what the cleanup reports from what actually happened. Round 3 cannot approve those changes. The existing `pr-revision` item `RESUBMIT-CODE-mgmt-salt-50.json` has no body attached. Nothing was posted.

`PR-50/COUNCIL.md` gives both paths. The first three rounds have answers. Check the existing round 4 before starting any other run. Answer its points, then attach the body, council path and model sources only if the final result is clean for this exact body. Do not use the local queue helper's predicted round 4 reviewer list. Read the actual results and distinguish the text author from the status work below.

`PR-50/style-check.txt` reports exit 0, no failures and one warning. The required attribution is one sentence, so it triggers S6. The six trace groups retain the original output, including Salt's colour codes. Future captures could turn colour off at the source. The [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5b975265dd8b6c08228866fd1c49bdb42ac7dc2e/proofs/QubesOS__qubes-mgmt-salt__50/README.md) contains the code lane's evidence. This prose lane ran no new live tests.

The earlier steps come from `RESUBMIT-ATTRIB/attribution.json`, the code lane's `FACTS.md` and `SUMMARY.md`, and the council records. Claude Opus 5.5 wrote the plan, PR text and responses through round 3 and ran the style check, using both the direct and ai-gateway-anthropic routes. GPT 6.3 Astra and Gemini 4 Neon returned reviews in rounds 1–3. Gemini 4 Carbon returned a review in round 2 and timed out in rounds 1 and 3. After the fallback, openai/gpt-6.3-astra checked the process, hashes, transcript and queue and wrote the internal handoff records. It did not change the PR body.

The lane notes record a reflection fork at 13:29–13:34 UTC that wrote competing drafts and started a second plan review. The writer replaced those files and the plan review record. The fork did not queue a submission.
