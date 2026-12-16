# RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11389-r2: posted

- time: 2026-12-16T11:15:02Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11389-r2.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11389
- result: https://github.com/QubesOS/qubes-issues/issues/11389
- title: qubesctl can't render the sys-gui pillar when the dom0 user's password is locked [bug:low]
- body sha256: b4a88b47a3c1ee050f765b6a2c71a7048d065af26a28f49b06d5210ff237a4c1

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11389

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 80 characters before the tag
    WARN lead: the first sentence names code: 'Salt in dom0 can't render the enabled sys-gui-vnc pillar if the first '
    INFO words: 273 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    result: 0 failures, 1 warnings
