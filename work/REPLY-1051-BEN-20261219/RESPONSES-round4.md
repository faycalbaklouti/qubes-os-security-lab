# Responses, council round 4 (reply text, granted by the orchestrator)

Result: clean (0 open reader points). reply.md is byte-identical to round-4/inputs/reply.round4-input.md
(sha256 21ff165ea1c4afb2c36cbfddae550353995903545c05543f94a6f1a79c5e2c68). No cut taken, so the text that ships is
the text the reader judged.

Cut 1 ("sk2 packages the #1051 revision you approved; pr1046sk is main with #1046 and #1051."): rejected. It is the
cut round 2 already rejected: it brings back the semicolon and puts sk2 before the "yes" that answers the first half of
ben's comment.

Cut 2 ("Outside the unit tests, sk2 only drops the unused `import qubes.vm.adminvm` present in sk and pr1046sk."):
rejected. It is accurate (pkgdiff.txt: sk and pr1046sk both still carry the import) and a few words shorter, but the
hold asked for one qualifier only, and the grant says to keep the text unless a cut is needed. The current sentence also
says when the import went ("after building sk and pr1046sk"), which is what makes sk2 a separate arm.

Cut 3 ("(median 2478 ms over 10 runs)"): rejected, as in round 2: S11 asks for numbers in the sentence, not in brackets,
and the text already has one parenthetical (the proof link).

Reader: answer 1 restates the lead correctly. Answers 3 and 4 ("what #1051 itself changes is not stated") are out of
scope: ben approved the PR and asked only what sk2 is. Answer 5 (sk and main timings) is on the linked proof section.
Answer 6 quotes only the disclosure sentence, which always stays.
