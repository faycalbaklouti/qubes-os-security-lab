# Judgement: mirage/qubes-mirage-firewall#244 test-result comment (item MV2-T-mirage-firewall-244-comment)

Live state read 16:49Z: open, head 60482a73 (the tested head), 0 comments, 0 reviews; palainp asks to try the fixes against #239 and asks whether the last point of #239 means a client may miss a reply while another gets it.

Line 1 answers the test request (points 1 and 2 fixed); the table and 5 verbatim lines prove it (all found verbatim in the folds). His question gets a direct answer ("close, but the leak goes the other way"), the mechanism, "very low probability fits", the harness tier and the untested live collision.
Fixed (overstated): "a rule change ... and dsthost= rules with DNS answering gave the same results as main in both setups". Behind the OpenBSD-like netvm, dsthost= rules are point 1 itself, and the live rule change there ran only on #244 and the merged build (F-C-normal-main has no reload.txt). New text: default rules equal in both setups; dsthost= with DNS answering and the rule change equal with the normal netvm; rule change also worked behind the OpenBSD-like gateway, not run on main there; merged build equal to #244 (all comb cases checked equal).
Clarity: "which is what you described" now names his "as a precaution" wording, after the fact it refers to; "leave the rule out" became "the rule is ignored and traffic passes"; the 6-sentence mechanism paragraph is split in two; the 5-sentence DNS-down/negative-answer paragraph is split in two.
Added: a permalink to question-239-point3.md (harness source and notes) inside the harness fold, the only evidence for the answer to his question (otherwise reachable only by browsing the proof folder). It answers 200.
Kept: test-qube names in folded verbatim traces (see the #243 note).
