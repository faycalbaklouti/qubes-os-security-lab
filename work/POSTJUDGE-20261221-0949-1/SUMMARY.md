# POSTJUDGE-20261221-0949-1

| Item | Decision | Reason | Style check |
|---|---|---|---|
| XEN-QI-55-edit (edit of QubesOS/qubes-issues#11420) | hold | The body (sha256 eec3fa04...84bc) is not byte for byte the round-3 clean cut (5355810a...7e8): two lines changed after round 3 (the Advisory 67 permalink moved to f1890b5f, "(11 Nov)" dropped), council.py refused round 4, and no ORCHESTRATOR-DECISIONS.md names the item. The orchestrator should accept round 3 for this two-line change, naming the body sha256, or grant a new round, in R/XEN-QI-W-55/ORCHESTRATOR-DECISIONS.md. Every other check passes. | --kind issue --sec: 0 FAIL, 1 WARN |

WARN S6 (long sentence, line 92): this is the disclosure sentence, which the rule requires to be one sentence.

Verdict: R/JUDGE-QUEUE/verdicts/XEN-QI-55-edit.json. Style-check output: style-check.txt in this folder.

The earlier holds are both resolved. The parts of the live body that had been lost are back (hold 1). Advisory 67 at f1890b5f now shows every version fact the body states (hold 2).

## Models per step (from transcripts)

| Step | Model |
|---|---|
| Body edit and hold fixes (lane XEN-QI-W-55, out.jsonl and attempt-1..3 on aws2) | claude-opus-5-5 (anthropic and ai-gateway-anthropic routes), 435/435 assistant messages |
| Council round 2 (plan critic) and round 3 (cut and reader) | openai/gpt-6.3-astra |
| Fact sheet and priority | XEN-QI-PRIO-20261221 priority judge (the model isn't recorded in the fact sheet) |
| This verdict | anthropic/claude-opus-5-5 (all assistant messages in this lane's transcript) |

lanes4 doesn't resolve, but aws2 holds every attempt of the writer lane. No council round was re-run by this judge.
