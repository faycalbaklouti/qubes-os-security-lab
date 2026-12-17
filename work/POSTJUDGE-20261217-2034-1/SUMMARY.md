# POSTJUDGE-20261217-2034-1

Judge: claude-opus-5-5 (this lane's transcript: 38 of 38 assistant messages before this file). Skills used: qubes-description-quality style-check, the JUDGE-QUEUE checks from the brief.

| Item | Decision | Reason | Style-check |
|---|---|---|---|
| RESUBMIT-V3-core-admin-1029-ben2-move-pr | post (draft PR) | ben-grande asked for this move in r4959664519. The earlier #1042 hold is settled by the orchestrator decision of 17 Dec 20:06Z, and the body now names the conflict. Council clean at every stage; the tree ef1bd7e4 is the shape-reviewed tree. | pr-body 0 FAIL 0 WARN; commit-msg 0/0 on both commits; shape 0 FAIL 1 WARN (size 49 non-test lines: moving the detach also moves the deferred-netvm write and drops the netvm guard in detach_network(), stated in the lane SUMMARY and the shape round context) |

## Notes
- body-final.md (e48bcfbf) differs from the council's cut-body-r3.md (16128a02) in one line only: the proof permalink moved from 9d61353 to ffac7296. ffac7296 only adds the three hold-fix rows to the models table. The item's planned_sha256 still lists 16128a02, so that field is stale; the verdict's body_sha256 is e48bcfbf.
- The fold uses role names (test-pvh, net-a) for the logs' unique names (e2e-r1029t-pvh, e2e-r1029t-fwa); the proof README explains the mapping.
- Both commits are unsigned; the item says the judge signs them without changing the tree.

## Steps and models (from the transcripts)
| Step | Model |
|---|---|
| request | ben-grande (r4959664519) |
| plan, change, unit tests, commit messages, proof README, PR text, hold fix for #1042 | anthropic/claude-opus-5-5 (lane RESUBMIT-V3-core-admin-1029, out.jsonl and attempt-2..4 on aws2; attempt-1 also Fable 5.1) |
| plan, patch, shape, hold-fix plan critique; cut-only prose rounds | openai/gpt-6.3-astra (council logs) |
| this judgement | anthropic/claude-opus-5-5 |

Saved outputs: style-*.txt in this dir.
