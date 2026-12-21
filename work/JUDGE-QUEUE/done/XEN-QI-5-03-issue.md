# XEN-QI-5-03-issue: posted

- time: 2026-12-21T12:16:50Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/XEN-QI-5-03-issue.json
- kind: new-issue
- target: https://github.com/QubesOS/qubes-issues/issues/11439
- result: https://github.com/QubesOS/qubes-issues/issues/11439
- title: Compromised stub domain can crash Xen with a zero-vector multi-MSI request [bug:low]
- body sha256: db999b4677e339d2dd85e7a85bc13dfcbe7ffc0a8a04864477c25071cc63f3e1

opened https://github.com/QubesOS/qubes-issues/issues/11439 with the Minor bug report (Markdown template)

Already done:
- opened https://github.com/QubesOS/qubes-issues/issues/11439
- logged with log_action.sh

style-check output:

    INFO title: 74 characters before the tag
    INFO words: 361 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 7: "This" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 7: "wasn't demonstrated" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 7: "A test program replacing QEMU in the default `sys-net` stub domain" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN W11 identifier_density: [high] line 15: "The proof uses `dmprobe` and `shipped-hypervisor/scripts/dm-install..." -> name the behaviour in words; keep one identifier
    WARN S6 long_sentence: [high] line 56: "Written with AI assistance: AI tools found the bug, ran the crash t..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 2 warnings
