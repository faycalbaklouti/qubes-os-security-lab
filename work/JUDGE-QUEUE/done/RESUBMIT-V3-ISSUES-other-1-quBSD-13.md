# RESUBMIT-V3-ISSUES-other-1-quBSD-13: posted

- time: 2026-12-16T07:20:23Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-1-quBSD-13.json
- kind: issue-edit
- target: https://github.com/BawdyAnarchist/quBSD/issues/13
- result: https://github.com/BawdyAnarchist/quBSD/issues/13
- title: Jailed apps can read the clipboard via xephyr-xclip without a paste [sec:low]
- body sha256: 6726a6d74453fb24b0e92570c53b3fca544e9817df52e5fb8daf2ed52c2e9933

set the body and title of https://github.com/BawdyAnarchist/quBSD/issues/13

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 67 characters before the tag
    INFO words: 319 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 1: "was served" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 1: "been pressed" -> name the actor as subject: `qubesd removes the rule`
    INFO W7 unclear_anaphora: [low] line 3: "This" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 11: "is denied" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 11: "isn't held" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 12: "is printed" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 14: "are set" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 14: "'s merged" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 29: "are fixed" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
