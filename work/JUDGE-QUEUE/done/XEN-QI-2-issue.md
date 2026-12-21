# XEN-QI-2-issue: posted

- time: 2026-12-21T09:37:18Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/XEN-QI-2-issue.json
- kind: new-issue
- target: https://github.com/QubesOS/qubes-issues/issues/11435
- result: https://github.com/QubesOS/qubes-issues/issues/11435
- title: Compromised stub domain can leave a freed page mapped in its HVM qube [sec:mid]
- body sha256: 11ad7f798c7b9ac1588ad4874bfeafb98a870e8051a0f182b0db8860c741e5a1

opened https://github.com/QubesOS/qubes-issues/issues/11435 with the Bug report (Markdown template)

Already done:
- opened https://github.com/QubesOS/qubes-issues/issues/11435
- logged with log_action.sh

style-check output:

    INFO title: 69 characters before the tag
    INFO words: 533 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 7: "It" -> repeat the noun: `this check`, `the timer`
    INFO W7 unclear_anaphora: [low] line 7: "This" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 7: "wasn't demonstrated" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 9: "was shown" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 9: "stayed mapped" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 11: "is compromised" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 30: "On R4.3, a `-Werror` build of the 4.19.6 tree and the disassembly o..." -> name the behaviour in words; keep one identifier
    INFO S2 heavy_subject: [low] line 30: "a `-Werror` build of the 4.19.6 tree and the disassembly of `" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 30: "was checked" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 1 warnings
