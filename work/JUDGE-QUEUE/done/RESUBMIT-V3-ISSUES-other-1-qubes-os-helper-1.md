# RESUBMIT-V3-ISSUES-other-1-qubes-os-helper-1: posted

- time: 2026-12-16T09:38:24Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-1-qubes-os-helper-1.json
- kind: issue-edit
- target: https://github.com/Gizooyx/qubes-os-helper/issues/1
- result: https://github.com/Gizooyx/qubes-os-helper/issues/1
- title: Copying a folder or Salt formula from a qube lets the qube write other files into dom0 [sec:high]
- body sha256: 480badadc8544e28431caac7b4c9c9c6acca6770311d98549b9426209a14b97d

set the body and title of https://github.com/Gizooyx/qubes-os-helper/issues/1

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 86 characters before the tag
    INFO words: 356 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 7: "It" -> repeat the noun: `this check`, `the timer`
    WARN W12 possessive: [high] line 7: "Fetching `payload` replaced the destination's existing `.bashrc` wi..." -> keep one; turn the rest into `of` phrases or compounds
    WARN W11 identifier_density: [high] line 7: "Copying `myformula` also wrote `top.sls` and `_modules/qube_module...." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 7: "Detect listed `_grains`, `_modules` and `top.sls` as formulas." -> name the behaviour in words; keep one identifier
    INFO S3 agentless_passive: [low] line 9: "is skipped" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 19: "In a test qube, put a wrapper named `tar` in front of the real one ..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 26: "Only `~/helper-test/payload` is written; `~/helper-test/.bashrc` st..." -> name the behaviour in words; keep one identifier
    INFO S3 agentless_passive: [low] line 26: "is written" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 dash_semicolon: [high] line 26: ";" -> end the sentence at the semicolon
    WARN S6 long_sentence: [high] line 48: "Written with AI assistance: the AI found the bug, ran the tests on ..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 7 warnings
