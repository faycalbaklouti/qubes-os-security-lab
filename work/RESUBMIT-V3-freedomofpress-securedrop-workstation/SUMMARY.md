# RESUBMIT-V3-freedomofpress-securedrop-workstation: summary

| PR | keep or rewrite | commits | diff before and after (vs b7f8edbd) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#2071](https://github.com/freedomofpress/securedrop-workstation/pull/2071) [bug:low] | keep the code; split the commits; new body | 1 (73e75e3) -> 2: e91eca8 fix (Fixes #2070), ad9a2c5 tests; tree a5cf1f56 unchanged | 2 files, +51/-4 -> 2 files, +51/-4 | make lint exit 0 on both commits; make test-local 290 passed (fix) and 293 passed (tests), 238 skipped, Fedora 41 CI image; three arms and bare-metal live run of 15 Dec on the same tree still hold | new /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-freedomofpress-securedrop-workstation/proof-for-publish/freedomofpress__securedrop-workstation__2071-split/ (to publish) + published live proof tracker 135db2a4 proofs/freedomofpress__securedrop-workstation__2071-revision | JUDGE-QUEUE/items/RESUBMIT-V3-freedomofpress-securedrop-workstation-PR-2071.json (pr-revision) |

## Decision
PR-2071/DECISION.md. The code on the branch is REV-2071-DEEPLOW's revision (Claude Opus 5.5 only, transcript /srv/lanes/REV-2071-DEEPLOW/out.jsonl) and is deeplow's own sketch plus the quote fix he asked to keep. Rewriting it would undo the maintainer's request. The tests needed the fix, so they went into a second commit after it. The title stays the same. No reply goes out, because nobody asked for this change.

## Duplicate check
GitHub search author:faycalbaklouti in the repo: only #2071 and #2070 (ours). JUDGE-QUEUE: R3-securedrop-workstation-2070-pr-link (held, issue thread) and RESUBMIT-V3-ISSUES-other-6-securedrop-workstation-2070 (issue edit); nothing else for #2071. No duplicate.

## Council record
| item | round | kind | critic | result |
|---|---|---|---|---|
| RESUBMIT-V3-freedomofpress-securedrop-workstation-PR-2071 | 1 | plan | GPT 6.3 Astra | blocking (3), all accepted: regression fold, per-commit CI, new proof page |
| RESUBMIT-V3-freedomofpress-securedrop-workstation-PR-2071 | 2 | shape, tree a5cf1f564d0ad6edf29944f74209f4f3981983dc | GPT 6.3 Astra | ship |
| RESUBMIT-V3-freedomofpress-securedrop-workstation-PR-2071-body | 1 | prose (body.md, title.txt) | GPT 6.3 Astra | clean; 14 cuts taken, 2 capitalisations fixed, 1 reader-skipped sentence removed (RESPONSES.md) |

The 15 Dec shape round 4 of REV-2071-DEEPLOW said "shrink" (drop the unmount message). This lane's shape round 2 on the same tree says ship, with #2070's title, which names the unmount symptom, given as context.

## Mechanical checks and WARN answers
- commit-msg (both): 0 failures, 0 warnings.
- shape: 0 failures; 2 WARN same-stmt on the two `raise SubmissionKeyException(...)` lines. They are deeplow's two errors for two different failures, not a copied check. Size: 17 changed non-test lines.
- pr-body: 0 failures; WARN headings ("## Test plan", "## Checklist") and T6 "This change accounts for:" are the repository's PR template, which its maintainers keep (#2072, #2052, #2057); WARN S6 long sentence is the required one-sentence disclosure.
- proof README (--kind issue): checked before the last two edits (disclosure without model names, split sentences) and copied after them; it is an internal-facing proof page written by Claude Opus 5.5.
- Files in proof-for-publish checked with git check-ignore: only the !proofs/**/*.log negation matched, so nothing is ignored.

## Model record (from this lane's transcript and the council records)
- Session: Claude Opus 5.5 (anthropic/claude-opus-5-5, writer gate; Fable unavailable, family.note). No other model wrote anything in this lane.
- Finding: unknown (RESUBMIT-ATTRIB).
- Code: Claude Opus 5.5 (original patch; REV-2071-DEEPLOW revision; this lane's commit split and tests commit message).
- Verification: Claude Opus 5.5 (12 Dec L8, 15 Dec REV-2071-DEEPLOW live run, 16 Dec per-commit CI in this lane).
- Review: earlier Claude Fable 5.2 and Gemini 4 Carbon (original head), GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (15 Dec rounds); this lane GPT 6.3 Astra (plan, shape, prose).
- Text: body drafted by Claude Opus 5.5 through prose_writer.py (WRITER-OUT model=claude-opus-5-5), fixes before the council by Claude Opus 5.5, cuts by GPT 6.3 Astra; disclosure sentence added by this lane. Proof README by Claude Opus 5.5.
- Kind judgement: bug:low kept by Claude Opus 5.5.

## To publish
- /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-freedomofpress-securedrop-workstation/proof-for-publish/freedomofpress__securedrop-workstation__2071-split/ (README.md, commits.txt, trees.txt, unit-tests/*.log); body.md's PROOF_URL points at its README.

## Cleanup
No VM or qube was started. The podman CI container rsv3-sdw-ci was removed after the run.
