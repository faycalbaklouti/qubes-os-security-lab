# RESUBMIT-PROSE-core-admin-w2b: lane notes

skills loaded: qubes-description-quality qubes-code-quality clear-human-communication qubes-submission-council qubes-maintainer-review 2026-12-15T13:50:00Z
guide read: qubes-core-admin 2026-12-15T13:50:00Z (references/repos/qubes-core-admin.md; family guide not needed for prose)
session model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5, PI_PROVIDER=anthropic; family.note: the writer gate moved this lane from anthropic/claude-fable-5-2 to anthropic/claude-opus-5-5 at 2026-12-15T13:37:31Z because Fable was unavailable; out.jsonl: every assistant message so far claude-opus-5-5). Per the 15 Dec rule the text and council --author are Claude Opus 5.5.
hosts: this agent runs on <lab-host> (boot_id f5499e3c-8777-430a-b19c-e05bdad32330); council.py runs on aws2 (qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636); artifacts are passed as aws: paths on the lab host.

## Inputs read (15 Dec, 13:38-13:55 UTC)

- Code lane RESUBMIT-CODE-core-admin-w2b: STATUS done; SUMMARY.md; PR-1014..PR-1018 DECISION.md, FACTS.md, push.md, commit-msg.txt, final patches, TREE.txt, queue items; proof-for-publish/QubesOS__qubes-core-admin__1014..1017 (README.md, traces.md, raw/); PR-1018/logs.
- RESUBMIT-ATTRIB/attribution.json entries for #1014..#1018 (copied to in/attrib/w2b-entries.txt on the agent host).
- SEC-KIND-XFAM/final: only #1015 (confirmed [sec:mid], already applied on 14 Dec 21:05 UTC). No entry for #1014, #1016, #1017, #1018, so no tag changes and no title.txt.
- GITHUB-SNAPSHOT taken_at 2026-12-15T13:08:50Z: the five PRs have no review and no comment by a person (one Codecov bot comment each); issues #11371..#11374 have no comment. Tags match their issues: #1014/#11371 [bug:mid], #1015/#11372 [sec:mid], #1016/#11373 [bug:mid], #1017/#11374 [bug:low]. Nothing is quoted, so no sentence must be kept.
- JUDGE-QUEUE/held: RESUBMIT-CODE-core-admin-w2b-1014..1017 are held by proof_step.py (one line of each proof README matches text a Gemini model wrote in the code lane; the README needs a Claude pass); 1015 also waits for a second outside-family shape verdict on tree e5f5982c; 1018 is held by the orchestrator for the Gemini span, whose condition the code lane reports as met. These holds are not this lane's to lift.

## Council critics of the code lane (from COUNCIL/RCW2B-*/round-*/SUMMARY.md, state ok only)

- RCW2B-1014: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (rounds 1-4).
- RCW2B-1015: GPT 6.3 Astra (r1, r2, r4), Gemini 4 Neon, Claude Opus 5.5, Gemini 4 Carbon (r1, r5).
- RCW2B-1016: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, Gemini 4 Carbon (r1, r2, r10).
- RCW2B-1017: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5.
- RCW2B-1018: GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Carbon (Gemini 4 Neon failed, not counted).

## Patch step: lines that also exist in the replaced commits (own check, 15 Dec)

Added non-test lines of each new commit compared with the PR's current commit:
- #1014: 10 of 17 (the two handlers and the filter entry), as DECISION.md says ("kept as in the PR"). Patch step names Claude Opus 5.5 (original, attribution.json) and Claude Fable 5.2.
- #1015: 2 of 3 (`if self.firewall != appvm.firewall:` and the dict line), plus 3 unit-test lines. The code lane records the commit as Fable's rewrite; the replaced commit's writer is unrecorded.
- #1016: 12 of 22 (the try/wait/except TimeoutExpired/kill/exit idiom, `CLOCKVM_TIMEOUT` name) and the spec line. The code lane records Fable 5.2 (scripts, tests) and Opus 5.5 (skip condition, message); the replaced commits were Gemini 4 Carbon's.
- #1017: 1 of 5 (`active = False`).
The brief says "patch by Claude Fable 5.2 where the code lane rewrote it", so the line names the rework's writers for #1015-#1017; the overlap is reported to the judge in SUMMARY.md.
