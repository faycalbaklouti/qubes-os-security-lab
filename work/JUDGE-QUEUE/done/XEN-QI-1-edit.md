# XEN-QI-1-edit: posted

- time: 2026-12-21T12:16:40Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/XEN-QI-1-edit.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11325
- result: https://github.com/QubesOS/qubes-issues/issues/11325
- title: Compromised stub domain can keep a freed page mapped and reach other qubes' memory [sec:high]
- body sha256: 85ebf20e8236e5619f93cfe327762b98ac7b4c6c3b039c2dfb7ccb1cfe5986da

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11325

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 82 characters before the tag
    INFO words: 551 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    WARN W12 possessive: [high] line 9: "`sys-net`'s" -> use a compound or `of`: `qubesd's handler` -> `the handler in qubesd`
    INFO S3 agentless_passive: [low] line 9: "was shown" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 20: "`sys-net` and `sys-usb` kept running, and `sys-net` still passed tr..." -> name the behaviour in words; keep one identifier
    INFO W3 light_verb: [low] line 63: "has no fix" -> use the verb the noun names (fix)
    INFO S3 agentless_passive: [low] line 63: "'s still allocated" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 69: "was reported" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 69: "was also posted" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 75: "Written with AI assistance: AI analysed the bug, ran the live tests..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 3 warnings
