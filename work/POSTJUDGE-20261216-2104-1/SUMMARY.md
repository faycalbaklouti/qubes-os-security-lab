# POSTJUDGE-20261216-2104-1

| item | decision | reason | style-check |
|---|---|---|---|
| PERF-855-BEN-comment-855 (comment, QubesOS/qubes-core-admin#855, priority maintainer) | post | Answers every point of ben-grande's 16 Dec 18:31Z comment: a proposal that avoids caching XMLDesc, why the TODO's libvirt events don't exist on Xen, his four commits kept separate, tests, benchmarks and the method. Every number is on the published proof page (tracker 6c76567). The text is the clean council cut byte for byte, with only the permalink filled in. | comment: 0 FAIL, 2 WARN (W12 "the TODO's": the TODO is a thing, acceptable; S6: the disclosure must be one sentence) |

Verdict: JUDGE-QUEUE/verdicts/PERF-855-BEN-comment-855.json, body sha256 9557e1fa55fb33ec4d62ad52e768836079fffcf0d72385205c2b7dc7f83d440e, target open, last other activity 2026-12-16T18:31:12Z.

Notes
- The item's notes ask to add a sentence linking the draft PR if PERF-855-BEN-draft-pr opens first. The executor posts exact bytes, so this verdict approves the text without that sentence; at the final read the draft PR was not open (no cross-reference on #855's timeline).
- The xenstore figure "0.75-1 ms per qube" comes from the per-qube medians in results/baseline-micro.json (0.72-0.99, one Windows qube at 0.56); the README's prose gives 0.95 ms. Close enough not to mislead (the point is that xenstore is slower than 0.15 ms XMLDesc); no hold.
- The bundle could not be checked here without the base commit; it is judged with PERF-855-BEN-draft-pr, not part of this comment.

## Models per step (from transcripts)
| step | model |
|---|---|
| finding, measurements, prototype code, tests, proof README, comment text (lane PERF-855-BEN, /srv/lanes/PERF-855-BEN/out.jsonl on aws2) | Claude Fable 5.1 (claude-fable-5-1, 1173 of 1173 assistant messages) |
| plan, patch, shape and reply critiques (COUNCIL/PERF-855-BEN rounds 1-3, PERF-855-BEN-comment round 1) | GPT 6.3 Astra (openai/gpt-6.3-astra) |
| this judgement | Claude Opus 5.5 (claude-opus-5-5) |

No mail items in this batch. No council round was re-run.
