WARN models-line: the per-step model list belongs on the proof page, not in the body
INFO title: no --title given; title checks skipped
INFO words: 2148 visible words; human bug reports: median 144, p75 225 (information, never a gate)
INFO S2 heavy_subject: [low] line 3: "Untrusted software in a qube that the user restricts with firewall ..." -> start with a short subject; move the detail after the verb or into its own sentence
INFO S2 heavy_subject: [low] line 3: "A temporary rule (`expire=`, what Qube Settings writes for "Allow f..." -> start with a short subject; move the detail after the verb or into its own sentence
INFO S2 heavy_subject: [low] line 13: "Evidence tier: live, on one nested Qubes OS 4.3.2 system of our own..." -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 25: "is installed" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 29: "was not measured" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 53: "was built" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 55: "Earlier runs of this PR, published in [proofs/QubesOS__qubes-core-a..." -> start with a short subject; move the detail after the verb or into its own sentence
WARN S6 long_sentence: [high] line 60: "Rule A is what Qube Settings writes for "Allow full access for N mi..." -> split after the main clause; one proposition per sentence
WARN S11 parenthetical: [high] line 61: "The client sends ten rounds per second: one UDP packet to the allow..." -> keep one, move the rest out
WARN S6 long_sentence: [high] line 61: "The client sends ten rounds per second: one UDP packet to the allow..." -> split after the main clause; one proposition per sentence
WARN S11 parenthetical: [high] line 63: "dom0 logs every change of what `qvm-firewall --raw list` shows for ..." -> keep one, move the rest out
WARN S6 long_sentence: [high] line 63: "dom0 logs every change of what `qvm-firewall --raw list` shows for ..." -> split after the main clause; one proposition per sentence
WARN W11 identifier_density: [high] line 63: "dom0 logs every change of what `qvm-firewall --raw list` shows for ..." -> name the behaviour in words; keep one identifier
WARN W12 possessive: [high] line 63: "dom0 logs every change of what `qvm-firewall --raw list` shows for ..." -> keep one; turn the rest into `of` phrases or compounds
WARN S6 long_sentence: [high] line 64: "The S3 run: both rules are added, 40 s later `systemctl suspend` ru..." -> split after the main clause; one proposition per sentence
INFO S3 agentless_passive: [low] line 64: "are added" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 66: "was typed" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 66: "was drawn" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 66: "was stopped" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 66: "The patched and stock-again arms then ran from a fresh reboot with ..." -> name the behaviour in words; keep one identifier
INFO S2 heavy_subject: [low] line 76: "The hash of `internal.py` after each swap identifies the package in..." -> start with a short subject; move the detail after the verb or into its own sentence
WARN W11 identifier_density: [high] line 76: "The hash of `internal.py` after each swap identifies the package in..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 78: "`checks/cmp-rpm.txt` compares the built package with the signed one..." -> name the behaviour in words; keep one identifier
INFO S2 heavy_subject: [low] line 82: "`checks/unit-arms.txt`: the new test `test_002_suspend_post_expire_..." -> start with a short subject; move the detail after the verb or into its own sentence
WARN W11 identifier_density: [high] line 82: "`checks/unit-arms.txt`: the new test `test_002_suspend_post_expire_..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 83: "`checks/ci.md`: the repository's CI commands (pytest under `run-tes..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 84: "`checks/merge-with-999.txt`: the branch merges with the current hea..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 93: "`runs/<run>/`: `summary.txt` and `summary.json` (computed by `tools..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 94: "`logs/`: the chain, the arms with their package swaps (hashes, `rpm..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 95: "They are the scripts of the earlier proof with the lab, qube and fo..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 95: "are replaced" -> name the actor as subject: `qubesd removes the rule`
WARN S11 parenthetical: [high] line 98: "Models used: finding by Claude Opus 5.5, verification of the first ..." -> keep one, move the rest out
WARN S6 long_sentence: [high] line 98: "Models used: finding by Claude Opus 5.5, verification of the first ..." -> split after the main clause; one proposition per sentence
result: 0 failures, 20 warnings
