# XEN-QI-4-issue: posted

- time: 2026-12-21T10:11:43Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/XEN-QI-4-issue.json
- kind: new-issue
- target: https://github.com/QubesOS/qubes-issues/issues/11437
- result: https://github.com/QubesOS/qubes-issues/issues/11437
- title: Compromised stub domain can corrupt Xen memory through an unchecked interrupt bind [sec:mid]
- body sha256: c4ce7eecc8abf6014a2c3bf2e0f5cca7eecfe82ee7b19b8a8069cfe9cb6c72e4

opened https://github.com/QubesOS/qubes-issues/issues/11437 with the Bug report (Markdown template)

Already done:
- opened https://github.com/QubesOS/qubes-issues/issues/11437
- logged with log_action.sh

style-check output:

    INFO title: 82 characters before the tag
    INFO words: 483 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 7: "is compromised" -> name the actor as subject: `qubesd removes the rule`
    INFO W7 unclear_anaphora: [low] line 7: "This" -> repeat the noun: `this check`, `the timer`
    INFO S2 heavy_subject: [low] line 11: "An HVM qube that compromises its stub domain's QEMU" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S6 long_sentence: [high] line 31: "Neither had a reply by 21 Dec. Xen's contributor guide (section 5.1..." -> split after the main clause; one proposition per sentence
    WARN W12 possessive: [high] line 31: "Neither had a reply by 21 Dec. Xen's contributor guide (section 5.1..." -> keep one; turn the rest into `of` phrases or compounds
    INFO W3 light_verb: [low] line 31: "had a reply" -> use the verb the noun names (reply)
    INFO S2 heavy_subject: [low] line 33: "Reference patch (the bind returns `-EINVAL` and Xen" -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 2 warnings
