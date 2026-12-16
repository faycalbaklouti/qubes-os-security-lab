# RESUBMIT-V3-Whonix-kloak-PR-60: posted

- time: 2026-12-16T08:11:50Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-Whonix-kloak-PR-60.json
- PR: https://github.com/Whonix/kloak/pull/60
- body sha256: b4e4f0faf6bd61a4a2aedf9c0a2ed1f2fdc6d37f0d09e74e0a2f8cd6158bfe33
- new head: 3f5c15116073989cbde7221000875ced8fbbbc20

pushed signed 3f5c15116073 (tree 63321de2aa1a) and set the body

Already done:
- rebuilt 1 signed commit(s) locally, head 3f5c15116073989cbde7221000875ced8fbbbc20, tree 63321de2aa1a8cae31489f9104d857437224bf3f
- pushed 3f5c15116073989cbde7221000875ced8fbbbc20 to https://github.com/faycalbaklouti/kloak.git branch fix/validate-wl-compositor-env (lease 2c0d2db6b334e113492f7ebdc0fc529ad5d04fa4)
- PATCHed body
- logged with log_action.sh: pushed signed 3f5c15116073 (tree 63321de2aa1a) and set the body

style-check output:

    INFO title: 59 characters before the tag
    WARN lead: the first sentence names code: 'On Wayland, a newline in the compositor's runtime dir or socket name a'
    INFO words: 133 visible words; the project (no repository data) non-empty merged PRs: median 15, p75 34, p90 66; reference 70 typical, 100 long (information, never a gate)
    WARN T1 framing_opener: [high] line 1: "On Wayland," -> lead with the main clause (what breaks or what changes), then the condition
    WARN W12 possessive: [high] line 1: "On Wayland, a newline in the compositor's runtime dir or socket nam..." -> keep one; turn the rest into `of` phrases or compounds
    INFO W7 unclear_anaphora: [low] line 3: "It" -> repeat the noun: `this check`, `the timer`
    result: 0 failures, 3 warnings
