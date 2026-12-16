# RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11374: posted

- time: 2026-12-16T07:24:27Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11374.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11374
- result: https://github.com/QubesOS/qubes-issues/issues/11374
- title: admin.vm.feature.CheckWithTemplate silently ignores unknown +options suffixes [bug:low]
- body sha256: 48e831a381b06fc7a6323f68ccf87bb495431a59682bab5ad3e3480eb7db2519

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11374

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 77 characters before the tag
    INFO words: 288 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 3: "is not affected" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 7: "A qube that asks for a feature value" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S6 long_sentence: [high] line 45: "Written with AI assistance: AI models found the bug, ran the steps ..." -> split after the main clause; one proposition per sentence
    WARN S6 dash_semicolon: [high] line 45: ";" -> end the sentence at the semicolon
    result: 0 failures, 2 warnings
