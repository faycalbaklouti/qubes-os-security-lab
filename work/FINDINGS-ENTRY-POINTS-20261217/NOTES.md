# FINDINGS-ENTRY-POINTS-20261217 lane notes

model: claude-opus-5-5 (PI_MODEL, anthropic)
skills loaded: qubes-description-quality clear-human-communication qubes-code-quality qubes-submission-council 2026-12-17T21:50:46Z

## Progress (2026-12-17T23:08:30Z)
- docs.patch (12 files) interim copy on the lab host; council rounds 1 and 2 clean (GPT 6.3 Astra), RESPONSES.md written for both. Round 3 (the last allowed, MAX_ROUND=3) is held for the final text.
- Orchestrator decision of 22:50Z applied: FINDING-02 as bug:low with ver2's proof folder, Xen group from ENTRY-XEN-20261217-ver2, L1 as QubesOS/qubes-issues#11423.
- WAITING for ENTRY-GUI-AUDIO-20261217-ver (brief: up to 3 hours, deadline 02:04Z). Its session has been idle since 22:55:26Z: the last turn was an auto-retry on the Claude fallback that failed with 404 "Publisher model .../anthropic/models/claude-opus-5-5 was not found". run_lane_rpc.py is still alive, no STATUS or SUMMARY yet; its last successful Gemini 4 Neon message was about 21:53Z. A resume would let it finish. Partial logs exist in its scratch ver_logs/ (l1-ver.log, l1-ver-v2.log, l3-ver.log) but no verdicts, so this lane doesn't use them.

## Final (2026-12-18T00:01:20Z)
- GUI-AUDIO verifier: ENTRY-GUI-AUDIO-20261217-ver ended superseded (23:33Z); ENTRY-GUI-AUDIO-20261217-ver2 done 23:45Z; results on the page.
- Proof folder for FINDING-02: one folder (orchestrator's name), README from ENTRY-XEN-F02-WRITER-20261217, ver2's phase E script added; F02 writer's own folder and note must not be published.
- Council rounds 1-3 clean (GPT 6.3 Astra); round 3 on the prose part of the diff; RESPONSES.md in each round.
- Base re-checked and rebased twice; final base 4a3c427e4d398579d4036efb0cf6a2e31f7dd92f; git apply --check against it passes.
- Clone deleted after the copy; STATUS written last.
