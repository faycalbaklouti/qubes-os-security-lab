# RESUBMIT-V3-ISSUES-other-5-landing-zone-78: posted

- time: 2026-12-16T08:09:05Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-5-landing-zone-78.json
- kind: issue-edit
- target: https://github.com/TrenchBoot/landing-zone/issues/78
- result: https://github.com/TrenchBoot/landing-zone/issues/78
- title: Landing zone hashes stack bytes instead of Multiboot2 information for PCR 18 [bug:low]
- body sha256: 9b066ec7345824bdb08a8e89b429b4a2a46f853b3a137fc5890dd4176016bb3c

set the body and title of https://github.com/TrenchBoot/landing-zone/issues/78

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 76 characters before the tag
    INFO words: 178 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 3: "Every DRTM launch through landing zone with a Multiboot2 bootloader" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 3: "is affected" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
