# FINDINGS-EXP-U52-A2 plan (tracker write-up of the EXP-U52 audit)

Problem: the EXP-U52 audit of five community tools (RF Swift, qubes-terraform-poc, qubes-air with qubes-salt-config, qubes-task, Kali recipes) has no pages in the public tracker. Every finding, refuted claim and clean check goes in, with the verifier's and the cross-family review's verdicts over the finder's.

## Decisions

1. Security finding (direct calls to the relay's transport services). The cross-family review split it into two items with different ratings, in two repositories: qubes-salt-config gRPC (sec:mid) and qubes-air SSH (sec:low). Two advisory pages in advisories/04-community-projects/ (06-MEDIUM, 07-LOW), each pointing to the other for the shared cause.
   - Proof: reuse COMMUNITY-SEC-DRAFT's proof folder slchris__qubes-air__direct-transport-calls (Claude-written, council-clean, the one the queued issue texts link). Options: (a) a second proof folder of my own from the verifier's raw log: rejected, two public folders for one run; (b) copy the folder into docs.patch: works, but bypasses publish_and_push.py's index row and same-bytes check; (c) copy it unchanged into my proof-for-publish/ so docs_publish.py publishes it before docs.patch, or skips it when the judge already published it: chosen.
2. Non-security findings, refuted and downgraded claims, duplicates and clean checks: docs/audits/exp-u52-2026-12-14.md, with one proof folder per tested claim (RF Swift, terraform-poc, qubes-task, Kali template run) and one small folder for the derived policy-matrix summary. The Kali archive-key part reuses proofs/forum__19071__kali-archive-key (already published).
3. Not published: the finder's patches (written by a Gemini model, beyond the bug, unreviewed) and the raw policy matrix JSON (it lists other lanes' qube names on a shared machine; only a derived summary goes in).
4. Scrubbing: host names to <nested-lab-host> / <bare-metal-host>, work paths to <workdir>, per-run qube names to role names, internal audit IDs to plain words, one NUL byte to a line break; everything else byte for byte. Boot IDs kept, as in proofs/alex-schose__qubes-mcp__audit-runs.
5. Checks: render_md.py --check, style-check --kind issue on every new page, council prose rounds on docs.patch (author anthropic/claude-opus-5-5: every reply of this session is by Opus 5.5; the three Fable 5.1 attempts returned API errors).

## Decision record (after the prose council)

Options chosen as in the decisions above. Prose council rounds 1 to 3 ran on docs.patch and are all clean; the shipped patch is the round-3 artifact. The moved lane's council critiques were applied as well (round-1 RESPONSES.md).
