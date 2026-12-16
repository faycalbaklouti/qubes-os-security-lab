# RESUBMIT-V3-ISSUES-other-7-mirage-tcpip-545: posted

- time: 2026-12-16T08:09:34Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-7-mirage-tcpip-545.json
- kind: issue-edit
- target: https://github.com/mirage/mirage-tcpip/issues/545
- result: https://github.com/mirage/mirage-tcpip/issues/545
- title: Ndpv6.handle raises Invalid_argument on some malformed IPv6/ICMPv6 packets [bug:low]
- body sha256: 969e7e961ca528ef9753a96e5b4667f93064512353d32c2b9fbb0db4b689af5e

set the body and title of https://github.com/mirage/mirage-tcpip/issues/545

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 74 characters before the tag
    INFO words: 240 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "Any such packet reaching an IPv6-enabled unikernel's interface" -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 0 warnings
