# RESUBMIT-V3-ISSUES-other-3-qubes-miragevpn-24: posted

- time: 2026-12-16T08:08:01Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-3-qubes-miragevpn-24.json
- kind: issue-edit
- target: https://github.com/robur-coop/qubes-miragevpn/issues/24
- result: https://github.com/robur-coop/qubes-miragevpn/issues/24
- title: Client qubes lose IPv4-fragmented UDP replies from the tunnel [bug:mid]
- body sha256: a248e1feaee127f450d97a6da79ebc0454b13770de8fc6acbcca5120811ad249

set the body and title of https://github.com/robur-coop/qubes-miragevpn/issues/24

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 61 characters before the tag
    INFO words: 156 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    WARN W12 possessive: [high] line 5: "Fragments leave the server qube's `tun0` but never reach the client..." -> keep one; turn the rest into `of` phrases or compounds
    WARN S6 long_sentence: [high] line 20: "Written with AI assistance: AI models found the bug by code reading..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 2 warnings
