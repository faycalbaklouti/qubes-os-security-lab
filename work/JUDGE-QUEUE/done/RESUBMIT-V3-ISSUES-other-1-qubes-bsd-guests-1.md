# RESUBMIT-V3-ISSUES-other-1-qubes-bsd-guests-1: posted

- time: 2026-12-16T04:51:14Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-1-qubes-bsd-guests-1.json
- kind: issue-edit
- target: https://github.com/Nio692001/qubes-bsd-guests/issues/1
- result: https://github.com/Nio692001/qubes-bsd-guests/issues/1
- title: OpenBSD template ships an unpatched DNS resolver, and its update check is off [sec:mid]
- body sha256: 9f94c234eb4954747dd638585c5e1db61dd7bd1b20bad3f556fa3ad450e5fb41

set the body and title of https://github.com/Nio692001/qubes-bsd-guests/issues/1

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 77 characters before the tag
    INFO words: 449 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 3: "A malicious net qube, or an attacker on the network path," -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 9: "are affected" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 9: "'s updated" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
