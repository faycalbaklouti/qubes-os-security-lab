# RESUBMIT-V3-ISSUES-other-6-whonix-firewall-21: posted

- time: 2026-12-16T09:03:59Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-6-whonix-firewall-21.json
- kind: issue-edit
- target: https://github.com/Whonix/whonix-firewall/issues/21
- result: https://github.com/Whonix/whonix-firewall/issues/21
- title: Whonix-Workstation firewall allows outgoing IPv6 UDP and ICMPv6 Echo Requests [bug:low]
- body sha256: 32873f49108b829e2343d16607c52bf95cef97e45f46462270032cc1602bb24d

set the body and title of https://github.com/Whonix/whonix-firewall/issues/21

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 77 characters before the tag
    WARN lead: the first sentence names code: 'In a Whonix-Workstation qube, IPv6 UDP and ICMPv6 Echo Requests sent b'
    INFO words: 152 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "IPv6 UDP and ICMPv6 Echo Requests sent by `" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 1: "is rejected" -> name the actor as subject: `qubesd removes the rule`
    INFO W7 unclear_anaphora: [low] line 1: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 10: "is rejected" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 dash_semicolon: [high] line 14: ";" -> end the sentence at the semicolon
    result: 0 failures, 2 warnings
