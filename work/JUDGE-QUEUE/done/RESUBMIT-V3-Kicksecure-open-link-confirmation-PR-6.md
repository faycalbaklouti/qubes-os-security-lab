# RESUBMIT-V3-Kicksecure-open-link-confirmation-PR-6: posted

- time: 2026-12-16T12:58:39Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-Kicksecure-open-link-confirmation-PR-6.json
- PR: https://github.com/Kicksecure/open-link-confirmation/pull/6
- body sha256: 504810f0bd8b8f521d387e99ad4cb5601eb043fa8c09d2b76493d1a8fc045d33
- new head: 2c9632947fb304dd5918b90d257afc8ddf1d91c0

pushed signed 2c9632947fb3 (tree 85d1885197c2) and set the body

Already done:
- rebuilt 1 signed commit(s) locally, head 2c9632947fb304dd5918b90d257afc8ddf1d91c0, tree 85d1885197c24e7147d31867289de7e482fe67f8
- pushed 2c9632947fb304dd5918b90d257afc8ddf1d91c0 to https://github.com/faycalbaklouti/open-link-confirmation.git branch fix/reject-leading-dash-arguments (lease 8342bc5541e3d5b89f6940d4abe7a580aac7bc37)
- PATCHed body
- logged with log_action.sh: pushed signed 2c9632947fb3 (tree 85d1885197c2) and set the body

style-check output:

    INFO title: 54 characters before the tag
    WARN lead: the first sentence names code: 'Browsers read arguments starting with `-` as options rather than links'
    INFO words: 205 visible words; the project (no repository data) non-empty merged PRs: median 15, p75 34, p90 66; reference 70 typical, 100 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 3: "Only programs that call `x-www-browser` directly with an argument t..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 3: "are affected" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 3: "`xdg-open`, Python's `webbrowser` and `qubes.OpenURL` already refus..." -> name the behaviour in words; keep one identifier
    INFO W7 unclear_anaphora: [low] line 3: "It" -> repeat the noun: `this check`, `the timer`
    WARN W11 identifier_density: [high] line 5: "For any argument starting with `-`, `preparation()` now shows a `Li..." -> name the behaviour in words; keep one identifier
    INFO W7 unclear_anaphora: [low] line 7: "This" -> repeat the noun: `this check`, `the timer`
    result: 0 failures, 3 warnings
