# RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11392: posted

- time: 2026-12-16T07:22:15Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11392.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11392
- result: https://github.com/QubesOS/qubes-issues/issues/11392
- title: qvm-create-windows-qube/install.sh installs code from an unsigned commit into dom0 after "Good signature" [sec:mid]
- body sha256: d4ea31f188c88ac0972e189454613ab4f277137ef3bb213db3c334eb574e224d

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11392

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 105 characters before the tag
    INFO words: 331 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 7: "An attacker controlling the GitHub repository the installer clones ..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W3 light_verb: [low] line 11: "Make a bare copy" -> use the verb the noun names (copy)
    result: 0 failures, 0 warnings
