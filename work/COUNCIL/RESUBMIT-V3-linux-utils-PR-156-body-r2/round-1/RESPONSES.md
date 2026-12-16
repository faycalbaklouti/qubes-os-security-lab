# Prose round 1 (cut-only) responses - RESUBMIT-V3-linux-utils-PR-156-body-r2

Why this round: the orchestrator ruled (ORCHESTRATOR-DECISIONS.md, 2026-12-16T09:42Z) that the zlib sentence is a fact
correction, so the body was written again by prose_writer.py from the corrected FACTS.md, then cut here. The pre-judge's
round-2 hold (disclosure said the agents "ran every test on bare-metal Qubes OS") is fixed in the same text: the
disclosure names both places, as the hold allowed and the lane brief requires ("who ran the tests and where").
Plan rounds before writing: COUNCIL/RESUBMIT-V3-linux-utils-PR-156-body-r2-plan/round-1 and round-2 (answered).

Input: body.md = prose_writer.py output (model that answered: claude-opus-5-5, per its WRITER-OUT line) with three
structural edits by Claude Opus 5.5 before this round, all reviewed here: the `Related to` line moved to the end, the
CI fold added (commands from `.gitlab-ci.yml` checks:tests, lines 25-31 of unit-branch/per-commit-ci.log verbatim), the
disclosure sentence appended. title.txt unchanged.

Result: clean (GPT 6.3 Astra, cut and reader on body and title).

## Cuts

All 12 cuts taken as they are, with one exception, handled by deletion only:
- "zlib is faster than the hand-written slicing-by-4 table it replaces." deleted. The cut merged two sentences into a
  false statement: the slicing-by-4 table existed only in the earlier PR head, and the code this branch replaces on
  main is a 256-entry table with a byte loop. Restoring the writer's two sentences would bring back PR history that
  plan round 1 asked to leave out, so the sentence goes, with no new wording.
- "REPLACE 'The repository's CI commands pass on main and on each commit.' WITH 'The new checksum test passes with main's
  code.'": taken. The replacement is true (unit-branch/arms-and-sanitizers.log, first arm), and the per-commit CI fact
  stays visible in the CI fold caption ("the same result on main and each commit").

## Reader answer 6 (sentences it would skim)

- "The first commit adds a small checksum test." deleted: the commit list shows it, and the Testing fold keeps that the
  new test passes with main's code.
- "It's installed in dom0 and the Fedora 44 and Debian 13 templates." kept: it is why the new runtime dependency is
  safe, and it is the corrected fact the orchestrator ruled on (proof page, "Machines": dom0 zlib-ng-compat 2.2.3,
  fedora-44-xfce zlib-ng-compat 2.3.3, Debian 13 zlib 1.3.1).
- The disclosure sentence kept: it always stays.

## Reader answers 5 and 7 (no change)

- Older-sender cost and whether copies still finish sooner: in the Testing fold (2.32 vs 1.81 s sender CPU, 1.76 vs
  1.90 s wall) and in the second trace fold; all five runs are on the proof page.
- Mixed-version compatibility: the fold lists copies between updated and official qubes in both directions.
- Title reader: timings and mixed-version results are in the body; no title change.

## Changes after the cut

Only the two whole-sentence deletions above. No word added or changed.
Final body: PR-156/body.md, sha256 823030c47a0d99a3f14196802a01ab4422083e9a1ae400db89b212b8b8098a43.
Final title: PR-156/title.txt = cut-title.txt of this round byte for byte (sha256 55dfa9c4...).

## style-check (--kind pr-body --repo QubesOS/qubes-linux-utils --title, final body)

0 failures, 1 warning, 164 visible words.
- WARN S6 long_sentence on the disclosure: not changed; the rule asks for one sentence that says who found the bug,
  who wrote the code and text, and who ran the tests and where.
- The T6 "This PR" warning of the input is gone after the cut.
