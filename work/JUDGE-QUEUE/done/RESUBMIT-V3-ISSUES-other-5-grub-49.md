# RESUBMIT-V3-ISSUES-other-5-grub-49: posted

- time: 2026-12-16T08:08:45Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-5-grub-49.json
- kind: issue-edit
- target: https://github.com/TrenchBoot/grub/issues/49
- result: https://github.com/TrenchBoot/grub/issues/49
- title: GRUB overwrites memory when loading a malformed Multiboot ELF [bug:low]
- body sha256: e074956282c907e0bc03b1637e0d4fcfb9d3094576526f83ccf149666b106b22

set the body and title of https://github.com/TrenchBoot/grub/issues/49

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 61 characters before the tag
    INFO words: 290 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 3: "GRUB on i386-pc loops printing "free magic" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 3: "is broken" -> name the actor as subject: `qubesd removes the rule`
    INFO W7 unclear_anaphora: [low] line 3: "It" -> repeat the noun: `this check`, `the timer`
    INFO S2 heavy_subject: [low] line 5: "only a malformed or crafted kernel on the boot partition" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 20: "is broken" -> name the actor as subject: `qubesd removes the rule`
    WARN S11 parenthetical: [high] line 24: "Current heads: tb-dev at 7abf7b642e23 (GRUB 2.13) and grub-sl-2.12-..." -> keep one, move the rest out
    result: 0 failures, 1 warnings
