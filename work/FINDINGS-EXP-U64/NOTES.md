# FINDINGS-EXP-U64 lane notes (attempt 2)

skills loaded: qubes-description-quality clear-human-communication qubes-code-quality qubes-submission-council (+ security-writing.md, PROOF-RULES, CLARITY-RULES) 2026-12-16T02:38:38Z
model: anthropic/claude-opus-5-5 (PI_MODEL; writer gate fell back from Fable 5.2, see family.note)
- 2026-12-16T03:38:29Z sources re-read (finder EXP-U64, verifier EXP-U64-ver, F02 writer lanes and their council records, JUDGE-QUEUE, submissions.md, GITHUB-SNAPSHOT); every number on the pages checked against the raw logs.
- proof folders built with build_proofs.py (mechanical copy and scrub; probe and harness sources copied by path, not read into the writing context).
- pages: advisory 04-community-projects/05-LOW-seabios-cbfs-payloads-run-unmeasured.md, docs/audits/exp-u64-2026-12-15.md, five proof READMEs.
- render_md --check and style-check --kind issue: 0/0 on all seven pages (first pass: KSM FAIL on six pages and 11 WARNs, all fixed in the text).
- council round 1 (prose, cut + reader, GPT 6.3 Astra): clean; 53 cuts applied (apply_cuts.py), repairs and reader points answered in round-1/RESPONSES.md.
- docs.patch applies with git apply --check at BASE (179 files); --whitespace=error-all refuses the byte-exact serial logs, so apply without --whitespace=fix.
- council round 2 started on the final text.
- 2026-12-16T04:01:13Z council rounds 2 and 3 clean; round-3 cuts: 18 accepted, 12 rejected (round-3/RESPONSES.md); final pages 0/0 on style-check and render check; docs.patch applies at base 538c83c0 and head 3a02e26b; session moved to ai-gateway-anthropic/claude-opus-5-5 after a provider error before delivery.
