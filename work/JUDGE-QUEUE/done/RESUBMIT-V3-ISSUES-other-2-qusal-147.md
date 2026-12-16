# RESUBMIT-V3-ISSUES-other-2-qusal-147: posted

- time: 2026-12-16T07:20:43Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-2-qusal-147.json
- kind: issue-edit
- target: https://github.com/ben-grande/qusal/issues/147
- result: https://github.com/ben-grande/qusal/issues/147
- title: sys-wireguard: missing DNS= drops all new client connections, unchecked Endpoint can widen the dom0 firewall rule; SshAgent and audiovm policy gaps [bug:mid]
- body sha256: 93924479d0990fc15b877cf372d973aed08e4d11416d7f947b717154cb27e349

set the body and title of https://github.com/ben-grande/qusal/issues/147

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    WARN title: issue titles carry no component prefix; maintainers set the C: label
    INFO title: 147 characters before the tag
    WARN lead: the first sentence names code: 'Client qubes of `sys-wireguard` lose every new connection when the Wir'
    INFO words: 461 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    WARN W11 identifier_density: [high] line 11: "Without a `DNS=` line, the firewall hook `50-sys-wireguard-var` add..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 12: "The `sys-audio` and `sys-usb` policies block the audio qube from re..." -> name the behaviour in words; keep one identifier
    INFO S3 agentless_passive: [low] line 14: "were tested" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 30: "Load `55-sys-wireguard-tunnel` and `60-sys-wireguard-nat` from the ..." -> name the behaviour in words; keep one identifier
    result: 0 failures, 5 warnings
