# RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11358: posted

- time: 2026-12-16T06:22:45Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11358.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11358
- result: https://github.com/QubesOS/qubes-issues/issues/11358
- title: Paranoid backup restore can leave backup-restore-mgmt on a restored qube [sec:low]
- body sha256: fbef24844bbdd5cd0fe8ceab894537ec82199de8e83ee5fb7c2603f9cdf2d12c

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11358

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 72 characters before the tag
    INFO words: 282 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 7: "An attacker who controls a backup's contents" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 7: "This" -> repeat the noun: `this check`, `the timer`
    result: 0 failures, 0 warnings
