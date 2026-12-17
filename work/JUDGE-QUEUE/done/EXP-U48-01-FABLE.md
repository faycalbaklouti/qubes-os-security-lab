# EXP-U48-01-FABLE: posted

- time: 2026-12-17T22:50:39Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/EXP-U48-01-FABLE.json
- kind: new-pr
- target: https://github.com/fwupd/fwupd/issues/11617
- result: https://github.com/fwupd/fwupd/pull/11617
- title: qubes: Require a PKCS#7 signature on downloaded metadata [sec:low]
- body sha256: d5bdac7eee89f4de7614ca4a8c302981e9ca17e80024ce88a512f6421346711a
- new head: 8291e6e67260b516161ac8f0f365871debcb4877

opened https://github.com/fwupd/fwupd/pull/11617 (head 8291e6e67260, tree 86a283b09908)

Already done:
- rebuilt 2 signed commit(s) locally, head 8291e6e67260b516161ac8f0f365871debcb4877, tree 86a283b09908f7bc378507ed5e8f15f6cacb5c84
- pushed 8291e6e67260b516161ac8f0f365871debcb4877 to faycalbaklouti/fwupd branch qubes-metadata-signature
- opened https://github.com/fwupd/fwupd/pull/11617
- logged with log_action.sh

style-check output:

    INFO title: 56 characters before the tag
    INFO words: 276 visible words; the project (no repository data) non-empty merged PRs: median 15, p75 34, p90 66; reference 70 typical, 100 long (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 1: "This" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 3: "is flashed" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 3: "forged metadata with a checksum-only jcat file" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S6 long_sentence: [high] line 106: "Written with AI assistance: an earlier run of our audit found the b..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 1 warnings
