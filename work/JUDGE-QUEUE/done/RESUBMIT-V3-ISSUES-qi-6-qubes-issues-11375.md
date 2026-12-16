# RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11375: posted

- time: 2026-12-16T07:23:16Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11375.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11375
- result: https://github.com/QubesOS/qubes-issues/issues/11375
- title: With IPv6 disabled, qubes load the firewall rules meant for IPv6 enabled [bug:mid]
- body sha256: f51a7f92f51f1546daa77f381552ef8bb158d356fe261332ce5773be20a81a83

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11375

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 72 characters before the tag
    INFO words: 271 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    WARN W11 identifier_density: [high] line 33: "`qubes-iptables` checks for `ip6tables` to load the disabled rule s..." -> name the behaviour in words; keep one identifier
    result: 0 failures, 1 warnings
