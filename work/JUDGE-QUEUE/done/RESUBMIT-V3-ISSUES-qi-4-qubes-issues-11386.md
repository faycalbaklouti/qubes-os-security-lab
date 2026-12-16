# RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11386: posted

- time: 2026-12-16T06:21:43Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11386.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11386
- result: https://github.com/QubesOS/qubes-issues/issues/11386
- title: Gentoo template build accepts unsigned hashes appended to a signed .DIGESTS file [sec:low]
- body sha256: cbd3cc048986d490b378955bdc5ca2f64803144fca5cd19f076eb4fdc22f6c43

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11386

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 80 characters before the tag
    INFO words: 281 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 7: "Anyone controlling a Gentoo mirror or the template build's network ..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 9: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 47: "are affected" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
