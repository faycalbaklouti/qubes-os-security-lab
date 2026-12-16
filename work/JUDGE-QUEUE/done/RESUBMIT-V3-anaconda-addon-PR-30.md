# RESUBMIT-V3-anaconda-addon-PR-30: posted

- time: 2026-12-16T06:23:42Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-anaconda-addon-PR-30.json
- PR: https://github.com/QubesOS/qubes-anaconda-addon/pull/30
- body sha256: 782adff5f47c5e93f553c21c4266ba2936539e132e025fffc38d6f012bfa2ad5

set the body

Already done:
- PATCHed body
- logged with log_action.sh: set the body

style-check output:

    INFO title: 45 characters before the tag
    INFO words: 246 visible words; QubesOS/qubes-anaconda-addon non-empty merged PRs: median 17, p75 34, p90 51; reference 70 typical, 100 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "A sys-usb compromised by a malicious USB device" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 1: "That" -> repeat the noun: `this check`, `the timer`
    WARN W12 possessive: [high] line 1: "When sys-usb's keyboard connected, dom0's qrexec log showed it allo..." -> keep one; turn the rest into `of` phrases or compounds
    INFO S3 agentless_passive: [low] line 3: "is detected" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 3: "is ticked" -> name the actor as subject: `qubesd removes the rule`
    INFO W7 unclear_anaphora: [low] line 3: "That" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 5: "is detected" -> name the actor as subject: `qubesd removes the rule`
    INFO W7 unclear_anaphora: [low] line 5: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 5: "was detected" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 1 warnings
