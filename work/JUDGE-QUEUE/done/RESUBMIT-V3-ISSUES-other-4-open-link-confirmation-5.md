# RESUBMIT-V3-ISSUES-other-4-open-link-confirmation-5: posted

- time: 2026-12-16T07:20:53Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-4-open-link-confirmation-5.json
- kind: issue-edit
- target: https://github.com/Kicksecure/open-link-confirmation/issues/5
- result: https://github.com/Kicksecure/open-link-confirmation/issues/5
- title: Arguments starting with '-' are passed as browser command-line options [bug:low]
- body sha256: 574fd4b119e3a32d77509962ccf2f5b8bf83628b8ebd507106d0ee632e72ef40

set the body and title of https://github.com/Kicksecure/open-link-confirmation/issues/5

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 70 characters before the tag
    INFO words: 203 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 3: "Only callers passing untrusted arguments directly to open-link-conf..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 3: "are affected" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 3: "Adding `--` before `"$@"` would not be enough: Debian's chromium wr..." -> name the behaviour in words; keep one identifier
    WARN S6 dash_semicolon: [high] line 41: ";" -> end the sentence at the semicolon
    result: 0 failures, 2 warnings
