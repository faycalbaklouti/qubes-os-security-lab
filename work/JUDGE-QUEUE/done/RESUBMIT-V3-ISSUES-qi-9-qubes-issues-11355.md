# RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11355: posted

- time: 2026-12-16T07:24:08Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11355.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11355
- result: https://github.com/QubesOS/qubes-issues/issues/11355
- title: Notification agent in a qube exits when dom0 rejects a notification [bug:low]
- body sha256: 1e6ec6b253831768a5dd4730208f52d24f22950f0587b709a11621e00990e291

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11355

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 67 characters before the tag
    INFO words: 301 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 21: "is shown" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 25: "is not shown" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 32: "Proof (bare-metal Qubes OS 4.3.2, with stock," -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S6 long_sentence: [high] line 49: "Written with AI assistance: AI models found the bug, ran the steps ..." -> split after the main clause; one proposition per sentence
    WARN S6 dash_semicolon: [high] line 49: ";" -> end the sentence at the semicolon
    result: 0 failures, 2 warnings
