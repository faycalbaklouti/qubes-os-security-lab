# RESUBMIT-V3-ISSUES-other-1-onion-grater-15: posted

- time: 2026-12-16T10:22:38Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-1-onion-grater-15.json
- kind: issue-edit
- target: https://github.com/Whonix/onion-grater/issues/15
- result: https://github.com/Whonix/onion-grater/issues/15
- title: Opt-in profiles let a workstation see other workstations' onion services [sec:mid]
- body sha256: 8b47409d35bc92891c71819425ee24b17e4bb1181e963ebabea5440cef64468f

set the body and title of https://github.com/Whonix/onion-grater/issues/15

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 72 characters before the tag
    INFO words: 326 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "A compromised workstation with command access to the gateway's cont..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 1: "This" -> repeat the noun: `this check`, `the timer`
    INFO W7 unclear_anaphora: [low] line 26: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 34: "'s merged" -> name the actor as subject: `qubesd removes the rule`
    INFO W3 light_verb: [low] line 34: "Give the workstation" -> use the verb the noun names (workstation)
    result: 0 failures, 0 warnings
