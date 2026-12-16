# RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11374-sec: posted

- time: 2026-12-16T10:45:45Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11374-sec.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11374
- result: https://github.com/QubesOS/qubes-issues/issues/11374
- title: admin.vm.feature.CheckWithTemplate silently ignores unknown +options [sec:low]
- body sha256: 78aeb76e4372a97e23b8fed18612c40cc1b40d46d03e42338084dc7d066e5088

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11374

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 68 characters before the tag
    INFO words: 397 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 3: "is not affected" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 7: "A policy can deny one feature by argument, with deny rules for `+NA..." -> name the behaviour in words; keep one identifier
    INFO W7 unclear_anaphora: [low] line 9: "This" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 11: "was tested" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 11: "was refused" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 11: "It was returned as `+test-secret+x`, `+test-secret+` and `+test-sec..." -> name the behaviour in words; keep one identifier
    INFO S3 agentless_passive: [low] line 11: "was returned" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 51: "Written with AI assistance: AI models found the bug, ran the steps ..." -> split after the main clause; one proposition per sentence
    WARN S6 dash_semicolon: [high] line 51: ";" -> end the sentence at the semicolon
    result: 0 failures, 4 warnings
