# RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11391: posted

- time: 2026-12-16T08:11:16Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11391.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11391
- result: https://github.com/QubesOS/qubes-issues/issues/11391
- title: ISO builder caches template RPMs without a valid Qubes signature [sec:high]
- body sha256: cbb4d0d9b1847450866362719654348aa1b0c212d765d801acce86a466889acb

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11391

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 64 characters before the tag
    WARN lead: the first sentence names code: 'An attacker who can alter downloads in transit or through a compromise'
    INFO words: 268 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 7: "An attacker who can alter downloads in transit or through a comprom..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 7: "is set" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 9: "The weekly testing config (qubes-release-configs `R4.3/qubes-os-r4...." -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S6 long_sentence: [high] line 60: "Written with AI assistance: an AI found the bug, ran the container ..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 2 warnings
