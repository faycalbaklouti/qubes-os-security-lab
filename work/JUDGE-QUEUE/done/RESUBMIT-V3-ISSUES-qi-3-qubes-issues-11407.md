# RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11407: posted

- time: 2026-12-16T07:22:35Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11407.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11407
- result: https://github.com/QubesOS/qubes-issues/issues/11407
- title: dom0 boots an untrusted root file system from a second disk or SD card [sec:mid]
- body sha256: 145f4814947561172925dbfec3230572fd9bd71e71f0e5e5f7017e28cf6fbb0d

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11407

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 70 characters before the tag
    WARN lead: the first sentence names code: 'A compromised qube that the user gave an SD card (`qvm-block attach <q'
    INFO words: 554 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 7: "A compromised qube that the user gave an SD card (`qvm-block attach..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 11: "was inserted" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 32: "dracut copies `lvm.conf` and `lvmlocal.conf` into a hostonly initra..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 34: "No-hostonly images, such as the one in the signed UKI," -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 1 warnings
