# RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11356: posted

- time: 2026-12-16T07:24:18Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11356.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11356
- result: https://github.com/QubesOS/qubes-issues/issues/11356
- title: qubes-guid exits when _NET_CURRENT_DESKTOP points past the end of _NET_WORKAREA [bug:low]
- body sha256: 18cef896cdc7a819dc09bb9723598b09699fd913de0442fd50225016f6d32f82

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11356

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 79 characters before the tag
    INFO words: 323 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 7: "were paused" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 49: "Written with AI assistance: AI models found the bug, ran the steps ..." -> split after the main clause; one proposition per sentence
    WARN S6 dash_semicolon: [high] line 49: ";" -> end the sentence at the semicolon
    result: 0 failures, 2 warnings
