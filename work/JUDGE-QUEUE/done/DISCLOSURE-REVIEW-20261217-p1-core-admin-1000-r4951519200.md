# DISCLOSURE-REVIEW-20261217-p1-core-admin-1000-r4951519200: posted

- time: 2026-12-17T03:28:16Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/DISCLOSURE-REVIEW-20261217-p1-core-admin-1000-r4951519200.json
- kind: comment-edit
- target: https://github.com/QubesOS/qubes-core-admin/issues/1000
- result: https://github.com/QubesOS/qubes-core-admin/pull/1000#discussion_r4951519200
- body sha256: c1b6c04f304e2f553f950ed76499f29797a34fee838f0d34511f1f20a6bf1060

edited comment https://github.com/QubesOS/qubes-core-admin/pull/1000#discussion_r4951519200

Already done:
- PATCHed comment 4951519200
- logged with log_action.sh

style-check output:

    INFO words: 103 visible words; replies maintainers approved: median 13 words (information, never a gate)
    WARN W11 identifier_density: [high] line 1: "I left the check out of `Firewall.save()` because it would skip the..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 1: "In a scratch run, the check in `save()` left the expired rule in `f..." -> name the behaviour in words; keep one identifier
    result: 0 failures, 2 warnings
