# FINDINGS-EXP-U56 lane notes

model: anthropic/claude-opus-5-5 (writer gate switched from anthropic/claude-fable-5-2, see family.note on aws2)
skills loaded: qubes-description-quality qubes-code-quality clear-human-communication qubes-submission-council 2026-12-15T22:52:48Z

route change 2026-12-15T23:10:16Z: anthropic/claude-opus-5-5 failed; the retry engine moved this session to ai-gateway-anthropic/claude-opus-5-5 (same model, other route). skills loaded again: qubes-description-quality qubes-code-quality clear-human-communication qubes-submission-council 2026-12-15T23:10:16Z (still in context, no compaction)
route change 2026-12-16T00:00:54Z: back on anthropic/claude-opus-5-5 (retry engine). Turns between the two route notes ran on ai-gateway-anthropic/claude-opus-5-5 (same model). Skills still in context, no compaction.

## Work record

- Proof folders assembled on the lab host from EXP-U56 and EXP-U56-ver raw files with a scrub script (host name, boot IDs, lab paths, XTF domain prefix; three ledger labels), copied into the clone, staging removed.
- Facts rechecked against xen.git (release tags, line numbers, first releases, Fixes tags, commit dates), the transcripts (model counts and who ran each check) and the raw logs (excerpt lines verbatim).
- Council: prose rounds 1, 2 and 3 on the six pages as a diff, all clean (GPT 6.3 Astra cut and reader); RESPONSES.md in each round folder.
- The F01 queue item was held at 23:5xZ (new submissions paused), so its proof folder went into docs.patch unchanged (298 files, hashes compared).
- docs.patch built 2026-12-16T00:36:25Z: 761 new files, applies to BASE and to tracker head 0b6d415f71c9 (temporary-index checks).
- 2026-12-16T00:39:46Z: advisory renamed 77 -> 79 (77 taken at the tracker head, 78 in FINDINGS-EXP-11352-ORDER's patch); docs.patch rebuilt, sha256 c5f84c0d52e2..., applies to BASE and to head 0b6d415f71c9.
