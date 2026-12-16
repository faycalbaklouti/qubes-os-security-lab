# FINDINGS-HELD-EVIDENCE-A2 notes

Moved lane: continues FINDINGS-HELD-EVIDENCE (stranded on lanes4 since about 19:59Z on 15 Dec). That lane left only
STATUS ("blocked: moved to FINDINGS-HELD-EVIDENCE-A2 ..."): no PLAN, NOTES, SUMMARY, council rounds or queue items.
Nothing to copy from it; nothing of it repeated.

skills loaded: qubes-description-quality, clear-human-communication, qubes-code-quality (read), qubes-submission-council 2026-12-16T18:50Z

Model: this session started on anthropic/claude-fable-5-1 (writer gate: Fable 5.2 -> Fable 5.1). Fable 5.1 declined the
first attempt (refusal-fallback note) while reading source lane reports; the work runs on anthropic/claude-opus-5-5,
which the brief allows where Fable declines. Every page here is written by anthropic/claude-opus-5-5.
Working context kept to summaries, verdict records, raw output logs and upstream source files (writer note); no
proof-of-concept code opened. No context compaction happened in this session.

## Timeline (UTC, 16 Dec)

- 18:30 read the brief, the stranded lane (STATUS only), table 3 of the coverage page, the source lanes' summaries,
  findings.json and verdicts (U6, U7, U7-ver, U8, U8-ver, U8-sub, U12, U12-ver).
- 18:35 found that all source lane folders are already mirrored in the tracker's work/ (scrubbed), that U8-05 already has
  a live proof (EXP-U53, 14 Dec) and that EXP-U40 reran U6-01 on bare metal (Debian 13, 14 Dec).
- 18:45 raw logs: U6-01 finder logs, U7-ver log and all U8 harness output are gone; the U7-02 raw logs and scripts were
  still on perf3bm in /root/e2e/EXP-U7 (copied, scrubbed). The upstream clones on the lab host are empty after its
  rebuild, so current main was checked through git ls-remote, raw.githubusercontent.com and two blobless clones on aws2.
- 18:50 tracker clone on aws2, BASE.txt 473d4fc8ec56a43ab8d028622c90b80958ff1b22.
- 19:00-19:15 wrote three proof folders, the notes page and the table 3 links; render_md --check and style-check.
- 19:23 council round 1 (clean), 19:35 round 2 (clean), 19:45 round 3 (clean, the last allowed round); each round's
  cuts and reader points answered in its RESPONSES.md.
- about 19:55 final checks: style-check 0 FAIL 0 WARN and render_md --check 0 errors on the four pages; docs.patch
  applies to tracker HEAD 85b9a0f0 with a temporary index; no lab identifier in docs.patch.

## Decisions

See PLAN.md. In short: proof folders only where raw output exists, the existing U8-05 proof reused, U8-03 and U8-06 as
notes sections, no advisory page, links into the work mirror only through work/README.md.

## Style-check WARN answers

The final texts have no FAIL and no WARN. Earlier WARNs (identifier density, possessives, a lead naming code, the long model
line) were fixed in the text, not left.
