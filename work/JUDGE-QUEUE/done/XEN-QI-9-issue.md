# XEN-QI-9-issue: posted

- time: 2026-12-21T09:06:18Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/XEN-QI-9-issue.json
- kind: new-issue
- target: https://github.com/QubesOS/qubes-issues/issues/11433
- result: https://github.com/QubesOS/qubes-issues/issues/11433
- title: Qube can stop scheduling on a host CPU with a far single-shot timer [bug:mid]
- body sha256: 8ec354944500c43ba462ec252a8ede29b650af23566b1c5b410d6ae51cda0c19

opened https://github.com/QubesOS/qubes-issues/issues/11433 with the Bug report (Markdown template)

Already done:
- opened https://github.com/QubesOS/qubes-issues/issues/11433
- logged with log_action.sh

style-check output:

    INFO title: 67 characters before the tag
    INFO words: 452 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 9: "was shown" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 16: "Run `scripts/far_run.sh`, `scripts/sshot_run.sh`, `scripts/wave1.sh..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 17: "XTF tests: `xkp-sshot-far`, `expu19v-timer-check-main` and `expu19v..." -> name the behaviour in words; keep one identifier
    INFO S2 heavy_subject: [low] line 21: "Other vCPUs on that CPU, including dom0's," -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 25: "a guest pinned to the same host CPU" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 29: "The `VCPUOP_set_singleshot_timer` handler in `xen/common/domain.c` ..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 33: "were not tested" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 35: "was reported" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 39: "Written with AI assistance: AI agents found and tested the bug and ..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 3 warnings
