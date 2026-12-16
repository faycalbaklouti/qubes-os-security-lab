# RESUBMIT-V3-core-agent-linux-3-PR-709: posted

- time: 2026-12-16T07:27:26Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-agent-linux-3-PR-709.json
- PR: https://github.com/QubesOS/qubes-core-agent-linux/pull/709
- body sha256: b7dba56187733af964fedabc52a7893282ddb5a4c53e02afee940723fba6b802
- new head: 221408ce5c465ec8c04bec60978d8ba3105858ef

pushed signed 221408ce5c46 (tree 2ef9fb6adc65) and set the body

Already done:
- rebuilt 2 signed commit(s) locally, head 221408ce5c465ec8c04bec60978d8ba3105858ef, tree 2ef9fb6adc65f0f519e533ba7a97f137c43d933f
- pushed 221408ce5c465ec8c04bec60978d8ba3105858ef to https://github.com/faycalbaklouti/qubes-core-agent-linux.git branch mount-dirs-no-daemon-reload (lease 594b7e6f0f964319c77fb28802acf3287ff936c4)
- PATCHed body
- logged with log_action.sh: pushed signed 221408ce5c46 (tree 2ef9fb6adc65) and set the body

style-check output:

    INFO title: 47 characters before the tag
    WARN lead: the first sentence names code: 'On every boot under systemd, `mount-dirs.sh` ends with `systemctl daem'
    INFO words: 198 visible words; QubesOS/qubes-core-agent-linux non-empty merged PRs: median 33, p75 59, p90 85; reference 90 typical, 120 long (information, never a gate)
    WARN T1 framing_opener: [high] line 1: "On every boot under systemd," -> lead with the main clause (what breaks or what changes), then the condition
    INFO S3 agentless_passive: [low] line 5: "are not loaded" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 37: "Written with AI assistance: AI models found the reload, wrote the c..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 3 warnings
