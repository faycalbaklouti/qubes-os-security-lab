# QubesDB review, December 15, 2026

Hold both revisions. Neither head is suitable to keep unchanged. Neither
snapshot has a maintainer request, and the evidence does not establish
a security impact that would qualify for the exception to the submission
stop. Do not queue a reply, revision or keep decision.

| PR | Decision | Diff before and after | Tests reviewed, December 12 | Proof | Queue item |
|---|---|---|---|---|---|
| [88](PR-88/DECISION.md) | Rewrite required: separate storage accounting from vchan work already covered in part by PR 80 | +80/-11 unchanged | Value quota and normal use; queued replies untested live | [Evidence and limits](PR-88/FACTS.md) | None, held |
| [89](PR-89/DECISION.md) | Rewrite required: separate reconnect cleanup from unrelated memory changes | +581/-64 unchanged | Normal use only on hardware; mock reconnect failure in test source | [Evidence and limits](PR-89/FACTS.md) | None, held |

These are internal review records. No patch, public text, bundle, test
run, council round or final shape approval was produced. No branch was
changed. The saved PR JSON files matched the lab snapshot by SHA-256.
The local Git heads matched the snapshot and the proof commit prefixes.

The earlier Claude Opus 5.5 attempt collected the snapshots and records.
`openai/gpt-6.3-astra` reviewed the saved evidence and code and wrote
the decisions, facts and summary. This fallback is not an authorized
patch writer under the December 15 rule. The original patch writers
were not established by this review.
