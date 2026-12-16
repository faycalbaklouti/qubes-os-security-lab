# RESUBMIT-V3-ISSUES-other-4-systemcheck-7: posted

- time: 2026-12-16T07:21:13Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-4-systemcheck-7.json
- kind: issue-edit
- target: https://github.com/Kicksecure/systemcheck/issues/7
- result: https://github.com/Kicksecure/systemcheck/issues/7
- title: leftover sudoers rules let user read the full boot journal [bug:low]
- body sha256: 97e33340aecb35d71274070e577cc9efd205685e915dbb59bf5e77b1e47ed24b

set the body and title of https://github.com/Kicksecure/systemcheck/issues/7

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 58 characters before the tag
    WARN lead: the first sentence names code: 'Where account `user` can run sudo, the leftover NOPASSWD rules in etc/'
    INFO words: 231 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    WARN W11 identifier_density: [high] line 1: "In usr/lib/privleap/conf.d/systemcheck.conf, only `systemcheck` get..." -> name the behaviour in words; keep one identifier
    WARN S6 dash_semicolon: [high] line 1: ";" -> end the sentence at the semicolon
    INFO S2 heavy_subject: [low] line 3: "Five rules are affected: `journalctl --boot --no-pager`, `journalct..." -> start with a short subject; move the detail after the verb or into its own sentence
    WARN W11 identifier_density: [high] line 3: "Five rules are affected: `journalctl --boot --no-pager`, `journalct..." -> name the behaviour in words; keep one identifier
    INFO S3 agentless_passive: [low] line 3: "are affected" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 dash_semicolon: [high] line 34: ";" -> end the sentence at the semicolon
    result: 0 failures, 5 warnings
