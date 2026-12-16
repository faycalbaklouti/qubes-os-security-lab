# RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11416: posted

- time: 2026-12-16T04:51:34Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11416.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11416
- result: https://github.com/QubesOS/qubes-issues/issues/11416
- title: sys-gui keeps global write access after its permissions are lowered to ro [sec:low]
- body sha256: 560a30933e0b00f68b82b5c93b24549babd7bd8903a94ed0f32875846958bd3c

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11416

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 73 characters before the tag
    INFO words: 322 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 39: "the state appends policy lines for the current `admin-global-permis..." -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 0 warnings
