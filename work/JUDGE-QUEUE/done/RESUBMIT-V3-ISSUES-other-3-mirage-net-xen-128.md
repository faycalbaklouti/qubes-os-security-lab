# RESUBMIT-V3-ISSUES-other-3-mirage-net-xen-128: posted

- time: 2026-12-16T08:07:42Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-3-mirage-net-xen-128.json
- kind: issue-edit
- target: https://github.com/mirage/mirage-net-xen/issues/128
- result: https://github.com/mirage/mirage-net-xen/issues/128
- title: Netif backend can queue more RX requests than ring slots, and some peer ring values end listen [bug:mid]
- body sha256: fef3ae8be00c7b72defe6372b14e56ba82109b8f3a5479f9d7694b7b9305109a

set the body and title of https://github.com/mirage/mirage-net-xen/issues/128

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 94 characters before the tag
    WARN lead: the first sentence names code: 'In a test harness, a misbehaving netfront made the `Netif` backend hol'
    INFO words: 292 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 1: "It" -> repeat the noun: `this check`, `the timer`
    WARN W11 identifier_density: [high] line 3: "But `ack_requests` only checks `req_prod - req_cons`, not `req_prod..." -> name the behaviour in words; keep one identifier
    INFO S3 agentless_passive: [low] line 5: "be dropped" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 5: "is applied" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 5: "A bad grant on the first of two TX fragments" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN W11 identifier_density: [high] line 5: "From the backend, a TX response with status 2 ends `listen`, and `N..." -> name the behaviour in words; keep one identifier
    WARN S6 long_sentence: [high] line 34: "Written with AI assistance: AI models found these by code reading, ..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 4 warnings
