# RESUBMIT-V3-ISSUES-other-3-shared-memory-ring-45: posted

- time: 2026-12-16T08:08:22Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-3-shared-memory-ring-45.json
- kind: issue-edit
- target: https://github.com/mirage/shared-memory-ring/issues/45
- result: https://github.com/mirage/shared-memory-ring/issues/45
- title: The peer's impossible producer index crashes qubes-mirage-firewall [bug:mid]
- body sha256: 8e059cf2a618efb0a7898d57362f8cd5ef9a4d8957fdc818c67ffc7b26d95d07

set the body and title of https://github.com/mirage/shared-memory-ring/issues/45

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 66 characters before the tag
    INFO words: 270 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    WARN W11 identifier_density: [high] line 3: "`Ring.Rpc.Back.ack_requests` and `Ring.Rpc.Front.ack_responses` loo..." -> name the behaviour in words; keep one identifier
    INFO S2 heavy_subject: [low] line 5: "A hostile net qube writing `rsp_prod = 0xfffffff0` on the firewall'..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 7: "were not run" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 dash_semicolon: [high] line 7: ";" -> end the sentence at the semicolon
    WARN S6 long_sentence: [high] line 31: "Written with AI assistance: AI models found this by code reading, r..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 3 warnings
