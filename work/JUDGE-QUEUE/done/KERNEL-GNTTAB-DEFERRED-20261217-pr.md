# KERNEL-GNTTAB-DEFERRED-20261217-pr: posted

- time: 2026-12-17T14:37:51Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/KERNEL-GNTTAB-DEFERRED-20261217-pr.json
- kind: new-pr
- target: https://github.com/QubesOS/qubes-linux-kernel/issues/1438
- result: https://github.com/QubesOS/qubes-linux-kernel/pull/1438
- title: Fix race in Xen deferred grant accounting [bug:mid]
- body sha256: d12d9363f631ec7059915a28c4f6afd156ef76ddffa53841f5fd76e6397123df
- new head: da2c23d0de13474541fd50f206246e4a38e62533

opened https://github.com/QubesOS/qubes-linux-kernel/pull/1438 (head da2c23d0de13, tree 0e92e566aeca)

Already done:
- rebuilt 1 signed commit(s) locally, head da2c23d0de13474541fd50f206246e4a38e62533, tree 0e92e566aeca01124adc18e71870204ef4c67a1f
- pushed da2c23d0de13474541fd50f206246e4a38e62533 to faycalbaklouti/qubes-linux-kernel branch fix-gnttab-deferred-count
- opened https://github.com/QubesOS/qubes-linux-kernel/pull/1438
- logged with log_action.sh

style-check output:

    INFO title: 41 characters before the tag
    INFO words: 204 visible words; QubesOS/qubes-linux-kernel non-empty merged PRs: median 15, p75 29, p90 37; reference 70 typical, 100 long (information, never a gate)
    INFO S3 agentless_passive: [low] line 3: "'s counted" -> name the actor as subject: `qubesd removes the rule`
    WARN T6 self_reference: [high] line 5: "The patch" -> state what changes: `qubesd now refuses X`
    WARN S6 long_sentence: [high] line 67: "Written with AI assistance: users reported the crash, Claude Opus 5..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 2 warnings
