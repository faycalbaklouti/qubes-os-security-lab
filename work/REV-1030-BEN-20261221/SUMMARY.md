# REV-1030-BEN-20261221 summary

One top-level comment queued for QubesOS/qubes-core-admin#1030 that answers ben-grande's question (issuecomment-7913286141): GNU tar doesn't save the immutable flag, so _handle_dom0() chowns only fresh copies in a new directory, while the backup chown ran on the live home with the immutable original. Linked evidence: proof log B-2 lines 60-97 at tracker f9fb0954. No code change, no push.

Queue item: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/REV-1030-BEN-reply.json (kind comment, priority maintainer).
Body: /srv/qubes-lab/runs/completion-20261212/REV-1030-BEN-20261221/reply.final.md (sha256 c8447089e3c33f7706a63ac98fd498db3c3f03ae0cdccfb62080f938f208748e), byte for byte the round-3 cut text.

## Council
- COUNCIL/REV-1030-BEN-PLAN/round-1 (plan): GPT 6.3 Astra, clean, choice B (answer only the why), 7 non-blocking points all accepted (RESPONSES.md).
- COUNCIL/REV-1030-BEN-REPLY/round-2 (reply, cut + reader): GPT 6.3 Astra, clean; cuts 1-2 accepted, cut 3 partly rejected (kept the live home vs copies contrast); rewritten, so round 3.
- COUNCIL/REV-1030-BEN-REPLY/round-3 (reply, cut + reader): GPT 6.3 Astra, clean; 2 cuts accepted; final text = cut text.

## Style-check
0 failures, 0 warnings (style-check.txt). No WARN to answer.

## Models (from this lane's transcript and council records)
| Step | Model |
|---|---|
| question | ben-grande (a person) |
| code and log check, tar flag check | Claude Opus 5.5 (all assistant messages in this lane's transcript: claude-opus-5-5) |
| plan, reply draft and revisions | Claude Opus 5.5 |
| review | GPT 6.3 Astra (plan round 1; reply rounds 2 and 3, cut and reader; actual model gpt-6.3-astra per council SUMMARY) |
| final wording cuts | GPT 6.3 Astra (round 3, two cuts) |
| Gemini | none |
No refusal fallback answered in this lane.
