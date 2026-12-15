BLOCKING: none

NON-BLOCKING:
- The round-5 tense fix in paragraph 2 doesn't reach paragraph 4. "for which the test policy has no allow rule" is in present tense inside a sentence about the run, which fails S4. | Write "for which the test policy had no allow rule". The same change belongs on the proof page if it carries this clause.
- The two new tag sentences are correct. The proof index says `remote-dev2` had no tag, and `check-policy-decisions.txt` says both RemoteVMs were tagged `remote-zone`. But the reader isn't told why the difference matters, which fails T2 and T7. As written it reads like an unexplained doubt about the result. | After "The live test tagged only the first.", add: "Both setups gave the same result: the direct calls were allowed with line 68 and refused without it." Run 2 and the second parser run both support this.
- "The test policy had the rules of this file for RemoteVMs and the relay" is too broad, which fails T7. Section C of the file also has rules with the relay as source, such as `qubes.Gpg @tag:relay vault ask`, and the test policy didn't carry them. The maintainer's own comments call the tested parts "A 段" and "B 段". | Write "The test policy had sections A and B of this file, except that its last deny had only `work` as source."
- The first sentence of the run 1 fold repeats paragraph 2. "The test policy below also holds the gRPC rules, because the same runs tested both transports." already appears there, which fails D1.5. | Delete it from the fold.
- Check the `Models used:` line against the lane records. A 15 Dec rule in AGENTS.md says Fable 5.2 access is limited, and the writer gate falls back to Fable 5.1 or Opus 5.5. RESPONSES-round-5.md says Fable 5.2 wrote the round-5 fixes on 15 Dec. | Take the writer of the round-5 edits from the transcript's model list. If the gate used a fallback, add "Claude Fable 5.1" or move the credit to Opus 5.5 in "text by ...".

CHOICE: Keep the `Security:` title prefix. The no-prefix rule in ISSUES.md s. 3 is for QubesOS/qubes-issues, where maintainers set the `C:` label. All 12 issues in slchris/qubes-air carry a topic prefix, and the outside security reports #2 to #5 use `Security:` (PLAN.md, round 4 changes). So the style-check WARN on the title can be ignored for this repository.

VERDICT: ready after the non-blocking changes
