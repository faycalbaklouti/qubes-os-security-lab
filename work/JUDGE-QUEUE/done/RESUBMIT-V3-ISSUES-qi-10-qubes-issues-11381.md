# RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11381: posted

- time: 2026-12-16T10:45:34Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11381.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11381
- result: https://github.com/QubesOS/qubes-issues/issues/11381
- title: qvm-device webcam list fails on a malformed entry [bug:low]
- body sha256: c85b4ae63341fc9683757aa9eba40a8de17eaa1227f70998e5b6ccbc26425291

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11381

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 49 characters before the tag
    WARN lead: the first sentence names code: 'With Qubes Video Companion installed in dom0, one malformed QubesDB en'
    INFO words: 259 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 25: "The parent entry is split on ":" and looked up without checks: http..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 25: "is split" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 1 warnings
