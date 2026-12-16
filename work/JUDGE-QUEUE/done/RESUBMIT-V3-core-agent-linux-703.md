# RESUBMIT-V3-core-agent-linux-703: posted

- time: 2026-12-16T09:14:22Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-agent-linux-703.json
- PR: https://github.com/QubesOS/qubes-core-agent-linux/pull/703
- body sha256: 322229b8a5df73dd82dee614a1a2a8c3ed210b9ac0a3b3df166ed0de18411793
- new head: 3f3ad1681fad665ae53b469ee410a03bcf5dbdd0

pushed signed 3f3ad1681fad (tree 87e1e5f6246d) and set the body and title

Already done:
- rebuilt 2 signed commit(s) locally, head 3f3ad1681fad665ae53b469ee410a03bcf5dbdd0, tree 87e1e5f6246d5fd434b92aa44591006971e8a1dc
- pushed 3f3ad1681fad665ae53b469ee410a03bcf5dbdd0 to https://github.com/faycalbaklouti/qubes-core-agent-linux.git branch fix/security-hardening (lease 47c7d183c0a7e4a4761a7808791900fd40f06474)
- PATCHed body, title
- logged with log_action.sh: pushed signed 3f3ad1681fad (tree 87e1e5f6246d) and set the body and title

style-check output:

    INFO title: 40 characters before the tag
    WARN lead: the first sentence names code: 'A user asked for a UDP equivalent of `qvm-connect-tcp` to expose only '
    INFO words: 271 visible words; QubesOS/qubes-core-agent-linux non-empty merged PRs: median 33, p75 59, p90 85; reference 90 typical, 120 long (information, never a gate)
    INFO S3 agentless_passive: [low] line 3: "is installed" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 dash_semicolon: [high] line 7: ";" -> end the sentence at the semicolon
    result: 0 failures, 2 warnings
