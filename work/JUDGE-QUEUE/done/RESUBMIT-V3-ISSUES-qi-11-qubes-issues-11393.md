# RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11393: posted

- time: 2026-12-16T06:21:20Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11393.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11393
- result: https://github.com/QubesOS/qubes-issues/issues/11393
- title: qvm-convert-pdf fails to archive PDFs stored outside the home filesystem [bug:low]
- body sha256: cd3adb793259fd3b93333e1a618fef4d4fdabf6aa23fb251ced2ae9ed3b14ef3

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11393

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 72 characters before the tag
    INFO words: 217 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 7: "The untrusted original stays next to the trusted copy instead of mo..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 18: "The trusted PDF is created in /tmp, the original moves to ~/QubesUn..." -> start with a short subject; move the detail after the verb or into its own sentence
    WARN W11 identifier_density: [high] line 18: "The trusted PDF is created in /tmp, the original moves to ~/QubesUn..." -> name the behaviour in words; keep one identifier
    INFO S3 agentless_passive: [low] line 18: "is created" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 1 warnings
