INFO repo: no --repo given; checked as a QubesOS repository without repository data
INFO title: no --title given; title checks skipped
INFO words: 1642 visible words; human bug reports: median 144, p75 225 (information, never a gate)
WARN W11 identifier_density: [high] line 3: "Tested: tree `8d6de2cc280870e02e35d5451f28c1c491e15bbf`, one commit..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 5: "On `main`, `pacat-simple-vchan` then waits inside a vchan write and..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 5: "is disconnected" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 9: "RPMs built from `main`, from the revision, and" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 9: "were installed" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 9: "dom0 plays bytes `0x11` into the recorded source before `qvm-device..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 26: "are played" -> name the actor as subject: `qubesd removes the rule`
WARN S6 dash_semicolon: [high] line 26: ";" -> end the sentence at the semicolon
INFO W7 unclear_anaphora: [low] line 58: "That" -> repeat the noun: `this check`, `the timer`
WARN S11 parenthetical: [high] line 62: "The logs call them `rcmain` (`main`) and `rc198` (the revision)." -> keep one, move the rest out
WARN W11 identifier_density: [high] line 62: "The logs call them `rcmain` (`main`) and `rc198` (the revision)." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 62: "are installed" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 62: "At the end of each run the official 4.3.20-1 packages" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 62: "are installed" -> name the actor as subject: `qubesd removes the rule`
WARN S11 parenthetical: [high] line 63: "`make all BACKEND_VMM=xen` (with `-Werror`) and `black -l80 --check..." -> keep one, move the rest out
WARN W11 identifier_density: [high] line 63: "`make all BACKEND_VMM=xen` (with `-Werror`) and `black -l80 --check..." -> name the behaviour in words; keep one identifier
INFO W3 light_verb: [low] line 63: "has no C tests" -> use the verb the noun names (test)
INFO S3 agentless_passive: [low] line 67: "were replaced" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 69: "are commit" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 69: "is submitted" -> name the actor as subject: `qubesd removes the rule`
WARN S11 parenthetical: [high] line 74: "`logs/cases/`: for each case the test program's output (`g-*`), pac..." -> keep one, move the rest out
WARN W11 identifier_density: [high] line 74: "`logs/cases/`: for each case the test program's output (`g-*`), pac..." -> name the behaviour in words; keep one identifier
WARN W12 possessive: [high] line 74: "`logs/cases/`: for each case the test program's output (`g-*`), pac..." -> keep one; turn the rest into `of` phrases or compounds
WARN W11 identifier_density: [high] line 75: "`logs/ci-checks.txt`, `logs/pytest-mic.log`, `logs/build/`: build, ..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 76: "`logs/ci-checks-2026-12-16.txt`: the build with `-Werror`, black an..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 82: "were used" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 86: "is not changed" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 87: "is opened" -> name the actor as subject: `qubesd removes the rule`
WARN S11 parenthetical: [high] line 92: "Models used: finding by an earlier AI audit session whose model is ..." -> keep one, move the rest out
WARN S6 long_sentence: [high] line 92: "Models used: finding by an earlier AI audit session whose model is ..." -> split after the main clause; one proposition per sentence
INFO S3 agentless_passive: [low] line 92: "is not recorded" -> name the actor as subject: `qubesd removes the rule`
result: 0 failures, 15 warnings
