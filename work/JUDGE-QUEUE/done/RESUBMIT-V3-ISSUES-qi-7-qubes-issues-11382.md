# RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11382: posted

- time: 2026-12-16T08:10:56Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11382.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11382
- result: https://github.com/QubesOS/qubes-issues/issues/11382
- title: Anti Evil Maid mounts its USB stick over /usr/lib when the label is aem/../../../lib [bug:mid]
- body sha256: 606f01c85bd44144e15b9067522c95f16eb9390bd8a516b88306db1bd0e8db98

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11382

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 84 characters before the tag
    WARN lead: the first sentence names code: 'With the ext4 label `aem/../../../lib`, AEM fails to unseal and shows '
    INFO words: 327 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 19: "is sealed" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 33: "were not tested" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 33: "The scripts, per-boot logs and full serial consoles" -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 1 warnings
