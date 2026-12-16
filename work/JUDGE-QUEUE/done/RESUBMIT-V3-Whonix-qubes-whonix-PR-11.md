# RESUBMIT-V3-Whonix-qubes-whonix-PR-11: posted

- time: 2026-12-16T10:23:54Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-Whonix-qubes-whonix-PR-11.json
- PR: https://github.com/Whonix/qubes-whonix/pull/11
- body sha256: e1f93c4c24714cf998ece61c464f7829d62f5e3a61e79bf8f1223b84ad68b1b6
- new head: 25b62933088c967f7d5eb11c41cb96221c27179e

pushed signed 25b62933088c (tree 6efcc31fecac) and set the body

Already done:
- rebuilt 1 signed commit(s) locally, head 25b62933088c967f7d5eb11c41cb96221c27179e, tree 6efcc31fecac4e21c7bf01bad19945a2970cfa6e
- pushed 25b62933088c967f7d5eb11c41cb96221c27179e to https://github.com/faycalbaklouti/qubes-whonix.git branch fix/replace-ips-nofollow-home (lease b392e8c99823268eec6174476fe0cd23a01c4b82)
- PATCHed body
- logged with log_action.sh: pushed signed 25b62933088c (tree 6efcc31fecac) and set the body

style-check output:

    INFO title: 52 characters before the tag
    INFO words: 155 visible words; the project (no repository data) non-empty merged PRs: median 15, p75 34, p90 66; reference 70 typical, 100 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "A FIFO in place of either config file" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 3: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 5: "is skipped" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 7: "are now skipped" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
