# RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11401: posted

- time: 2026-12-16T09:05:31Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11401.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11401
- result: https://github.com/QubesOS/qubes-issues/issues/11401
- title: DoS: qvm-backup-restore takes minutes to reject a crafted backup header [bug:low]
- body sha256: 8ee25c7baf17bc31915d71343de574788bdd5b96555d3f56e51a023f29accc38

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11401

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 71 characters before the tag
    INFO words: 277 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    WARN S6 long_sentence: [high] line 7: "Verifying or restoring a backup whose header declares a very high s..." -> split after the main clause; one proposition per sentence
    INFO S3 agentless_passive: [low] line 7: "is lost" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 7: "is decrypted" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 49: "was made" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 1 warnings
