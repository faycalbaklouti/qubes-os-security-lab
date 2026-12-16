# RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11365: posted

- time: 2026-12-16T08:11:26Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11365.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11365
- result: https://github.com/QubesOS/qubes-issues/issues/11365
- title: Starting a clone of a qube with a manually set IP overwrites the running source qube's NetVM firewall rules [bug:low]
- body sha256: 6e89048c6e92cd79957332098dbcfe3cb939590f4bc0cfb70c5b6f635d229b13

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11365

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 107 characters before the tag
    INFO words: 233 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    WARN S6 long_sentence: [high] line 20: "`work-b` doesn't start while `work-a` runs on the same net qube, so..." -> split after the main clause; one proposition per sentence
    WARN W11 identifier_density: [high] line 20: "`work-b` doesn't start while `work-a` runs on the same net qube, so..." -> name the behaviour in words; keep one identifier
    WARN S6 long_sentence: [high] line 62: "Written with AI assistance: AI models found the bug, ran the steps ..." -> split after the main clause; one proposition per sentence
    WARN S6 dash_semicolon: [high] line 62: ";" -> end the sentence at the semicolon
    result: 0 failures, 4 warnings
