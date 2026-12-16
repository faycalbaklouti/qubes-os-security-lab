INFO repo: no --repo given; checked as a QubesOS repository without repository data
INFO title: no --title given; title checks skipped
INFO words: 1666 visible words; human bug reports: median 144, p75 225 (information, never a gate)
WARN W11 identifier_density: [high] line 3: "Tested: tree `8d6de2cc280870e02e35d5451f28c1c491e15bbf`, one commit..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 5: "On `main`, `pacat-simple-vchan` then waits inside a vchan write and..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 5: "is disconnected" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 7: "is affected" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 11: "RPMs built from `main`, from the revision, and" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 11: "were installed" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 11: "dom0 plays bytes `0x11` into the recorded source before `qvm-device..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 28: "are played" -> name the actor as subject: `qubesd removes the rule`
WARN S6 dash_semicolon: [high] line 28: ";" -> end the sentence at the semicolon
INFO W7 unclear_anaphora: [low] line 60: "That" -> repeat the noun: `this check`, `the timer`
WARN S11 parenthetical: [high] line 64: "The logs call them `rcmain` (`main`) and `rc198` (the revision)." -> keep one, move the rest out
WARN W11 identifier_density: [high] line 64: "The logs call them `rcmain` (`main`) and `rc198` (the revision)." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 64: "are installed" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 64: "At the end of each run the official 4.3.20-1 packages" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 64: "are installed" -> name the actor as subject: `qubesd removes the rule`
WARN S11 parenthetical: [high] line 65: "`make all BACKEND_VMM=xen` (with `-Werror`) and `black -l80 --check..." -> keep one, move the rest out
WARN W11 identifier_density: [high] line 65: "`make all BACKEND_VMM=xen` (with `-Werror`) and `black -l80 --check..." -> name the behaviour in words; keep one identifier
INFO W3 light_verb: [low] line 65: "has no C tests" -> use the verb the noun names (test)
INFO S3 agentless_passive: [low] line 69: "were replaced" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 71: "are commit" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 71: "is submitted" -> name the actor as subject: `qubesd removes the rule`
WARN S11 parenthetical: [high] line 76: "`logs/cases/`: for each case the test program's output (`g-*`), pac..." -> keep one, move the rest out
WARN W11 identifier_density: [high] line 76: "`logs/cases/`: for each case the test program's output (`g-*`), pac..." -> name the behaviour in words; keep one identifier
WARN W12 possessive: [high] line 76: "`logs/cases/`: for each case the test program's output (`g-*`), pac..." -> keep one; turn the rest into `of` phrases or compounds
WARN W11 identifier_density: [high] line 77: "`logs/ci-checks.txt`, `logs/pytest-mic.log`, `logs/build/`: build, ..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 78: "`logs/ci-checks-2026-12-16.txt`: the build with `-Werror`, black an..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 84: "were used" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 88: "is not changed" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 89: "is opened" -> name the actor as subject: `qubesd removes the rule`
WARN S11 parenthetical: [high] line 94: "Models used: finding by an earlier AI audit session whose model is ..." -> keep one, move the rest out
WARN S6 long_sentence: [high] line 94: "Models used: finding by an earlier AI audit session whose model is ..." -> split after the main clause; one proposition per sentence
INFO S3 agentless_passive: [low] line 94: "is not recorded" -> name the actor as subject: `qubesd removes the rule`
result: 0 failures, 15 warnings
