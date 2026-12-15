INFO title: no --title given; title checks skipped
INFO words: 1304 visible words; human bug reports: median 144, p75 225 (information, never a gate)
WARN W11 identifier_density: [high] line 3: "Tested: tree `3988cdb76f59a7fd2f37bc78f1fe9ce98bd23288`, one commit..." -> name the behaviour in words; keep one identifier
INFO S2 heavy_subject: [low] line 5: "On `main` the title bar with the qube's name" -> start with a short subject; move the detail after the verb or into its own sentence
WARN W12 possessive: [high] line 5: "On `main` the title bar with the qube's name disappears behind the ..." -> keep one; turn the rest into `of` phrases or compounds
INFO S3 agentless_passive: [low] line 9: "were installed" -> name the actor as subject: `qubesd removes the rule`
WARN S6 long_sentence: [high] line 17: "The 15 tries without a wait end the same on every build: the flag i..." -> split after the main clause; one proposition per sentence
INFO S3 agentless_passive: [low] line 17: "is set" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 17: "With the revision and i3 one try at 0.5 ms" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 19: "be moved" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 27: "was applied" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 27: "was framed" -> name the actor as subject: `qubesd removes the rule`
WARN S6 long_sentence: [high] line 29: "Why two checks: an earlier run on a build with only the check in `h..." -> split after the main clause; one proposition per sentence
WARN W11 identifier_density: [high] line 33: "With the qube's normal GUI agent and `qubes-guid` started by `qvm-s..." -> name the behaviour in words; keep one identifier
INFO W7 unclear_anaphora: [low] line 46: "That" -> repeat the noun: `this check`, `the timer`
INFO W7 unclear_anaphora: [low] line 52: "It" -> repeat the noun: `this check`, `the timer`
WARN W11 identifier_density: [high] line 53: "Minimized case: the program maps a window, minimizes it, sends `MSG..." -> name the behaviour in words; keep one identifier
INFO S2 heavy_subject: [low] line 54: "Race: for a window that was never mapped, one write with `MSG_MAP` ..." -> start with a short subject; move the detail after the verb or into its own sentence
WARN S6 long_sentence: [high] line 54: "Race: for a window that was never mapped, one write with `MSG_MAP` ..." -> split after the main clause; one proposition per sentence
WARN W11 identifier_density: [high] line 54: "Race: for a window that was never mapped, one write with `MSG_MAP` ..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 54: "was never mapped" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 55: "In dom0, `kit/m193.py` starts the installed `qubes-guid` with `-v -..." -> name the behaviour in words; keep one identifier
INFO S2 heavy_subject: [low] line 55: "each window's state from the X server" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 57: "are paused" -> name the actor as subject: `qubesd removes the rule`
WARN S11 parenthetical: [high] line 58: "The logs call them `rcmain` (`main`) and `rc193` (the revision)." -> keep one, move the rest out
WARN W11 identifier_density: [high] line 58: "The logs call them `rcmain` (`main`) and `rc193` (the revision)." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 58: "are installed" -> name the actor as subject: `qubesd removes the rule`
WARN S11 parenthetical: [high] line 59: "`make all BACKEND_VMM=xen` (with `-Werror`) and `black -l80 --check..." -> keep one, move the rest out
WARN W11 identifier_density: [high] line 59: "`make all BACKEND_VMM=xen` (with `-Werror`) and `black -l80 --check..." -> name the behaviour in words; keep one identifier
INFO W3 light_verb: [low] line 59: "has no C tests" -> use the verb the noun names (test)
WARN W11 identifier_density: [high] line 63: "Qube: `gui-test`, from `fedora-44-xfce`, no network, `qubes-gui-age..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 63: "were replaced" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 65: "are commit" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 65: "is submitted" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 70: "`logs/qubes-guid/`: the `-v -v` log of `qubes-guid` for each build ..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 71: "`logs/earlier-tree/`: the earlier run on tree `e074fc74`, with the ..." -> name the behaviour in words; keep one identifier
INFO W3 light_verb: [low] line 71: "has only the check" -> use the verb the noun names (check)
WARN S6 long_sentence: [high] line 83: "Models used: finding by Gemini 4 Carbon, verification by Claude Fab..." -> split after the main clause; one proposition per sentence
result: 0 failures, 17 warnings
