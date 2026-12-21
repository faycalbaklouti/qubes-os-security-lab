# XEN-QI-15-issue: posted

- time: 2026-12-21T08:38:51Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/XEN-QI-15-issue.json
- kind: new-issue
- target: https://github.com/QubesOS/qubes-issues/issues/11431
- result: https://github.com/QubesOS/qubes-issues/issues/11431
- title: PV domain can receive other domains' page-fault addresses on R4.4 with FRED [sec:low]
- body sha256: 947204a3393871db39214cb08edd9ce7b59757de933c8f870200442b05f2bccd

opened https://github.com/QubesOS/qubes-issues/issues/11431 with the Minor bug report (Markdown template)

Already done:
- opened https://github.com/QubesOS/qubes-issues/issues/11431
- logged with log_action.sh

style-check output:

    INFO title: 75 characters before the tag
    INFO words: 532 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 3: "isn't affected" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 7: "An attacker who controls the kernel of an unprivileged 64-bit PV do..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 7: "This" -> repeat the noun: `this check`, `the timer`
    WARN W11 identifier_density: [high] line 18: "It runs Xen in Bochs (commit 1a795b1c94c3, `wildcat_lake` model) wi..." -> name the behaviour in words; keep one identifier
    INFO S2 heavy_subject: [low] line 18: "The tests are XTF PV guests plus a small dom0 program: `pv-ldt-retu..." -> start with a short subject; move the detail after the verb or into its own sentence
    WARN W11 identifier_density: [high] line 18: "The tests are XTF PV guests plus a small dom0 program: `pv-ldt-retu..." -> name the behaviour in words; keep one identifier
    INFO W3 light_verb: [low] line 32: "has no fix" -> use the verb the noun names (fix)
    INFO S2 heavy_subject: [low] line 34: "only the one-vCPU and two-vCPU tests" -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 2 warnings
