# XEN-QI-45-issue: posted

- time: 2026-12-21T09:27:58Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/XEN-QI-45-issue.json
- kind: new-issue
- target: https://github.com/QubesOS/qubes-issues/issues/11434
- result: https://github.com/QubesOS/qubes-issues/issues/11434
- title: Qube that provides a block device can crash the qube using it [bug:low]
- body sha256: baf419f5bb1183116f0c9371ba7606fbc7d2a2e0fda7fcd223aa687ac88d3061

opened https://github.com/QubesOS/qubes-issues/issues/11434 with the Minor bug report (Markdown template)

Already done:
- opened https://github.com/QubesOS/qubes-issues/issues/11434
- logged with log_action.sh

style-check output:

    INFO title: 61 characters before the tag
    INFO words: 392 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    WARN W11 identifier_density: [high] line 3: "R4.3 (`kernel-qubes-vm` 6.18.68-1, `kernel-latest` 7.3.9-1, `kernel..." -> name the behaviour in words; keep one identifier
    INFO S2 heavy_subject: [low] line 7: "A compromised qube that provides a block device, such as sys-usb wi..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 7: "are affected" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 13: "It runs `scripts/gx-blk.sh blkfront1` and `blkfront2` in dom0, `qvm..." -> name the behaviour in words; keep one identifier
    INFO S2 heavy_subject: [low] line 17: "The qube using the disk keeps running, and" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 17: "be detached" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 35: "linux-next 20261218 and stable 6.18.70 and 6.12.123" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W3 light_verb: [low] line 35: "have no fix" -> use the verb the noun names (fix)
    INFO W7 unclear_anaphora: [low] line 39: "This" -> repeat the noun: `this check`, `the timer`
    result: 0 failures, 2 warnings
