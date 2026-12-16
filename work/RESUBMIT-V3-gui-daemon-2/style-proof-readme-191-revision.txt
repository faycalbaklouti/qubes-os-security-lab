INFO title: no --title given; title checks skipped
INFO words: 483 visible words; human bug reports: median 144, p75 225 (information, never a gate)
WARN S6 dash_semicolon: [high] line 17: ";" -> end the sentence at the semicolon
WARN S11 parenthetical: [high] line 21: "RPMs were built from `rpm_spec/gui-daemon.spec.in` in a Fedora 41 c..." -> keep one, move the rest out
WARN W11 identifier_density: [high] line 21: "RPMs were built from `rpm_spec/gui-daemon.spec.in` in a Fedora 41 c..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 21: "were built" -> name the actor as subject: `qubesd removes the rule`
WARN W12 possessive: [high] line 21: "The revision's RPMs came from commit `3ecc65fb`, which has the same..." -> keep one; turn the rest into `of` phrases or compounds
WARN S6 dash_semicolon: [high] line 21: ";" -> end the sentence at the semicolon
WARN S6 long_sentence: [high] line 22: "It installed each build over the stock 4.3.20 set with [`kit/pkg.sh..." -> split after the main clause; one proposition per sentence
WARN W11 identifier_density: [high] line 22: "It installed each build over the stock 4.3.20 set with [`kit/pkg.sh..." -> name the behaviour in words; keep one identifier
INFO W7 unclear_anaphora: [low] line 22: "It" -> repeat the noun: `this check`, `the timer`
INFO S3 agentless_passive: [low] line 23: "was removed" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 36: "`logs/<build>-<case>.guid.log`: qubes-guid's output for each case (..." -> name the behaviour in words; keep one identifier
INFO S2 heavy_subject: [low] line 36: "qubes-guid's output for each case (A: 1000 values, B: 3 values, C: ..." -> start with a short subject; move the detail after the verb or into its own sentence
WARN S6 dash_semicolon: [high] line 36: ";" -> end the sentence at the semicolon
result: 0 failures, 9 warnings
