# XEN-QI-5-05-issue: posted

- time: 2026-12-21T10:05:30Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/XEN-QI-5-05-issue.json
- kind: new-issue
- target: https://github.com/QubesOS/qubes-issues/issues/11436
- result: https://github.com/QubesOS/qubes-issues/issues/11436
- title: Compromised stub domain can crash Xen when its qube has an MSI-only PCI device [bug:low]
- body sha256: 89b389b5092964891b978fa57a5b6d805ccc4dc49647a53009c79798636ad4a7

opened https://github.com/QubesOS/qubes-issues/issues/11436 with the Minor bug report (Markdown template)

Already done:
- opened https://github.com/QubesOS/qubes-issues/issues/11436
- logged with log_action.sh

style-check output:

    INFO title: 78 characters before the tag
    INFO words: 404 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 3: "is also affected" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 3: "is affected" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 7: "A compromised QEMU in an HVM qube's stub domain" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 7: "is already compromised" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 13: "The proof runs `shipped-hypervisor/scripts/dm-install.sh`, `dm-run...." -> name the behaviour in words; keep one identifier
    INFO S2 heavy_subject: [low] line 27: "The unchecked read is still in xen.git staging 4d908c5ec8, stable-4..." -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S6 long_sentence: [high] line 54: "Written with AI assistance: AI agents read the Xen source, ran the ..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 2 warnings
