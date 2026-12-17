# ENTRY-L1-WRITER-20261217: posted

- time: 2026-12-17T22:04:56Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/ENTRY-L1-WRITER-20261217.json
- kind: new-issue
- target: https://github.com/QubesOS/qubes-issues/issues/11423
- result: https://github.com/QubesOS/qubes-issues/issues/11423
- title: Limited sys-gui can assign dom0 PCI devices to qubes it displays [sec:low]
- body sha256: dac2e58667b7170131c4ed59a7a125ba8555b90f7f4245978366d123cbc5d00d

opened https://github.com/QubesOS/qubes-issues/issues/11423 with the Bug report (Markdown template)

Already done:
- opened https://github.com/QubesOS/qubes-issues/issues/11423
- logged with log_action.sh

style-check output:

    INFO title: 64 characters before the tag
    INFO words: 581 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 7: "An attacker who controls a limited sys-gui" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 7: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 44: "was never started" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 44: "was passed" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 50: "the other option on the [GUI domain page](https://doc.qubes-os.org/..." -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S6 long_sentence: [high] line 155: "Written with AI assistance: Claude Opus 5.5 found the bug, ran the ..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 1 warnings
