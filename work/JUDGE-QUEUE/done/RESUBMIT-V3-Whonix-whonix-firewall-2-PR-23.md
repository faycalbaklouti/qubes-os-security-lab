# RESUBMIT-V3-Whonix-whonix-firewall-2-PR-23: posted

- time: 2026-12-16T09:39:42Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-Whonix-whonix-firewall-2-PR-23.json
- PR: https://github.com/Whonix/whonix-firewall/pull/23
- body sha256: 5611705465ac4ea42fbe7dc11775492d417efcc79e2db3a349adb1511e6a7e9f
- new head: 237894b5740d9c582055b2eac4ad54b85e7660cc

pushed signed 237894b5740d (tree 1d3272632fc8) and set the body and title

Already done:
- rebuilt 1 signed commit(s) locally, head 237894b5740d9c582055b2eac4ad54b85e7660cc, tree 1d3272632fc8c6efa5de4444a84ae520116e4954
- pushed 237894b5740d9c582055b2eac4ad54b85e7660cc to https://github.com/faycalbaklouti/whonix-firewall.git branch fix/lockdown-one-transaction (lease 2b646a40e9a0016deb399252d85bc564a7adf8c4)
- PATCHed body, title
- logged with log_action.sh: pushed signed 237894b5740d (tree 1d3272632fc8) and set the body and title

style-check output:

    INFO title: 54 characters before the tag
    INFO words: 181 visible words; the project (no repository data) non-empty merged PRs: median 15, p75 34, p90 66; reference 70 typical, 100 long (information, never a gate)
    INFO S3 agentless_passive: [low] line 1: "is not affected" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 3: "`on_failure()` now runs `firewall_lockdown()` with `nftables_cmd="e..." -> name the behaviour in words; keep one identifier
    result: 0 failures, 1 warnings
