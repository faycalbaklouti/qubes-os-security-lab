INFO title: no --title given; title checks skipped
INFO words: 728 visible words; human bug reports: median 144, p75 225 (information, never a gate)
WARN W11 identifier_density: [high] line 5: "The PR deletes five `NOPASSWD` rules for `user` from `etc/sudoers.d..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 21: "On a default Qubes-Whonix 18 install, `user-sysmaint-split` sets `/..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 21: "was set" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 36: "wasn't exercised" -> name the actor as subject: `qubesd removes the rule`
WARN S11 parenthetical: [high] line 56: "With the PR build, `systemcheck --cli` ran to the end as `user` on ..." -> keep one, move the rest out
WARN W11 identifier_density: [high] line 56: "With the PR build, `systemcheck --cli` ran to the end as `user` on ..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 56: "It exited 1 on both: the test qubes had failed units, so the system..." -> name the behaviour in words; keep one identifier
INFO W7 unclear_anaphora: [low] line 56: "It" -> repeat the noun: `this check`, `the timer`
INFO S3 agentless_passive: [low] line 56: "been installed" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 60: "They ran in a `debian:trixie-slim` container on master and on the P..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 70: "`logs/before-base.log`](logs/before-base.log): master build, `visud..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 73: "`logs/dist-ai-tests-base.log`](logs/dist-ai-tests-base.log), [`logs..." -> name the behaviour in words; keep one identifier
WARN S6 long_sentence: [high] line 77: "Written with AI assistance: AI agents found the leftover rules, rew..." -> split after the main clause; one proposition per sentence
WARN S6 dash_semicolon: [high] line 77: ";" -> end the sentence at the semicolon
result: 0 failures, 10 warnings
