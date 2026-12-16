# RESUBMIT-V3-core-admin-client-2-PR-545: posted

- time: 2026-12-16T09:44:02Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-client-2-PR-545.json
- PR: https://github.com/QubesOS/qubes-core-admin-client/pull/545
- body sha256: 34e67420592eeb272f9c7e07284f3a8dbcaf92f6bc6f2c4a7e6bcd07255e0785
- new head: 78459cf76c77f96d5ccec3a64fd6770e9875e018

pushed signed 78459cf76c77 (tree 00e97786f274) and set the body and title

Already done:
- rebuilt 2 signed commit(s) locally, head 78459cf76c77f96d5ccec3a64fd6770e9875e018, tree 00e97786f274ffc44ec1f58fa4b49ca8b2bc3360
- pushed 78459cf76c77f96d5ccec3a64fd6770e9875e018 to https://github.com/faycalbaklouti/qubes-core-admin-client.git branch fix/backup-restore-scrypt-xml-tar (lease 553dbb362dc94ef022c9aefdc61b8afabb26e695)
- PATCHed body, title
- logged with log_action.sh: pushed signed 78459cf76c77 (tree 00e97786f274) and set the body and title

style-check output:

    INFO title: 56 characters before the tag
    INFO words: 209 visible words; QubesOS/qubes-core-admin-client non-empty merged PRs: median 23, p75 45, p90 88; reference 80 typical, 130 long (information, never a gate)
    INFO S3 agentless_passive: [low] line 1: "is broken" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 5: "is forcibly terminated" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 7: "is still only logged" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 36: "Written with AI assistance: AI models found the bug, wrote the fix,..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 1 warnings
