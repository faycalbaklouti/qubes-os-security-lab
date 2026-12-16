# Round 1 responses (plan), mirage/mirage-net-xen#128 - author Claude Opus 5.5

## BLOCKING
1. Fold collapses runs (T4-T6 came from the #46 run): accepted. The fold keeps three labelled configurations (A stock, stopped in T4 by hand; B with shared-memory-ring#46; C with the patches), the command, and the line that T6 only inherits T5's missing response. Verified against netif-harness.log lines 6-39.
2. Five-row table (D1.3): accepted. The RX queue is the lead example (512 on a 256-slot ring); the other results are summarised in two short sentences by direction (values a client writes, values the backend writes); the full comparison stays on the proof page.
3. Lead sentence combines two directions and postpones the evidence limit: accepted. The body opens with the observed RX queue result in the harness, the next sentence says the harness mocks Xen and nothing ran in a unikernel. "Logged and dropped" is stated as what I expected, not as a contract.
4. Proof page: partly accepted. The pipeline writes the per-step model table into the proof page and repoints the links before the pre-judge (lane brief). The README's stock column lists T5/T6 values the stock run never reached; that is a tracker defect I can't edit (tracker is read-only for lanes), so it goes to the orchestrator as a follow-up in SUMMARY.md and the item notes, and the issue attributes T5/T6 to the #46 run.

## NON-BLOCKING
1. One cause permalink: accepted; the other pointers move to the proof page; the issue keeps "#46 alone doesn't change the RX count" and "memory exhaustion not shown".
2. Title "some peer ring values end listen" -> "some ring values stop Netif.listen": rejected. The title wasn't quoted, but changing it adds a timeline event on an untouched thread for a one-word gain; "end listen" is accurate. Tag kept.
3. Wording about repository norms: accepted in PLAN.md (precedent, not a rule).
4. Issue-first sentence short ("The patches are notes for discussion"): accepted.

Choice: B revised.
